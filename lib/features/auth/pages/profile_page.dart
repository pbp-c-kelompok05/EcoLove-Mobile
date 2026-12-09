import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/auth_service.dart';
import 'login_page.dart';
import '../../items/screens/marketplace_page.dart';
import '../../items/screens/my_marketplace_page.dart';
import '../../education/presentation/pages/education_page.dart';
import '../../events/presentation/pages/events_page.dart';
import '../../home/presentation/landing_page.dart';
import 'package:ecolove/features/payments/presentation/pages/my_purchases_page.dart';

const _green = Color(0xFF287D35);
const _cream = Color(0xFFFAF7F0);
const _ink = Color(0xFF1F3024);
const _muted = Color(0xFF68766B);
const _red = Color(0xFFC62828);
const _border = Color(0xFFDDE5DC);
const _timeout = Duration(seconds: 15);

// Helpers

Future<Map<String, String>> _getHeaders() async {
  final rawHeaders = await AuthService.getAuthHeaders();
  return Map<String, String>.from(rawHeaders);
}

dynamic _safeDecode(http.Response response) {
  try {
    if (response.body.isEmpty) return null;
    return jsonDecode(response.body);
  } catch (_) {
    return null;
  }
}

String _extractMessage(http.Response response, String fallback) {
  final data = _safeDecode(response);
  if (data is Map && data['message'] is String) return data['message'];
  return fallback;
}

String _extractError(http.Response response, String fallback) {
  final data = _safeDecode(response);
  if (data is Map) {
    for (final val in data.values) {
      if (val is List && val.isNotEmpty) return val[0].toString();
      if (val is String && val.isNotEmpty) return val;
    }
  }
  return '$fallback (${response.statusCode})';
}

Widget _fieldLabel(String label) {
  return Text(
    label,
    style: const TextStyle(
      color: _ink,
      fontSize: 14,
      fontWeight: FontWeight.w600,
    ),
  );
}

InputDecoration _inputDecoration(String hint) {
  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: _muted, fontSize: 14),
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: _border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: _border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: _green, width: 1.5),
    ),
  );
}

class _SheetButtons extends StatelessWidget {
  const _SheetButtons({
    required this.onCancel,
    required this.onSave,
    required this.isSaving,
    required this.saveLabel,
  });

  final VoidCallback onCancel;
  final VoidCallback onSave;
  final bool isSaving;
  final String saveLabel;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: isSaving ? null : onCancel,
            style: OutlinedButton.styleFrom(
              foregroundColor: _green,
              side: const BorderSide(color: _green),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: shape,
            ),
            child: const Text('Cancel'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: FilledButton(
            onPressed: isSaving ? null : onSave,
            style: FilledButton.styleFrom(
              backgroundColor: _green,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: shape,
            ),
            child: isSaving
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : Text(saveLabel),
          ),
        ),
      ],
    );
  }
}

class _SheetError extends StatelessWidget {
  const _SheetError(this.message);
  final String? message;

  @override
  Widget build(BuildContext context) {
    if (message == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        message!,
        style: const TextStyle(color: _red, fontSize: 13),
      ),
    );
  }
}

// Edit Profile Sheet (username read-only)

class _EditProfileSheet extends StatefulWidget {
  const _EditProfileSheet({required this.username, required this.email});

  final String username;
  final String email;

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _usernameController;
  late final TextEditingController _emailController;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _usernameController = TextEditingController(text: widget.username);
    _emailController = TextEditingController(text: widget.email);
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      final headers = await _getHeaders();
      final response = await http
          .patch(
            Uri.parse('${AuthService.baseUrl}/profile/'),
            headers: headers,
            body: jsonEncode({
              'username': widget.username,
              'email': _emailController.text.trim(),
            }),
          )
          .timeout(_timeout);

      if (!mounted) return;

