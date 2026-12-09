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
import 'my_marketplace_page.dart';
import 'item_detail_page.dart';

class MarketplacePage extends StatefulWidget {
  const MarketplacePage({super.key});

  @override
  State<MarketplacePage> createState() => _MarketplacePageState();
}

class _MarketplacePageState extends State<MarketplacePage> {
  static const Color bgCream = Color(0xFFF5F3EB);
  static const Color primaryGreen = Color(0xFF3A7233);
  static const Color darkText = Color(0xFF1F2A1E);

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  late Future<List<Item>> _itemsFuture;
  bool _hasAuthToken = false;

  @override
  void initState() {
    super.initState();
    final request = context.read<CookieRequest>();
    _itemsFuture = _fetchPublicItems(request);
    _syncAuthToken();
  }

  Future<void> _syncAuthToken() async {
    final prefs = await SharedPreferences.getInstance();
    final hasToken = (prefs.getString('auth_token') ?? '').isNotEmpty;
    if (mounted && hasToken != _hasAuthToken) {
      setState(() => _hasAuthToken = hasToken);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<List<Item>> _fetchPublicItems(CookieRequest request) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token') ?? '';
    dynamic response;
    if (!request.loggedIn && token.isNotEmpty) {
      final res = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/marketplace/api/drf/items/'),
        headers: {'Authorization': 'Token $token', 'Accept': 'application/json'},
      );
      response = jsonDecode(res.body);
    } else {
      response = await request.get(
        '${ApiConfig.baseUrl}/marketplace/api/drf/items/',
      );
    }
    final List<Item> items = [];
    for (final d in (response as List<dynamic>)) {
      if (d != null) {
        items.add(Item.fromJson(d as Map<String, dynamic>));
      }
    }
    return items;
  }

  void _refreshItems() {
    final request = context.read<CookieRequest>();
    _syncAuthToken();
    setState(() {
      _itemsFuture = _fetchPublicItems(request);
    });
  }

