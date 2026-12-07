import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../data/auth_service.dart';
import '../../items/screens/marketplace_page.dart';
import '../../education/presentation/pages/education_page.dart';
import '../../events/presentation/pages/events_page.dart';
import '../../home/presentation/landing_page.dart';

class SignupPage extends StatefulWidget {
  const SignupPage({super.key});

  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _hidePassword = true;
  bool _isLoading = false;

  static const green = Color(0xFF287D35);
  static const cream = Color(0xFFFAF7F0);
  static const ink = Color(0xFF1F3024);
  static const muted = Color(0xFF68766B);

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submitSignup() async {
    if (!_formKey.currentState!.validate() || _isLoading) return;

    setState(() => _isLoading = true);

    final username = _usernameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    try {
      final response = await http.post(
        Uri.parse('${AuthService.baseUrl}/register/'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'username': username,
          'email': email,
          'password': password,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 201) {
        if (!mounted) return;

        final messenger = ScaffoldMessenger.of(context);

        Navigator.pop(context);

        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'Registrasi berhasil! Silakan login.',
            ),
            backgroundColor: green,
          ),
        );
      } else {
        if (!mounted) return;

        String errorMessage = 'Registrasi gagal.';

        if (data is Map) {
          for (final field in [
            'username',
            'email',
            'password',
            'non_field_errors',
          ]) {
            if (data[field] is List &&
                (data[field] as List).isNotEmpty) {
              errorMessage = data[field][0].toString();
              break;
            }
          }
          if (errorMessage == 'Registrasi gagal.' && data['message'] != null) {
            errorMessage = data['message'].toString();
          }
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: const Color(0xFFC62828),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Tidak dapat terhubung ke server: $e',
          ),
          backgroundColor: const Color(0xFFC62828),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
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
    return Scaffold(
      backgroundColor: cream,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(),
              _buildWelcome(),
              _buildSignupForm(),
              _buildFooter(),
            ],
          ),
        ),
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
              'Sign Up',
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

  Widget _buildWelcome() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 18),
      height: 490,
      decoration: const BoxDecoration(
        color: Color(0xFFE9F0E5),
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(22),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 30),
          Center(
            child: SizedBox(
              height: 245,
              width: 210,
              child: CustomPaint(
                painter: RegisterPlantPainter(),
              ),
            ),
          ),
          const SizedBox(height: 35),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 35),
            child: Text(
              'Join EcoLove\ntoday.',
              style: TextStyle(
                color: ink,
                fontSize: 32,
                fontWeight: FontWeight.w800,
                height: 1.3,
              ),
            ),
          ),
          const SizedBox(height: 27),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 35),
            child: Text(
              'Create an account to discover pre-loved items, share stories, and sell your belongings.',
              style: TextStyle(
                color: muted,
                fontSize: 16,
                height: 1.55,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSignupForm() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 38, 18, 40),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Create an account',
              style: TextStyle(
                color: ink,
                fontSize: 29,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Start your eco-friendly journey with us.',
              style: TextStyle(
                color: muted,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 34),
            _fieldLabel('Username'),
            const SizedBox(height: 9),
            TextFormField(
              controller: _usernameController,
              textInputAction: TextInputAction.next,
              decoration: _inputDecoration('Choose a username'),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Username wajib diisi';
                }
                return null;
              },
            ),
            const SizedBox(height: 28),
            _fieldLabel('Email'),
            const SizedBox(height: 9),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              decoration: _inputDecoration(
                'Enter your email address',
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Email wajib diisi';
                }

                final emailRegex =
                    RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

                if (!emailRegex.hasMatch(value.trim())) {
                  return 'Format email tidak valid';
                }

                return null;
              },
            ),
            const SizedBox(height: 28),
            _fieldLabel('Password'),
            const SizedBox(height: 9),
            TextFormField(
              controller: _passwordController,
              obscureText: _hidePassword,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submitSignup(),
              decoration: _inputDecoration(
                'Create a password',
              ).copyWith(
                suffixIcon: IconButton(
                  onPressed: () {
                    setState(() {
                      _hidePassword = !_hidePassword;
                    });
                  },
                  icon: Icon(
                    _hidePassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: muted,
                  ),
                ),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Password wajib diisi';
                }

                if (value.length < 8) {
                  return 'Password minimal 8 karakter';
                }

                if (!RegExp(r'[A-Z]').hasMatch(value)) {
                  return 'Password harus memiliki huruf kapital';
                }

                if (!RegExp(r'[^a-zA-Z]').hasMatch(value)) {
                  return 'Password harus memiliki minimal 1 angka atau karakter khusus';
                }

                return null;
              },
            ),
            const SizedBox(height: 12),
            const Text(
              '* Minimum 8 characters, containing at least 1 uppercase letter and 1 unique character (e.g., !, @12).',
              style: TextStyle(
                color: muted,
                fontSize: 12,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 38),
            SizedBox(
              width: double.infinity,
              height: 49,
              child: FilledButton(
                onPressed: _isLoading ? null : _submitSignup,
                style: FilledButton.styleFrom(
                  backgroundColor: green,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text(
                        'Sign Up',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 48),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text(
                  'Already have an account? ',
                  style: TextStyle(
                    color: muted,
                    fontSize: 14,
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    Navigator.pop(context);
                  },
                  child: const Text(
                    'Log in here',
                    style: TextStyle(
                      color: green,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _fieldLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        color: ink,
        fontSize: 15,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        color: muted,
        fontSize: 14,
      ),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 17,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: Color(0xFFDDE5DC),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: Color(0xFFDDE5DC),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: green,
          width: 1.5,
        ),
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

class RegisterPlantPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const scale = 0.9;

    canvas.save();

    canvas.translate(12, 0);
    canvas.scale(scale);

    final fillPaint = Paint()
      ..color = const Color(0xFF94A88F)
      ..style = PaintingStyle.fill;

    final strokePaint = Paint()
      ..color = const Color(0xFF2F803A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeJoin = StrokeJoin.round;

    final stem = Path()
      ..moveTo(90, 260)
      ..lineTo(90, 75);

    canvas.drawPath(
      stem,
      Paint()
        ..color = const Color(0xFF2F803A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );

    final leftLeaf = Path()
      ..moveTo(90, 155)
      ..cubicTo(45, 151, 7, 129, 14, 80)
      ..cubicTo(17, 49, 25, 24, 32, 10)
      ..cubicTo(68, 14, 93, 44, 90, 100)
      ..close();

    canvas.drawPath(leftLeaf, fillPaint);
    canvas.drawPath(leftLeaf, strokePaint);

    final rightLeaf = Path()
      ..moveTo(92, 122)
      ..cubicTo(91, 75, 121, 22, 171, 0)
      ..cubicTo(182, 43, 175, 78, 148, 101)
      ..cubicTo(130, 115, 110, 120, 92, 127)
      ..close();

    canvas.drawPath(rightLeaf, fillPaint);
    canvas.drawPath(rightLeaf, strokePaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant RegisterPlantPainter oldDelegate) {
    return false;
  }
}