      if (response.statusCode == 200) {
        Navigator.pop(
          context,
          _extractMessage(response, 'Profile updated successfully!'),
        );
      } else {
        setState(() {
          _isSaving = false;
          _error = _extractError(response, 'Failed to update profile.');
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _error = 'Connection error: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Edit Profile',
                style: TextStyle(
                  color: _ink,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 18),
              _fieldLabel('Username'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _usernameController,
                enabled: false,
                readOnly: true,
                style: const TextStyle(color: _muted),
                decoration: _inputDecoration('Enter username').copyWith(
                  fillColor: const Color(0xFFF2F5F1),
                  suffixIcon: const Icon(
                    Icons.lock_outline,
                    size: 18,
                    color: _muted,
                  ),
                  disabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: _border),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Username cannot be changed.',
                style: TextStyle(color: _muted, fontSize: 12),
              ),
              const SizedBox(height: 16),
              _fieldLabel('Email'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: _inputDecoration('Enter email'),
                validator: (v) {
                  final value = v?.trim() ?? '';
                  if (value.isEmpty) return 'Email is required';
                  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value)) {
                    return 'Invalid email format';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 22),
              _SheetError(_error),
              _SheetButtons(
                onCancel: () => Navigator.pop(context),
                onSave: _submit,
                isSaving: _isSaving,
                saveLabel: 'Save Changes',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Add Address Sheet

class _AddAddressSheet extends StatefulWidget {
  const _AddAddressSheet();

  @override
  State<_AddAddressSheet> createState() => _AddAddressSheetState();
}

class _AddAddressSheetState extends State<_AddAddressSheet> {
  final _formKey = GlobalKey<FormState>();
  final _recipientController = TextEditingController();
  final _phoneController = TextEditingController(text: '+62');
  final _cityController = TextEditingController();
  final _fullAddressController = TextEditingController();
  bool _isPrimary = false;
  bool _isSaving = false;
  String? _error;

  @override
  void dispose() {
    _recipientController.dispose();
    _phoneController.dispose();
    _cityController.dispose();
    _fullAddressController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      final headers = await _getHeaders();
      final response = await http
          .post(
            Uri.parse('${AuthService.baseUrl}/addresses/'),
            headers: headers,
            body: jsonEncode({
              'recipient_name': _recipientController.text.trim(),
              'phone_number': _phoneController.text.trim(),
              'city_province_postal': _cityController.text.trim(),
              'full_address': _fullAddressController.text.trim(),
              'is_primary': _isPrimary,
            }),
          )
          .timeout(_timeout);

      if (!mounted) return;

      if (response.statusCode == 201 || response.statusCode == 200) {
        Navigator.pop(
          context,
          _extractMessage(response, 'Address added successfully!'),
        );
      } else {
        setState(() {
          _isSaving = false;
          _error = _extractError(response, 'Failed to save address.');
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _error = 'Connection error: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'New Address',
                style: TextStyle(
                  color: _ink,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 18),
              _fieldLabel('Recipient Name'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _recipientController,
                textInputAction: TextInputAction.next,
                decoration: _inputDecoration('Insert your name'),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Recipient name is required'
                    : null,
              ),
              const SizedBox(height: 14),
              _fieldLabel('Phone Number'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                inputFormatters: [
                  // Prefix +62 tidak bisa dihapus, sisanya hanya angka.
                  TextInputFormatter.withFunction((oldValue, newValue) {
                    final text = newValue.text;
                    if (!text.startsWith('+62')) return oldValue;
                    if (!RegExp(r'^[0-9]*$').hasMatch(text.substring(3))) {
                      return oldValue;
                    }
                    return newValue;
                  }),
                ],
                decoration: _inputDecoration('+628123456789'),
                validator: (v) {
                  if (v == null ||
                      !RegExp(r'^\+62[0-9]{7,}$').hasMatch(v.trim())) {
                    return 'Phone number must be at least 10 characters starting with +62';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              _fieldLabel('City, Province, Postal Code'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _cityController,
                textInputAction: TextInputAction.next,
                decoration: _inputDecoration(
                  'e.g. South Jakarta, DKI Jakarta, 12640',
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'City/Province is required'
                    : null,
              ),
              const SizedBox(height: 14),
              _fieldLabel('Full Address'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _fullAddressController,
                maxLines: 3,
                decoration: _inputDecoration(
                  'Street Name, Building, House No., Landmark',
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Full address is required'
                    : null,
              ),
              const SizedBox(height: 8),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                activeColor: _green,
                title: const Text(
                  'Set as Primary Address',
                  style: TextStyle(fontSize: 14, color: _ink),
                ),
                value: _isPrimary,
                onChanged: _isSaving
                    ? null
                    : (val) => setState(() => _isPrimary = val ?? false),
                controlAffinity: ListTileControlAffinity.leading,
              ),
              const SizedBox(height: 16),
              _SheetError(_error),
              _SheetButtons(
                onCancel: () => Navigator.pop(context),
                onSave: _submit,
                isSaving: _isSaving,
                saveLabel: 'Save',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Profile Page

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key, this.showAddresses = false});

  final bool showAddresses;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  String _username = '';
  String _email = '';
  List<dynamic> _addresses = [];
  bool _isLoading = true;
  int? _updatingPrimaryId;

  @override
  void initState() {
    super.initState();
    _loadProfileAndAddresses(showLoader: true);
  }

  void _showSnack(String message, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: error ? _red : _green,
        ),
      );
  }

  /// [showLoader] true hanya untuk load awal. Untuk refresh / setelah aksi,
  /// UI tidak diganti spinner supaya RefreshIndicator tetap hidup.
  Future<void> _loadProfileAndAddresses({bool showLoader = false}) async {
    if (showLoader && mounted) setState(() => _isLoading = true);

    final prefs = await SharedPreferences.getInstance();
    final headers = await _getHeaders();

    if (mounted) {
      setState(() {
        _username = prefs.getString('username') ?? '';
        _email = prefs.getString('email') ?? '';
      });
    }

    try {
      final profileRes = await http
          .get(Uri.parse('${AuthService.baseUrl}/profile/'), headers: headers)
          .timeout(_timeout);

      if (profileRes.statusCode == 401) {
        await _forceRedirectToLogin();
        return;
      }

      if (profileRes.statusCode == 200) {
        final profileData = _safeDecode(profileRes);
        if (profileData is Map) {
          final fetchedUsername =
              (profileData['username'] ?? _username).toString();
          final fetchedEmail = (profileData['email'] ?? _email).toString();

          await prefs.setString('username', fetchedUsername);
          await prefs.setString('email', fetchedEmail);

          if (mounted) {
            setState(() {
              _username = fetchedUsername;
              _email = fetchedEmail;
            });
          }
        }
      } else {
        _showSnack(
          _extractError(profileRes, 'Failed to load profile.'),
          error: true,
        );
      }

      final addrRes = await http
          .get(Uri.parse('${AuthService.baseUrl}/addresses/'), headers: headers)
          .timeout(_timeout);

      if (addrRes.statusCode == 401) {
        await _forceRedirectToLogin();
        return;
      }

      if (addrRes.statusCode == 200) {
        final decoded = _safeDecode(addrRes);
        final List<dynamic> addrList = decoded is List
            ? decoded
            : (decoded is Map && decoded['addresses'] is List
                ? decoded['addresses'] as List<dynamic>
                : []);
        if (mounted) setState(() => _addresses = addrList);
      }
    } catch (e) {
      _showSnack('Unable to load profile data: $e', error: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Membersihkan sesi CookieRequest secara lokal (tidak bergantung pada
  /// balasan server). [request] harus diambil SEBELUM await pertama.
  Future<void> _clearCookieSession(CookieRequest request) async {
    try {
      request.cookies.clear();
      request.headers.remove('cookie');
      request.jsonData = {};
      request.loggedIn = false;

      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('cookies');
    } catch (_) {}
  }

  Future<void> _forceRedirectToLogin() async {
    final request = context.read<CookieRequest>();
    await AuthService.logout();
    await _clearCookieSession(request);
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
  }

  Future<void> _handleLogout() async {
    final request = context.read<CookieRequest>();
    await AuthService.logout();
    await _clearCookieSession(request);
    if (!mounted) return;

    _showSnack('Logged out successfully.');

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LandingPage()),
      (route) => false,
    );
  }

  Future<void> _showEditProfileModal() async {
    final message = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => _EditProfileSheet(username: _username, email: _email),
    );

    if (message != null) {
      _showSnack(message);
      await _loadProfileAndAddresses();
    }
  }

  Future<void> _showAddAddressModal() async {
    final message = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => const _AddAddressSheet(),
    );

    if (message != null) {
      _showSnack(message);
      await _loadProfileAndAddresses();
    }
  }

  Future<void> _setPrimaryAddress(Map<String, dynamic> addr) async {
    final addressId = int.tryParse(addr['id'].toString());
    if (addressId == null) return;
    setState(() => _updatingPrimaryId = addressId);

    try {
      final headers = await _getHeaders();
      final response = await http
          .post(
            Uri.parse(
              '${AuthService.baseUrl}/addresses/$addressId/set-primary/',
            ),
            headers: headers,
          )
          .timeout(_timeout);

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 204) {
        _showSnack('Primary address updated successfully!');
        await _loadProfileAndAddresses();
      } else {
        _showSnack(
          _extractError(response, 'Failed to set primary address.'),
          error: true,
        );
      }
    } catch (e) {
      _showSnack('Unable to connect to the server: $e', error: true);
    } finally {
      if (mounted) setState(() => _updatingPrimaryId = null);
    }
  }

  Future<void> _deleteAddress(int addressId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Address'),
        content: const Text('Are you sure you want to delete this address?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: _red)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final headers = await _getHeaders();
      final response = await http
          .delete(
            Uri.parse('${AuthService.baseUrl}/addresses/$addressId/'),
            headers: headers,
          )
          .timeout(_timeout);

      if (!mounted) return;

      if (response.statusCode == 204 || response.statusCode == 200) {
        _showSnack('Address deleted successfully!');
        await _loadProfileAndAddresses();
      } else {
        _showSnack(
          _extractError(response, 'Failed to delete address.'),
          error: true,
        );
      }
    } catch (e) {
      _showSnack('Unable to connect to the server: $e', error: true);
    }
  }

  void _goHome() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LandingPage()),
      (route) => false,
    );
  }

  void _openMarketplace() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const MarketplacePage()),
    );
  }

  void _openEvents() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const EventsPage()),
    );
  }

