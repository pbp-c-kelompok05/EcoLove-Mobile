import 'package:flutter/material.dart';

import '../../models/order_model.dart';
import '../../services/payment_service.dart';
import '../widgets/purchase_card.dart';

class MyPurchasesPage extends StatefulWidget {
  const MyPurchasesPage({super.key});

  @override
  State<MyPurchasesPage> createState() => _MyPurchasesPageState();
}

class _MyPurchasesPageState extends State<MyPurchasesPage> {
  final PaymentService _paymentService = PaymentService();

  late Future<List<Order>> _purchasesFuture;

  static const Color primaryGreen = Color(0xFF287D35);
  static const Color backgroundColor = Color(0xFFFAF7F0);
  static const Color mutedText = Color(0xFF68766B);

  @override
  void initState() {
    super.initState();
    _purchasesFuture = _paymentService.getMyPurchases();
  }

  Future<void> _refreshPurchases() async {
    final future = _paymentService.getMyPurchases();

    setState(() {
      _purchasesFuture = future;
    });

    try {
      await future;
    } catch (_) {
      // FutureBuilder displays the error.
    }
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFDCE5D8), width: 2),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Column(
        children: [
          Icon(Icons.shopping_bag_outlined, size: 64, color: mutedText),
          SizedBox(height: 16),
          Text(
            'Anda belum membeli barang.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: mutedText),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(Object? error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 16),
            const Text(
              'Gagal memuat riwayat pembelian Anda.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              error.toString().replaceFirst('Exception: ', ''),
              textAlign: TextAlign.center,
              style: const TextStyle(color: mutedText),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _refreshPurchases,
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryGreen,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text('My Purchases'),
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
      ),
      body: FutureBuilder<List<Order>>(
        future: _purchasesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: primaryGreen),
            );
          }

          if (snapshot.hasError) {
            return _buildErrorState(snapshot.error);
          }

          final orders = snapshot.data ?? [];

          return RefreshIndicator(
            color: primaryGreen,
            onRefresh: _refreshPurchases,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'My Purchases',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF23452B),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Barang yang Anda beli di Ecolove.',
                  style: TextStyle(fontSize: 14, color: mutedText),
                ),
                const SizedBox(height: 24),

                if (orders.isEmpty)
                  _buildEmptyState()
                else
                  ...orders.map((order) => PurchaseCard(order: order)),
              ],
            ),
          );
        },
      ),
    );
  }
}
