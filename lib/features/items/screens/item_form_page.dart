import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';
import '../models/item_model.dart';

class ItemFormPage extends StatefulWidget {
  final Item? initialItem;

  const ItemFormPage({super.key, this.initialItem});

  @override
  State<ItemFormPage> createState() => _ItemFormPageState();
}

class _ItemFormPageState extends State<ItemFormPage> {
  static const Color bgCream = Color(0xFFF5F3EB);
  static const Color primaryGreen = Color(0xFF3A7233);
  static const Color darkText = Color(0xFF1F2A1E);

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _priceController;
  late final TextEditingController _descriptionController;

  final List<String> _categories = ['Clothes', 'Electronics', 'Furniture', 'Books', 'Others'];
  late String _selectedCategory;
  bool _isSubmitting = false;

  // State untuk file gambar dari local explorer
  final ImagePicker _picker = ImagePicker();
  Uint8List? _selectedImageBytes;
  String? _selectedFileName;
  String? _existingImageUrl;
  bool _deleteExistingImage = false;

  bool get _isEditMode => widget.initialItem != null;

  bool get _hasAnyImage =>
      _selectedImageBytes != null ||
      (!_deleteExistingImage && _existingImageUrl != null && _existingImageUrl!.isNotEmpty);

  @override
  void initState() {
    super.initState();
    final item = widget.initialItem;
    _nameController = TextEditingController(text: item?.name ?? '');
    _priceController = TextEditingController(text: item != null ? item.price.toString() : '');
    _descriptionController = TextEditingController(text: item?.description ?? '');

    final img = item?.image;
    if (img != null && img.isNotEmpty) {
      _existingImageUrl = img.startsWith('http')
          ? img
          : '${ApiConfig.baseUrl}$img';
    }

    if (item != null && _categories.contains(item.category)) {
      _selectedCategory = item.category;
    } else {
      _selectedCategory = 'Others';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (picked == null) return;

      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        _selectedImageBytes = bytes;
        _selectedFileName = picked.name;
        _deleteExistingImage = false;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memilih gambar: $e')),
      );
    }
  }

  void _removeImage() {
    setState(() {
      _selectedImageBytes = null;
      _selectedFileName = null;
      if (_existingImageUrl != null && _existingImageUrl!.isNotEmpty) {
        _deleteExistingImage = true;
      }
    });
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    final cookieRequest = context.read<CookieRequest>();

    final endpoint = _isEditMode
        ? '${ApiConfig.baseUrl}/marketplace/edit/${widget.initialItem!.id}/'
        : '${ApiConfig.baseUrl}/marketplace/add/';

    try {
      final multipartReq = http.MultipartRequest('POST', Uri.parse(endpoint));
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token') ?? '';

      // Header agar Django mengenali request Flutter & melampirkan session cookie / token
      multipartReq.headers['X-Requested-With'] = 'XMLHttpRequest';
      if (token.isNotEmpty) {
        multipartReq.headers['Authorization'] = 'Token $token';
      }
      if (cookieRequest.cookies.isNotEmpty) {
        multipartReq.headers['Cookie'] = cookieRequest.cookies.entries
            .map((e) => '${e.key}=${e.value.value}')
            .join('; ');
      }

      multipartReq.fields['name'] = _nameController.text.trim();
      multipartReq.fields['price'] = _priceController.text.trim();
      multipartReq.fields['description'] = _descriptionController.text.trim();
      multipartReq.fields['category'] = _selectedCategory;

      if (_isEditMode && _deleteExistingImage && _selectedImageBytes == null) {
        multipartReq.fields['delete_image'] = 'true';
      }

      if (_selectedImageBytes != null) {
        multipartReq.files.add(
          http.MultipartFile.fromBytes(
            'image',
            _selectedImageBytes!,
            filename: _selectedFileName ?? 'item_image.jpg',
          ),
        );
      }

      final streamedResponse = await multipartReq.send();
      final responseBody = await streamedResponse.stream.bytesToString();
      final response = jsonDecode(responseBody);

      if (!mounted) return;
      setState(() => _isSubmitting = false);

      if (streamedResponse.statusCode == 200 ||
          streamedResponse.statusCode == 201 ||
          response['status'] == 'success') {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEditMode ? 'Perubahan barang berhasil disimpan!' : 'Barang baru berhasil ditambahkan!',
            ),
          ),
        );
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(response['message'] ?? 'Gagal menyimpan barang.')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Terjadi kesalahan: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgCream,
      appBar: AppBar(
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          _isEditMode ? 'Edit Item' : 'Sell an Item',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          children: [
            Text(
              _isEditMode ? 'Edit Item' : 'Sell an Item',
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: darkText,
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildLabel('Name'),
                    TextFormField(
                      controller: _nameController,
                      decoration: _inputDecoration('Item Name'),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Nama barang wajib diisi' : null,
                    ),
                    const SizedBox(height: 16),

                    _buildLabel('Price'),
                    TextFormField(
                      controller: _priceController,
                      keyboardType: TextInputType.number,
                      decoration: _inputDecoration('Price (\$)'),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Harga wajib diisi';
                        final parsed = int.tryParse(v.trim());
                        if (parsed == null || parsed <= 0) return 'Masukkan angka harga yang valid';
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    _buildLabel('Description'),
                    TextFormField(
                      controller: _descriptionController,
                      maxLines: 4,
                      decoration: _inputDecoration('Describe your item...'),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Deskripsi wajib diisi' : null,
                    ),
                    const SizedBox(height: 16),

                    _buildLabel('Category'),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedCategory,
                      decoration: _inputDecoration(''),
                      items: _categories
                          .map((cat) => DropdownMenuItem(value: cat, child: Text(cat)))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedCategory = val);
                      },
                    ),
                    const SizedBox(height: 16),

                    _buildLabel('Image'),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAFAFA),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Row(
                        children: [
                          OutlinedButton(
                            onPressed: _isSubmitting ? null : _pickImage,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: darkText,
                              side: BorderSide(color: Colors.grey.shade400),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            child: const Text('Choose File'),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _selectedFileName ??
                                  ((!_deleteExistingImage &&
                                          _existingImageUrl != null &&
                                          _existingImageUrl!.isNotEmpty)
                                      ? _existingImageUrl!.split('/').last
                                      : 'No file chosen'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                            ),
                          ),
                        ],
                      ),
                    ),

                    if (_selectedImageBytes != null) ...[
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.memory(
                          _selectedImageBytes!,
                          height: 140,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ] else if (!_deleteExistingImage &&
                        _existingImageUrl != null &&
                        _existingImageUrl!.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          _existingImageUrl!,
                          height: 140,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                        ),
                      ),
                    ],

                    if (_hasAnyImage) ...[
                      const SizedBox(height: 10),
                      ElevatedButton(
                        onPressed: _isSubmitting ? null : _removeImage,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF8B0000),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        ),
                        child: const Text('Delete Image'),
                      ),
                    ],
                    const SizedBox(height: 24),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        OutlinedButton(
                          onPressed: _isSubmitting ? null : () => Navigator.pop(context, false),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: primaryGreen,
                            side: const BorderSide(color: primaryGreen),
                            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                          ),
                          child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.w600)),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton(
                          onPressed: _isSubmitting ? null : _submitForm,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryGreen,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                          ),
                          child: _isSubmitting
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  _isEditMode ? 'Save Changes' : 'Sell Item',
                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: darkText),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: const Color(0xFFFAFAFA),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: primaryGreen, width: 1.5),
      ),
    );
  }
}