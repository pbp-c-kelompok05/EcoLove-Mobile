import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import '../config/api_config.dart';
import '../models/item_model.dart';
import 'my_marketplace_page.dart';

class ItemDetailPage extends StatefulWidget {
  final Item item;

  const ItemDetailPage({super.key, required this.item});

  @override
  State<ItemDetailPage> createState() => _ItemDetailPageState();
}

class _ItemDetailPageState extends State<ItemDetailPage> {
  static const Color bgCream = Color(0xFFF5F3EB);
  static const Color primaryGreen = Color(0xFF3A7233);
  static const Color softGreenBg = Color(0xFFE6F4EA);
  static const Color darkText = Color(0xFF1F2A1E);

  bool _isReacting = false;

  Future<void> _toggleReaction({required bool isLike}) async {
    final request = context.read<CookieRequest>();
    if (!request.loggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Silakan login terlebih dahulu untuk memberi like/dislike.')),
      );
      return;
    }
    if (_isReacting) return;

    setState(() => _isReacting = true);
    final action = isLike ? 'like-ajax' : 'dislike-ajax';
    try {
      final response = await request.post(
        '${ApiConfig.baseUrl}/marketplace/$action/${widget.item.id}/',
        {},
      );
      if (!mounted) return;
      setState(() {
        if (response is Map<String, dynamic>) {
          if (response.containsKey('likes') || response.containsKey('likes_count')) {
            widget.item.likes = int.tryParse(
                    (response['likes_count'] ?? response['likes']).toString()) ??
                widget.item.likes;
          }
          if (response.containsKey('dislikes') || response.containsKey('dislikes_count')) {
            widget.item.dislikes = int.tryParse(
                    (response['dislikes_count'] ?? response['dislikes']).toString()) ??
                widget.item.dislikes;
          }
        }
        _isReacting = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isReacting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memperbarui reaksi: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final request = context.watch<CookieRequest>();
    final loggedInUsername =
        (request.jsonData['user']?['username'] ?? request.jsonData['username'])
            ?.toString();
    final isOwner = widget.item.isOwner ||
        (request.loggedIn &&
            loggedInUsername != null &&
            loggedInUsername.isNotEmpty &&
            loggedInUsername == widget.item.seller);

    final imageUrl = widget.item.image != null && widget.item.image!.isNotEmpty
        ? (widget.item.image!.startsWith('http')
            ? widget.item.image!
            : '${ApiConfig.baseUrl}${widget.item.image}')
        : null;

    return Scaffold(
      backgroundColor: bgCream,
      appBar: AppBar(
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('Item Detail', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Tombol Back to Marketplace (gaya pil hijau sesuai web)
            ElevatedButton.icon(
              onPressed: () => Navigator.pop(context, true),
              icon: const Icon(Icons.arrow_back, size: 18),
              label: const Text('Back to Marketplace', style: TextStyle(fontWeight: FontWeight.w600)),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryGreen,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              ),
            ),
            const SizedBox(height: 20),

            // Kotak Gambar / Placeholder "No Image Available"
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: imageUrl != null
                  ? Image.network(
                      imageUrl,
                      height: 260,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _noImageBox(),
                    )
                  : _noImageBox(),
            ),
            const SizedBox(height: 20),

            // Badge Kategori
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: softGreenBg,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                widget.item.category,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: primaryGreen,
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Judul Produk
            Text(
              widget.item.name,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: darkText,
              ),
            ),
            const SizedBox(height: 6),

            // Harga
            Text(
              '\$${widget.item.price}',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: primaryGreen,
              ),
            ),
            const SizedBox(height: 6),

            // Seller
            RichText(
              text: TextSpan(
                style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
                children: [
                  const TextSpan(text: 'Sold by '),
                  TextSpan(
                    text: widget.item.seller,
                    style: const TextStyle(fontWeight: FontWeight.bold, color: darkText),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Description
            const Text(
              'Description',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: darkText),
            ),
            const SizedBox(height: 6),
            Text(
              widget.item.description.isNotEmpty
                  ? widget.item.description
                  : 'No description provided.',
              style: TextStyle(fontSize: 14, color: Colors.grey.shade800, height: 1.45),
            ),
            const SizedBox(height: 18),

            // Tombol Like & Dislike
            Row(
              children: [
                _reactionButton(
                  emoji: '👍',
                  count: widget.item.likes,
                  onTap: () => _toggleReaction(isLike: true),
                ),
                const SizedBox(width: 10),
                _reactionButton(
                  emoji: '👎',
                  count: widget.item.dislikes,
                  onTap: () => _toggleReaction(isLike: false),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Tombol Utama Bawah (Owner vs Buyer)
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () {
                  if (isOwner) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const MyMarketplacePage()),
                    );
                  } else {
                    // TODO (Rani - Payments): Sambungkan navigasi ke halaman checkout/payment di sini
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Proceeding to Buy Now for "${widget.item.name}"...'),
                      ),
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryGreen,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: Text(
                  isOwner ? 'See More in My Marketplace' : 'Buy Now',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _noImageBox() {
    return Container(
      height: 240,
      width: double.infinity,
      color: const Color(0xFFA7D39F),
      alignment: Alignment.center,
      child: const Text(
        'No Image Available',
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: primaryGreen,
        ),
      ),
    );
  }

  Widget _reactionButton({
    required String emoji,
    required int count,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 15)),
            const SizedBox(width: 6),
            Text(
              '$count',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}