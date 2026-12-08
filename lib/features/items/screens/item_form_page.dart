import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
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
  late final TextEditingController _imageController;

  final List<String> _categories = ['Clothes', 'Electronics', 'Furniture', 'Books', 'Others'];
  late String _selectedCategory;
  bool _isSubmitting = false;

  bool get _isEditMode => widget.initialItem != null;

  @override
  void initState() {
    super.initState();
    final item = widget.initialItem;
    _nameController = TextEditingController(text: item?.name ?? '');
    _priceController = TextEditingController(text: item != null ? item.price.toString() : '');
    _descriptionController = TextEditingController(text: item?.description ?? '');
    _imageController = TextEditingController(text: item?.image ?? '');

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
    _imageController.dispose();
    super.dispose();
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    final request = context.read<CookieRequest>();

    final endpoint = _isEditMode
        ? '${ApiConfig.baseUrl}/marketplace/edit/${widget.initialItem!.id}/'
        : '${ApiConfig.baseUrl}/marketplace/add/';

    try {
      final response = await request.postJson(
        endpoint,
        jsonEncode({
          'name': _nameController.text.trim(),
          'price': int.parse(_priceController.text.trim()),
          'description': _descriptionController.text.trim(),
          'category': _selectedCategory,
          'image': _imageController.text.trim(),
        }),
      );

      if (!mounted) return;
      setState(() => _isSubmitting = false);

      if (response['status'] == 'success' || response['id'] != null || response['name'] != null) {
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

                    _buildLabel('Image URL (Optional)'),
                    TextFormField(
                      controller: _imageController,
                      decoration: _inputDecoration('https://...'),
                    ),
                    if (_imageController.text.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      ElevatedButton(
                        onPressed: () => setState(() => _imageController.clear()),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF8B0000),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        ),
                        child: const Text('Delete Image'),
                      ),
                    ],
                    const SizedBox(height: 24),

                    // Tombol Final: Cancel & Save Changes / Sell Item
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