  void _openEducation() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const EducationPage()),
    );
  }

  void _openMyAddresses() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ProfilePage(showAddresses: true)),
    );
  }

  void _openMyMarketplace() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const MyMarketplacePage()),
    );
  }

  void _openMyPurchases() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const MyPurchasesPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final initial = _username.isNotEmpty ? _username[0].toUpperCase() : '?';

    return Scaffold(
      backgroundColor: _cream,
      body: SafeArea(
        bottom: false,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator(color: _green))
            : LayoutBuilder(
                builder: (context, constraints) {
                  return RefreshIndicator(
                    onRefresh: _loadProfileAndAddresses,
                    color: _green,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildHeader(),
                                Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(20, 28, 20, 36),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: widget.showAddresses
                                        ? [
                                            _buildAddressHeader(),
                                            const SizedBox(height: 14),
                                            _buildAddressList(),
                                            const SizedBox(height: 24),
                                            _buildBackToProfileButton(),
                                          ]
                                        : [
                                            _buildUserCard(initial),
                                            const SizedBox(height: 28),
                                            const Text(
                                              'Account Menu',
                                              style: TextStyle(
                                                color: _ink,
                                                fontSize: 21,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            const SizedBox(height: 14),
                                            _buildProfileMenuCard(
                                              icon: Icons.location_on_outlined,
                                              title: 'My Address',
                                              subtitle:
                                                  'Manage your shipping addresses',
                                              onTap: _openMyAddresses,
                                            ),
                                            const SizedBox(height: 12),
                                            _buildProfileMenuCard(
                                              icon: Icons.receipt_long_outlined,
                                              title: 'My Purchases',
                                              subtitle:
                                                  'View your purchased items',
                                              onTap: _openMyPurchases,
                                            ),
                                            const SizedBox(height: 12),
                                            _buildProfileMenuCard(
                                              icon: Icons.storefront_outlined,
                                              title: 'My Marketplace',
                                              subtitle:
                                                  'Manage your listed products',
                                              onTap: _openMyMarketplace,
                                            ),
                                            const SizedBox(height: 24),
                                            _buildLogoutButton(),
                                          ],
                                  ),
                                ),
                              ],
                            ),
                            _buildFooter(),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }

  Widget _buildProfileMenuCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _border),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: const Color(0xFFE9F0E5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: _green, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 12,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: _muted),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBackToProfileButton() {
    return OutlinedButton.icon(
      onPressed: () => Navigator.pop(context),
      icon: const Icon(Icons.arrow_back),
      label: const Text('Back to Profile'),
      style: OutlinedButton.styleFrom(
        foregroundColor: _green,
        side: const BorderSide(color: _green),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF102719), Color(0xFF347C38)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
      ),
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 17),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'EcoLove',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 25,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(width: 5),
              Image.asset(
                'assets/images/ecolove_logo.png',
                width: 31,
                height: 31,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return const Icon(
                    Icons.eco_rounded,
                    color: Colors.white,
                    size: 28,
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _navItem('Home', _goHome),
              _navItem('Marketplace', _openMarketplace),
              _navItem('Events', _openEvents),
              _navItem('Education', _openEducation),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            decoration: BoxDecoration(
              color: _green,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'Profile',
              style: TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _navItem(String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildUserCard(String initial) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: const Color(0xFFE9F0E5),
            child: Text(
              initial,
              style: const TextStyle(
                color: _green,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _username.isNotEmpty ? _username : 'User',
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _email.isNotEmpty ? _email : 'No email set',
                  style: const TextStyle(color: _muted, fontSize: 14),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _showEditProfileModal,
            tooltip: 'Edit Profile',
            icon: const Icon(Icons.edit_outlined, color: _green),
          ),
        ],
      ),
    );
  }

  Widget _buildAddressHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          'My Addresses',
          style: TextStyle(
            color: _ink,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
        FilledButton.icon(
          onPressed: _showAddAddressModal,
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Add New'),
          style: FilledButton.styleFrom(
            backgroundColor: _green,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAddressList() {
    if (_addresses.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _border),
        ),
        child: const Text(
          "You don't have any saved addresses yet. Click '+ Add New' to create one.",
          textAlign: TextAlign.center,
          style: TextStyle(color: _muted, height: 1.5),
        ),
      );
    }

    return Column(
      children: _addresses.whereType<Map>().map((addr) {
        final addressMap = Map<String, dynamic>.from(addr);
        final addressId = int.tryParse(addressMap['id'].toString());
        if (addressId == null) return const SizedBox.shrink();

        final isPrimary = addressMap['is_primary'] == true;
        final isUpdatingThis = _updatingPrimaryId == addressId;

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${addressMap['recipient_name']} (${addressMap['phone_number']})',
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (isPrimary) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F5E9),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'Primary',
                        style: TextStyle(
                          color: _green,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ] else ...[
                    OutlinedButton(
                      onPressed: isUpdatingThis
                          ? null
                          : () => _setPrimaryAddress(addressMap),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _green,
                        side: const BorderSide(color: _green),
                        minimumSize: Size.zero,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: isUpdatingThis
                          ? const SizedBox(
                              width: 12,
                              height: 12,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: _green,
                              ),
                            )
                          : const Text(
                              'Make Primary',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  OutlinedButton(
                    onPressed: () => _deleteAddress(addressId),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _red,
                      side: const BorderSide(color: _red),
                      minimumSize: Size.zero,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      'Delete',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                addressMap['full_address']?.toString() ?? '',
                style: const TextStyle(color: _ink, fontSize: 14, height: 1.4),
              ),
              const SizedBox(height: 4),
              Text(
                addressMap['city_province_postal']?.toString() ?? '',
                style: const TextStyle(color: _muted, fontSize: 13),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildLogoutButton() {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _handleLogout,
        icon: const Icon(Icons.logout_rounded),
        label: const Text(
          'Log Out',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: _red,
          side: const BorderSide(color: _red),
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  Widget _buildFooter() {
    return Container(
      width: double.infinity,
      color: _green,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 28),
      child: const Text(
        '© 2026 EcoLove. Faculty of Computer Science,\nUniversity of Indonesia.',
        textAlign: TextAlign.center,
        style: TextStyle(color: Colors.white, fontSize: 11, height: 1.5),
      ),
    );
  }
}