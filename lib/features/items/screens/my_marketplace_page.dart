import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';
import '../models/item_model.dart';
import '../../auth/pages/login_page.dart';
import 'item_form_page.dart';

class MyMarketplacePage extends StatefulWidget {
  const MyMarketplacePage({super.key});

  @override
  State<MyMarketplacePage> createState() => _MyMarketplacePageState();
}

class _MyMarketplacePageState extends State<MyMarketplacePage> {
  static const Color bgCream = Color(0xFFF5F3EB);
  static const Color primaryGreen = Color(0xFF3A7233);
  static const Color darkText = Color(0xFF1F2A1E);

  late Future<List<Item>> _myItemsFuture;

  @override
  void initState() {
    super.initState();
    final request = context.read<CookieRequest>();
    _myItemsFuture = _fetchMyItems(request);
  }

  Future<List<Item>> _fetchMyItems(CookieRequest request) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token') ?? '';
    if (!request.loggedIn && token.isEmpty) {
      throw Exception('Silakan login terlebih dahulu untuk mengelola barang kamu.');
    }
    dynamic response;
    if (request.loggedIn) {
      response = await request.get('${ApiConfig.baseUrl}/marketplace/api/drf/my-items/');
    } else {
      final res = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/marketplace/api/drf/my-items/'),
        headers: {'Authorization': 'Token $token', 'Accept': 'application/json'},
      );
      response = jsonDecode(res.body);
    }
    if (response is Map<String, dynamic>) {
      throw Exception(response['detail'] ?? 'Akses ditolak. Pastikan kamu sudah login.');
    }
    final List<Item> items = [];
    for (final d in (response as List<dynamic>)) {
      if (d != null) {
        items.add(Item.fromJson(d as Map<String, dynamic>));
      }
    }
    return items;
  }

  void _refresh() {
    final request = context.read<CookieRequest>();
    setState(() {
      _myItemsFuture = _fetchMyItems(request);
    });
  }

  Future<void> _openItemForm({Item? item}) async {
    final request = context.read<CookieRequest>();
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    final hasToken = (prefs.getString('auth_token') ?? '').isNotEmpty;
    if (!request.loggedIn && !hasToken) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please login first to sell or edit an item.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const LoginPage()),
      );
      if (mounted) {
        _refresh();
      }
      return;
    }

    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => ItemFormPage(initialItem: item)),
    );
    if (saved == true && mounted) {
      _refresh();
    }
  }

  Future<void> _confirmAndDelete(Item item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text('Hapus Barang?', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text(
          'Apakah kamu yakin ingin menghapus "${item.name}"? Tindakan ini tidak dapat dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Batal', style: TextStyle(color: Colors.grey.shade700)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            child: const Text('Ya, Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final request = context.read<CookieRequest>();
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token') ?? '';
    final url = '${ApiConfig.baseUrl}/marketplace/delete/ajax/${item.id}/';
    try {
      if (request.loggedIn) {
        await request.post(url, {});
      } else {
        final res = await http.post(
          Uri.parse(url),
          headers: {
            'Authorization': 'Token $token',
            'X-Requested-With': 'XMLHttpRequest',
          },
        );
        if (res.statusCode >= 400) {
          final body = jsonDecode(res.body);
          throw Exception(body['message'] ?? 'Gagal menghapus barang.');
        }
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('"${item.name}" berhasil dihapus.')),
      );
      _refresh();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menghapus barang: $e')),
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
        title: const Text('My Marketplace', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: RefreshIndicator(
        color: primaryGreen,
        onRefresh: () async => _refresh(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: const [
                  Icon(Icons.eco, color: primaryGreen, size: 28),
                  SizedBox(width: 8),
                  Text(
                    'My Marketplace',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: darkText),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Sell your products to be loved again.',
                style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
              ),
              const SizedBox(height: 20),

              // Kotak Hijau "+ Sell New Item" (selalu tampil paling atas)
              _buildSellNewItemBox(),
              const SizedBox(height: 20),

              // Daftar Item Milik User
              FutureBuilder<List<Item>>(
                future: _myItemsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: Center(child: CircularProgressIndicator(color: primaryGreen)),
                    );
                  }
                  if (snapshot.hasError) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Center(
                        child: Text(
                          '${snapshot.error}'.replaceFirst('Exception: ', ''),
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.red.shade800),
                        ),
                      ),
                    );
                  }

                  final myItems = snapshot.data ?? [];
                  // Jika kosong, tidak perlu teks tambahan — hanya kotak hijau "+ Sell New Item" di atas
                  if (myItems.isEmpty) {
                    return const SizedBox.shrink();
                  }

                  return ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: myItems.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 16),
                    itemBuilder: (context, index) => _buildMyItemCard(myItems[index]),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSellNewItemBox() {
    return InkWell(
      onTap: () => _openItemForm(),
      borderRadius: BorderRadius.circular(14),
      child: CustomPaint(
        painter: _DashedBorderPainter(color: primaryGreen.withValues(alpha: 0.55)),
        child: Container(
          width: double.infinity,
          height: 180,
          decoration: BoxDecoration(
            color: primaryGreen.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: primaryGreen.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.add, color: primaryGreen, size: 26),
              ),
              const SizedBox(height: 12),
              const Text(
                'Sell New Item',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: primaryGreen,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMyItemCard(Item item) {
    final imageUrl = item.image != null && item.image!.isNotEmpty
        ? (item.image!.startsWith('http') ? item.image! : '${ApiConfig.baseUrl}${item.image}')
        : null;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (imageUrl != null)
            Image.network(
              imageUrl,
              height: 170,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _imagePlaceholder(),
            )
          else
            _imagePlaceholder(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: primaryGreen.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    item.category,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: primaryGreen,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  item.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: darkText,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '\$${item.price}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: primaryGreen,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => _openItemForm(item: item),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryGreen,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        ),
                        child: const Text('Edit'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _confirmAndDelete(item),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red.shade700,
                          side: BorderSide(color: Colors.red.shade300),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        ),
                        child: const Text('Delete'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      height: 140,
      width: double.infinity,
      color: const Color(0xFFE8ECE5),
      child: const Icon(Icons.eco_outlined, size: 48, color: primaryGreen),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  final Color color;
  _DashedBorderPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    const radius = Radius.circular(14);
    final rrect = RRect.fromRectAndRadius(Offset.zero & size, radius);
    final path = Path()..addRRect(rrect);

    const dashWidth = 6.0;
    const dashSpace = 4.0;
    for (final metric in path.computeMetrics()) {
      double distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(
          metric.extractPath(distance, distance + dashWidth),
          paint,
        );
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}