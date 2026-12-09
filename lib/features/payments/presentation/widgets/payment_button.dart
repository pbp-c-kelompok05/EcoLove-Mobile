import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../auth/data/auth_service.dart';
import '../../../auth/pages/login_page.dart';
import '../../../items/models/item_model.dart';
import '../../services/payment_service.dart';
import '../pages/payment_status_page.dart';

class PaymentButton extends StatefulWidget {
  final Item item;

  const PaymentButton({super.key, required this.item});

  @override
  State<PaymentButton> createState() => _PaymentButtonState();
}

class _PaymentButtonState extends State<PaymentButton> {
  final PaymentService _paymentService = PaymentService();

  static const Color primaryGreen = Color(0xFF287D35);

  bool _isLoading = true;
  bool _isLoggedIn = false;
  bool _hasPendingOrder = false;
  bool _isSold = false;
  bool _isOwner = false;

  String? _error;
  String? _orderId;
  String? _redirectUrl;

  @override
  void initState() {
    super.initState();
    _checkPendingOrder();
  }

  Future<void> _checkPendingOrder() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final loggedIn = await AuthService.isLoggedIn();
    if (!mounted) return;

    if (!loggedIn) {
      setState(() {
        _isLoggedIn = false;
        _error = null;
        _isLoading = false;
      });
      return;
    }

    _isLoggedIn = true;

    try {
      final data = await _paymentService.getPendingOrder(widget.item.id);

      if (!mounted) return;

      setState(() {
        _hasPendingOrder = data['has_pending_order'] == true;
        _isSold = data['is_sold'] == true;
        _isOwner = data['is_owner'] == true;
        _orderId = data['order_id']?.toString();
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _createPayment() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final data = await _paymentService.createPayment(widget.item.id);

      if (!mounted) return;

      setState(() {
        _orderId = data['order_id']?.toString();
        _redirectUrl = data['redirect_url']?.toString();
        _hasPendingOrder = true;
      });

      if (_redirectUrl == null || _redirectUrl!.isEmpty) {
        setState(() {
          _error = 'Payment URL is unavailable.';
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _openMidtrans() async {
    final url = Uri.tryParse(_redirectUrl ?? '');

    if (url == null ||
        url.scheme != 'https' ||
        url.host != 'app.sandbox.midtrans.com') {
      setState(() {
        _error = 'Invalid Midtrans Sandbox payment URL.';
      });
      return;
    }

    try {
      final opened = await launchUrl(
        url,
        mode: LaunchMode.externalApplication,
        webOnlyWindowName: '_blank',
      );

      if (!mounted) return;

      if (!opened) {
        setState(() {
          _error = 'Unable to open Midtrans.';
        });
      }
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _error = 'Unable to open the payment page.';
      });
    }
  }

  Future<void> _openPaymentStatus() async {
    final orderId = _orderId;

    if (orderId == null) return;

    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PaymentStatusPage(orderId: orderId)),
    );

    if (!mounted) return;

    setState(() {
      _redirectUrl = null;
    });

    await _checkPendingOrder();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: primaryGreen),
      );
    }

    if (!_isLoggedIn) {
      return ElevatedButton(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const LoginPage()),
          );
          if (mounted) {
            await _checkPendingOrder();
          }
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryGreen,
          foregroundColor: Colors.white,
        ),
        child: const Text('Login to Buy'),
      );
    }

    if (_isOwner) {
      return const Text('Your own item');
    }

    if (_isSold) {
      return const ElevatedButton(onPressed: null, child: Text('Sold'));
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_error != null) ...[
          Text(
            _error!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.red, fontSize: 12),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: _checkPendingOrder,
            child: const Text('Refresh'),
          ),
        ],

        if (_error == null)
          ElevatedButton(
            onPressed: _redirectUrl != null && _redirectUrl!.isNotEmpty
                ? _openMidtrans
                : _createPayment,
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryGreen,
              foregroundColor: Colors.white,
            ),
            child: Text(
              _redirectUrl != null && _redirectUrl!.isNotEmpty
                  ? 'Open Midtrans'
                  : _hasPendingOrder
                  ? 'Resume payment'
                  : 'Buy Now',
            ),
          ),

        if (_orderId != null)
          TextButton(
            onPressed: _openPaymentStatus,
            child: const Text('Check Payment Status'),
          ),
      ],
    );
  }
}