  Future<void> _goToSellItem() async {
    final request = context.read<CookieRequest>();
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    final hasToken = (prefs.getString('auth_token') ?? '').isNotEmpty;
    if (!request.loggedIn && !hasToken) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please login first to sell an item.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const LoginPage()),
      );
      if (mounted) {
        _refreshItems();
      }
      return;
    }

    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => const ItemFormPage()),
    );
    if (created == true && mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const MyMarketplacePage()),
      ).then((_) => _refreshItems());
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoggedIn =
        context.watch<CookieRequest>().loggedIn || _hasAuthToken;
    return Scaffold(
      backgroundColor: bgCream,
      appBar: AppBar(
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Marketplace',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      floatingActionButton: isLoggedIn
          ? FloatingActionButton.extended(
              onPressed: _goToSellItem,
              backgroundColor: primaryGreen,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text(
                'Sell an Item',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            )
          : null,
      body: RefreshIndicator(
        color: primaryGreen,
        onRefresh: () async => _refreshItems(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Section (tanpa hero hijau)
              Row(
                children: [
                  Container(width: 24, height: 2, color: Colors.grey.shade500),
                  const SizedBox(width: 8),
                  Text(
                    'ALL LISTINGS',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.5,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Find Something to\nLove Again',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  height: 1.15,
                  color: darkText,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Fresh listings from the EcoLove community, ready for a second life.',
                style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
              ),
              const SizedBox(height: 18),

              // Search Bar di bawah judul
              TextField(
                controller: _searchController,
                onChanged: (value) =>
                    setState(() => _searchQuery = value.trim().toLowerCase()),
                decoration: InputDecoration(
                  hintText: 'Search item...',
                  prefixIcon: const Icon(Icons.search, color: primaryGreen),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(
                      color: primaryGreen,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Daftar Item atau Empty State
              FutureBuilder<List<Item>>(
                future: _itemsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 48),
                      child: Center(
                        child: CircularProgressIndicator(color: primaryGreen),
                      ),
                    );
                  }
                  if (snapshot.hasError) {
                    return _buildErrorCard();
                  }

                  final allItems = snapshot.data ?? [];
                  final filteredItems = _searchQuery.isEmpty
                      ? allItems
                      : allItems
                            .where(
                              (item) =>
                                  item.name.toLowerCase().contains(
                                    _searchQuery,
                                  ) ||
                                  item.category.toLowerCase().contains(
                                    _searchQuery,
                                  ),
                            )
                            .toList();

                  if (filteredItems.isEmpty) {
                    return _buildEmptyCard(
                      isSearchEmpty: _searchQuery.isNotEmpty,
                      isLoggedIn: isLoggedIn,
                    );
                  }

                  return ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: filteredItems.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 16),
                    itemBuilder: (context, index) =>
                        _buildProductCard(filteredItems[index]),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorCard() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: const Border(top: BorderSide(color: Colors.redAccent, width: 3)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        children: [
          const Icon(Icons.cloud_off_outlined, color: Colors.redAccent, size: 40),
          const SizedBox(height: 12),
          const Text(
            'Unable to load marketplace items',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: darkText,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Please check your connection and try again.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: _refreshItems,
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryGreen,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyCard({
    required bool isSearchEmpty,
    required bool isLoggedIn,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: const Border(top: BorderSide(color: primaryGreen, width: 3)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: primaryGreen.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isSearchEmpty ? Icons.search_off_rounded : Icons.eco_outlined,
              color: primaryGreen,
              size: 28,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            isSearchEmpty ? 'No matching items' : 'No items yet',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: darkText,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isSearchEmpty
                ? 'No listings match your search. Try another keyword.'
                : 'Nothing is listed right now. Be the first to give an item a second life.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey.shade600,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 20),
          if (isSearchEmpty)
            OutlinedButton(
              onPressed: () {
                _searchController.clear();
                setState(() => _searchQuery = '');
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: primaryGreen,
                side: const BorderSide(color: primaryGreen),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text(
                'CLEAR SEARCH',
                style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.8),
              ),
            )
          else
            ElevatedButton(
              onPressed: isLoggedIn
                  ? _goToSellItem
                  : () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const LoginPage(),
                        ),
                      );
                      if (mounted) _refreshItems();
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryGreen,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                isLoggedIn ? 'SELL AN ITEM' : 'LOGIN TO SELL',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.8,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _toggleReaction(Item item, {required bool isLike}) async {
    final request = context.read<CookieRequest>();
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token') ?? '';
    if (!request.loggedIn && token.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Silakan login terlebih dahulu untuk memberi like/dislike.',
          ),
        ),
      );
      return;
    }

    final action = isLike ? 'like-ajax' : 'dislike-ajax';
    final url = '${ApiConfig.baseUrl}/marketplace/$action/${item.id}/';
    try {
      dynamic response;
      if (request.loggedIn) {
        response = await request.post(url, {});
      } else {
        final res = await http.post(
          Uri.parse(url),
          headers: {
            'Authorization': 'Token $token',
            'X-Requested-With': 'XMLHttpRequest',
          },
        );
        response = jsonDecode(res.body);
      }
      if (!mounted) return;
      if (response is Map<String, dynamic>) {
        final rawLikes =
            response['like_count'] ?? response['likes_count'] ?? response['likes'];
        final rawDislikes = response['dislike_count'] ??
            response['dislikes_count'] ??
            response['dislikes'];
        if (rawLikes != null || rawDislikes != null) {
          setState(() {
            if (rawLikes != null) {
              item.likes = int.tryParse(rawLikes.toString()) ?? item.likes;
            }
            if (rawDislikes != null) {
              item.dislikes =
                  int.tryParse(rawDislikes.toString()) ?? item.dislikes;
            }
          });
        } else if (response['message'] != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(response['message'].toString())),
          );
        }
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal memperbarui reaksi: $e')));
    }
  }

  Widget _buildProductCard(Item item) {
    final imageUrl = item.image != null && item.image!.isNotEmpty
        ? (item.image!.startsWith('http')
              ? item.image!
              : '${ApiConfig.baseUrl}${item.image}')
        : null;

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => ItemDetailPage(item: item)),
        ).then((_) => _refreshItems());
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Gambar / Box "No Image Available"
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: imageUrl != null
                  ? Image.network(
                      imageUrl,
                      height: 190,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _imagePlaceholder(),
                    )
                  : _imagePlaceholder(),
            ),
            const SizedBox(height: 14),

            // Badge Kategori (huruf besar hijau muda)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFEAF6EC),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                item.category.toUpperCase(),
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                  color: primaryGreen,
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Baris Judul di Kiri + Tombol Like & Dislike di Kanan
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    item.name,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: darkText,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                _cardReactionButton(
                  emoji: '👍',
                  count: item.likes,
                  onTap: () => _toggleReaction(item, isLike: true),
                ),
                const SizedBox(width: 6),
                _cardReactionButton(
                  emoji: '👎',
                  count: item.dislikes,
                  onTap: () => _toggleReaction(item, isLike: false),
                ),
              ],
            ),
            const SizedBox(height: 6),

            // Sold by <seller>
            Text(
              'Sold by ${item.seller}',
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 10),

            // Harga
            Text(
              '\$${item.price}',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: darkText,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cardReactionButton({
    required String emoji,
    required int count,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 13)),
            const SizedBox(width: 5),
            Text(
              '$count',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      height: 190,
      width: double.infinity,
      color: const Color(0xFFEFF9F0),
      alignment: Alignment.center,
      child: const Text(
        'No Image Available',
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: primaryGreen,
        ),
      ),
    );
  }
}
