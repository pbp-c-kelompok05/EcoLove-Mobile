import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../data/auth_service.dart';
import 'login_page.dart';
import '../../items/screens/marketplace_page.dart';
import '../../items/screens/my_marketplace_page.dart';
import '../../education/presentation/pages/education_page.dart';
import '../../events/presentation/pages/events_page.dart';
import '../../home/presentation/landing_page.dart';
import 'package:ecolove/features/payments/presentation/pages/my_purchases_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key, this.showAddresses = false});

  final bool showAddresses;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  static const green = Color(0xFF287D35);
  static const cream = Color(0xFFFAF7F0);
  static const ink = Color(0xFF1F3024);
  static const muted = Color(0xFF68766B);

  String _username = '';
  String _email = '';
  List<dynamic> _addresses = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProfileAndAddresses();
  }

  Future<Map<String, String>> _getHeaders() async {
    final rawHeaders = await AuthService.getAuthHeaders();
    return Map<String, String>.from(rawHeaders);
  }

  Future<void> _loadProfileAndAddresses() async {
    setState(() => _isLoading = true);

    final prefs = await SharedPreferences.getInstance();
    final headers = await _getHeaders();

    if (mounted) {
      setState(() {
        _username = prefs.getString('username') ?? '';
        _email = prefs.getString('email') ?? '';
      });
    }

    try {
      final profileRes = await http.get(
        Uri.parse('${AuthService.baseUrl}/profile/'),
        headers: headers,
      );

      if (profileRes.statusCode == 401) {
        await _forceRedirectToLogin();
        return;
      }

      if (profileRes.statusCode == 200) {
        final profileData = jsonDecode(profileRes.body);
        final fetchedUsername = profileData['username'] ?? _username;
        final fetchedEmail = profileData['email'] ?? _email;

        await prefs.setString('username', fetchedUsername);
        await prefs.setString('email', fetchedEmail);

        if (mounted) {
          setState(() {
            _username = fetchedUsername;
            _email = fetchedEmail;
          });
        }
      }

      final addrRes = await http.get(
        Uri.parse('${AuthService.baseUrl}/addresses/'),
        headers: headers,
      );

      if (addrRes.statusCode == 200) {
        final List<dynamic> addrList = jsonDecode(addrRes.body);
        if (mounted) {
          setState(() => _addresses = addrList);
        }
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Tidak dapat memuat data profil: $e'),
          backgroundColor: const Color(0xFFC62828),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _forceRedirectToLogin() async {
    await AuthService.logout();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
  }

  void _showEditProfileModal() {
    final formKey = GlobalKey<FormState>();
    final usernameController = TextEditingController(text: _username);
    final emailController = TextEditingController(text: _email);
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 24,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Edit Profile',
                      style: TextStyle(
                        color: ink,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 18),
                    _fieldLabel('Username'),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: usernameController,
                      decoration: _inputDecoration('Enter username'),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Username wajib diisi'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    _fieldLabel('Email'),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: _inputDecoration('Enter email'),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Email wajib diisi';
                        }
                        if (!v.contains('@')) {
                          return 'Format email tidak valid';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(ctx),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: green,
                              side: const BorderSide(color: green),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton(
                            onPressed: isSaving
                                ? null
                                : () async {
                                    if (!formKey.currentState!.validate()) {
                                      return;
                                    }
                                    setModalState(() => isSaving = true);

                                    try {
                                      final headers = await _getHeaders();
                                      final response = await http.patch(
                                        Uri.parse(
                                          '${AuthService.baseUrl}/profile/',
                                        ),
                                        headers: headers,
                                        body: jsonEncode({
                                          'username':
                                              usernameController.text.trim(),
                                          'email': emailController.text.trim(),
                                        }),
                                      );

                                      final data = jsonDecode(response.body);
                                      if (!mounted) return;

                                      if (response.statusCode == 200) {
                                        Navigator.pop(ctx);
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              data['message'] ??
                                                  'Profil berhasil diperbarui!',
                                            ),
                                            backgroundColor: green,
                                          ),
                                        );
                                        _loadProfileAndAddresses();
                                      } else {
                                        setModalState(() => isSaving = false);
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Gagal memperbarui profil.',
                                            ),
                                            backgroundColor: Color(0xFFC62828),
                                          ),
                                        );
                                      }
                                    } catch (e) {
                                      setModalState(() => isSaving = false);
                                      if (!mounted) return;
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text('Error koneksi: $e'),
                                          backgroundColor:
                                              const Color(0xFFC62828),
                                        ),
                                      );
                                    }
                                  },
                            style: FilledButton.styleFrom(
                              backgroundColor: green,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text('Save Changes'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showAddAddressModal() {
    final formKey = GlobalKey<FormState>();
    final recipientController = TextEditingController();
    final phoneController = TextEditingController(text: '+62');
    final cityController = TextEditingController();
    final fullAddressController = TextEditingController();
    bool isPrimary = false;
    bool isSaving = false;

    phoneController.addListener(() {
      if (!phoneController.text.startsWith('+62')) {
        phoneController.text = '+62';
        phoneController.selection = TextSelection.fromPosition(
          TextPosition(offset: phoneController.text.length),
        );
      }
    });

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 24,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'New Address',
                        style: TextStyle(
                          color: ink,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 18),
                      _fieldLabel('Recipient Name'),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: recipientController,
                        textInputAction: TextInputAction.next,
                        decoration: _inputDecoration('Insert your name'),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Nama penerima wajib diisi'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      _fieldLabel('Phone Number'),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: phoneController,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        decoration: _inputDecoration('+628123456789'),
                        validator: (v) {
                          if (v == null || v.trim().length < 10) {
                            return 'Nomor telepon minimal 10 karakter diawali +62';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      _fieldLabel('City, Province, Postal Code'),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: cityController,
                        textInputAction: TextInputAction.next,
                        decoration: _inputDecoration(
                          'e.g. South Jakarta, DKI Jakarta, 12640',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Kota/Provinsi wajib diisi'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      _fieldLabel('Full Address'),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: fullAddressController,
                        maxLines: 3,
                        decoration: _inputDecoration(
                          'Street Name, Building, House No., Landmark',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Alamat lengkap wajib diisi'
                            : null,
                      ),
                      const SizedBox(height: 8),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        activeColor: green,
                        title: const Text(
                          'Set as Primary Address',
                          style: TextStyle(fontSize: 14, color: ink),
                        ),
                        value: isPrimary,
                        onChanged: (val) =>
                            setModalState(() => isPrimary = val ?? false),
                        controlAffinity: ListTileControlAffinity.leading,
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Navigator.pop(ctx),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: green,
                                side: const BorderSide(color: green),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text('Cancel'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton(
                              onPressed: isSaving
                                  ? null
                                  : () async {
                                      if (!formKey.currentState!.validate()) {
                                        return;
                                      }
                                      setModalState(() => isSaving = true);

                                      try {
                                        final headers = await _getHeaders();
                                        final response = await http.post(
                                          Uri.parse(
                                            '${AuthService.baseUrl}/addresses/',
                                          ),
                                          headers: headers,
                                          body: jsonEncode({
                                            'recipient_name':
                                                recipientController.text.trim(),
                                            'phone_number':
                                                phoneController.text.trim(),
                                            'city_province_postal':
                                                cityController.text.trim(),
                                            'full_address':
                                                fullAddressController.text
                                                    .trim(),
                                            'is_primary': isPrimary,
                                          }),
                                        );

                                        final data = jsonDecode(response.body);
                                        if (!mounted) return;

                                        if (response.statusCode == 201) {
                                          Navigator.pop(ctx);
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                data['message'] ??
                                                    'Alamat berhasil ditambahkan!',
                                              ),
                                              backgroundColor: green,
                                            ),
                                          );
                                          _loadProfileAndAddresses();
                                        } else {
                                          setModalState(() => isSaving = false);
                                          String errMsg =
                                              'Gagal menyimpan alamat.';
                                          if (data is Map) {
                                            for (final val in data.values) {
                                              if (val is List &&
                                                  val.isNotEmpty) {
                                                errMsg = val[0].toString();
                                                break;
                                              }
                                            }
                                          }
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(errMsg),
                                              backgroundColor:
                                                  const Color(0xFFC62828),
                                            ),
                                          );
                                        }
                                      } catch (e) {
                                        setModalState(() => isSaving = false);
                                        if (!mounted) return;
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text('Error koneksi: $e'),
                                            backgroundColor:
                                                const Color(0xFFC62828),
                                          ),
                                        );
                                      }
                                    },
                              style: FilledButton.styleFrom(
                                backgroundColor: green,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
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
                                  : const Text('Save'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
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
            child: const Text(
              'Delete',
              style: TextStyle(color: Color(0xFFC62828)),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final headers = await _getHeaders();
      final response = await http.delete(
        Uri.parse('${AuthService.baseUrl}/addresses/$addressId/'),
        headers: headers,
      );

      if (response.statusCode == 204 || response.statusCode == 200) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Alamat berhasil dihapus!'),
            backgroundColor: green,
          ),
        );
        _loadProfileAndAddresses();
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal menghapus alamat.'),
            backgroundColor: Color(0xFFC62828),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Tidak dapat terhubung ke server: $e'),
          backgroundColor: const Color(0xFFC62828),
        ),
      );
    }
  }

  Future<void> _handleLogout() async {
    await AuthService.logout();
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Berhasil logout.'),
        backgroundColor: green,
      ),
    );

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LandingPage()),
      (route) => false,
    );
  }

  void _goHome() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LandingPage()),
      (route) => false,
    );
  }

  void _openMarketplace() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const MarketplacePage()),
    );
  }

  void _openEvents() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const EventsPage()),
    );
  }

  void _openEducation() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const EducationPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final initial = _username.isNotEmpty ? _username[0].toUpperCase() : '?';

    return Scaffold(
      backgroundColor: cream,
      body: SafeArea(
        bottom: false,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator(color: green))
            : RefreshIndicator(
                onRefresh: _loadProfileAndAddresses,
                color: green,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHeader(),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 28, 20, 36),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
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
                                      color: ink,
                                      fontSize: 21,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  _buildProfileMenuCard(
                                    icon: Icons.location_on_outlined,
                                    title: 'My Address',
                                    subtitle: 'Manage your shipping addresses',
                                    onTap: _openMyAddresses,
                                  ),
                                  const SizedBox(height: 12),
                                  _buildProfileMenuCard(
                                    icon: Icons.receipt_long_outlined,
                                    title: 'My Purchases',
                                    subtitle: 'View your purchased items',
                                    onTap: _openMyPurchases,
                                  ),
                                  const SizedBox(height: 12),
                                  _buildProfileMenuCard(
                                    icon: Icons.storefront_outlined,
                                    title: 'My Marketplace',
                                    subtitle: 'Manage your listed products',
                                    onTap: _openMyMarketplace,
                                  ),
                                  const SizedBox(height: 24),
                                  _buildLogoutButton(),
                                ],
                        ),
                      ),
                      _buildFooter(),
                    ],
                  ),
                ),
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
            border: Border.all(color: const Color(0xFFDDE5DC)),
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
                child: Icon(icon, color: green, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(
                      color: ink, fontSize: 16, fontWeight: FontWeight.w700,
                    )),
                    const SizedBox(height: 4),
                    Text(subtitle, style: const TextStyle(
                      color: muted, fontSize: 12, height: 1.3,
                    )),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: muted),
            ],
          ),
        ),
      ),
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
      MaterialPageRoute(
        builder: (_) => const MyPurchasesPage(),
      ),
    );
  }

  Widget _buildBackToProfileButton() {
    return OutlinedButton.icon(
      onPressed: () => Navigator.pop(context),
      icon: const Icon(Icons.arrow_back),
      label: const Text('Back to Profile'),
      style: OutlinedButton.styleFrom(
        foregroundColor: green,
        side: const BorderSide(color: green),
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
              color: green,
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
        border: Border.all(color: const Color(0xFFDDE5DC)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: const Color(0xFFE9F0E5),
            child: Text(
              initial,
              style: const TextStyle(
                color: green,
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
                    color: ink,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _email.isNotEmpty ? _email : 'No email set',
                  style: const TextStyle(
                    color: muted,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _showEditProfileModal,
            tooltip: 'Edit Profile',
            icon: const Icon(Icons.edit_outlined, color: green),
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
            color: ink,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
        FilledButton.icon(
          onPressed: _showAddAddressModal,
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Add New'),
          style: FilledButton.styleFrom(
            backgroundColor: green,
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
          border: Border.all(color: const Color(0xFFDDE5DC)),
        ),
        child: const Text(
          "You don't have any saved addresses yet. Click '+ Add New' to create one.",
          textAlign: TextAlign.center,
          style: TextStyle(color: muted, height: 1.5),
        ),
      );
    }

    return Column(
      children: _addresses.map((addr) {
        final isPrimary = addr['is_primary'] == true;
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFDDE5DC)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${addr['recipient_name']} (${addr['phone_number']})',
                      style: const TextStyle(
                        color: ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (isPrimary)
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
                          color: green,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: () => _deleteAddress(addr['id']),
                    child: const Text(
                      'Delete',
                      style: TextStyle(
                        color: Color(0xFFC62828),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                addr['full_address'] ?? '',
                style: const TextStyle(color: ink, fontSize: 14, height: 1.4),
              ),
              const SizedBox(height: 4),
              Text(
                addr['city_province_postal'] ?? '',
                style: const TextStyle(color: muted, fontSize: 13),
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
          foregroundColor: const Color(0xFFC62828),
          side: const BorderSide(color: Color(0xFFC62828)),
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  Widget _fieldLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        color: ink,
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: muted, fontSize: 14),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFDDE5DC)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFDDE5DC)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: green, width: 1.5),
      ),
    );
  }

  Widget _buildFooter() {
    return Container(
      width: double.infinity,
      color: green,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 28),
      child: const Text(
        '© 2026 EcoLove. Faculty of Computer Science,\nUniversity of Indonesia.',
        textAlign: TextAlign.center,
        style: TextStyle(color: Colors.white, fontSize: 11, height: 1.5),
      ),
    );
  }
}