import 'package:flutter/material.dart';

import '../../models/order_model.dart';
import '../../services/payment_service.dart';
import 'my_purchases_page.dart';

class PaymentStatusPage extends StatefulWidget {
  final String orderId;

  const PaymentStatusPage({super.key, required this.orderId});

  @override
  State<PaymentStatusPage> createState() => _PaymentStatusPageState();
}

class _PaymentStatusPageState extends State<PaymentStatusPage> {
  final PaymentService _paymentService = PaymentService();

  late Future<Order> _orderFuture;

  static const Color primaryGreen = Color(0xFF287D35);
  static const Color backgroundColor = Color(0xFFFAF7F0);
  static const Color mutedText = Color(0xFF68766B);

  @override
  void initState() {
    super.initState();
    _orderFuture = _paymentService.syncPaymentStatus(widget.orderId);
  }

  void _refreshStatus() {
    setState(() {
      _orderFuture = _paymentService.syncPaymentStatus(widget.orderId);
    });
  }

  String _formatPrice(int amount) {
    return 'Rp ${amount.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (match) => '.')}';
  }

  Color _statusColor(Order order) {
    if (order.isPaid) return primaryGreen;
    if (order.isPending) return Colors.orange.shade800;
    if (order.isFailed) return Colors.red.shade700;

    return Colors.grey.shade700;
  }

  IconData _statusIcon(Order order) {
    if (order.isPaid) return Icons.check_circle_outline;
    if (order.isPending) return Icons.access_time;
    if (order.isFailed) return Icons.error_outline;
    if (order.isExpired) return Icons.timer_off_outlined;
    if (order.isCancelled) return Icons.cancel_outlined;

    return Icons.help_outline;
  }

  String _statusTitle(Order order) {
    if (order.isPaid) return 'Payment Successful!';
    if (order.isPending) return 'Payment Pending';
    if (order.isFailed) return 'Payment Failed';
    if (order.isExpired) return 'Payment Expired';
    if (order.isCancelled) return 'Payment Cancelled';

    return 'Payment Status Unknown';
  }

  String _statusMessage(Order order) {
    if (order.isPaid) {
      return 'Thank you for shopping sustainably with EcoLove.';
    }

    if (order.isPending) {
      return 'Waiting for your payment. '
          'You can resume your payment from the marketplace.';
    }

    if (order.isFailed) {
      return 'Your payment could not be completed.';
    }

    if (order.isExpired) {
      return 'The payment deadline has passed.';
    }

    if (order.isCancelled) {
      return 'This payment has been cancelled.';
    }

    return 'Please check your payment status again.';
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(label, style: const TextStyle(color: mutedText)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatus(Order order) {
    final color = _statusColor(order);

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 24),

        Icon(_statusIcon(order), size: 88, color: color),

        const SizedBox(height: 20),

        Text(
          _statusTitle(order),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),

        const SizedBox(height: 12),

        Text(
          _statusMessage(order),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 15, color: mutedText, height: 1.5),
        ),

        const SizedBox(height: 32),

        Card(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFFDCE5D8)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Transaction Details',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 12),
                const Divider(),

                _detailRow(
                  'Item',
                  order.item?.name ?? 'Item no longer available',
                ),

                _detailRow('Order ID', order.id),

                _detailRow('Status', order.statusDisplay),

                const Divider(),

                _detailRow('Total Amount', _formatPrice(order.amount)),
              ],
            ),
          ),
        ),

        const SizedBox(height: 24),

        if (order.isPaid)
          ElevatedButton(
            onPressed: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const MyPurchasesPage()),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryGreen,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.all(16),
            ),
            child: const Text('View My Purchases'),
          )
        else
          ElevatedButton.icon(
            onPressed: _refreshStatus,
            icon: const Icon(Icons.refresh),
            label: const Text('Check Payment Status'),
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryGreen,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.all(16),
            ),
          ),

        const SizedBox(height: 12),

        OutlinedButton(
          onPressed: () => Navigator.pop(context),
          style: OutlinedButton.styleFrom(
            foregroundColor: primaryGreen,
            side: const BorderSide(color: primaryGreen),
            padding: const EdgeInsets.all(16),
          ),
          child: const Text('Back to Marketplace'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text('Payment Status'),
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
      ),
      body: FutureBuilder<Order>(
        future: _orderFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: primaryGreen),
            );
          }

          if (snapshot.hasError || !snapshot.hasData) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.red,
                      size: 48,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Unable to verify payment status.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      snapshot.error?.toString().replaceFirst(
                            'Exception: ',
                            '',
                          ) ??
                          'No transaction data available.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: _refreshStatus,
                      child: const Text('Try Again'),
                    ),
                  ],
                ),
              ),
            );
          }

          return _buildStatus(snapshot.data!);
        },
      ),
    );
  }
}
