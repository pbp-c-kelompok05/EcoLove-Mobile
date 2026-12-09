import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../auth/pages/login_page.dart';
import '../../models/education_model.dart';
import '../../services/education_api_service.dart';
import '../widgets/education_banner.dart';
import 'education_detail_page.dart';
import 'education_form_page.dart';

class EducationPage extends StatefulWidget {
  const EducationPage({super.key});

  @override
  State<EducationPage> createState() => _EducationPageState();
}

class _EducationPageState extends State<EducationPage> {
  static const Color _green = Color(0xFF287D35);
  static const Color _darkGreen = Color(0xFF102719);
  static const Color _cream = Color(0xFFFAF7F0);
  static const Color _ink = Color(0xFF1F3024);
  static const Color _muted = Color(0xFF68766B);
  static const Color _border = Color(0xFFE5E9DF);
  static const Color _outlineBorder = Color(0xFF99BBA0);

  final TextEditingController _searchController = TextEditingController();
  String _appliedQuery = '';
  String _selectedCategory = 'all';

  List<EducationArticle> _articles = [];
  EducationAuthStatus _authStatus = const EducationAuthStatus();
  bool _isLoading = true;
  String? _errorMessage;

  static const List<Map<String, String>> _categories = [
    {'value': 'all', 'label': 'Semua'},
    {'value': 'reuse', 'label': 'Reuse & Repair'},
    {'value': 'waste', 'label': 'Minim Sampah'},
    {'value': 'lifestyle', 'label': 'Gaya Hidup'},
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _loadArticles(refreshAuth: true),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool get _hasActiveFilters =>
      _appliedQuery.isNotEmpty || _selectedCategory != 'all';

  Future<void> _loadArticles({bool refreshAuth = false}) async {
    final request = context.read<CookieRequest>();
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final articlesFuture = EducationApiService.fetchArticles(
        request,
        query: _appliedQuery,
        category: _selectedCategory,
      );
      if (refreshAuth) {
        final results = await Future.wait<Object>([
          EducationApiService.fetchAuthStatus(request),
          articlesFuture,
        ]);
        if (!mounted) return;
        setState(() {
          _authStatus = results[0] as EducationAuthStatus;
          _articles = results[1] as List<EducationArticle>;
          _isLoading = false;
        });
      } else {
        final fetched = await articlesFuture;
        if (!mounted) return;
        setState(() {
          _articles = fetched;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _openCreateArticle() async {
    final created = await Navigator.of(context).push<EducationArticle?>(
      MaterialPageRoute<EducationArticle?>(
        builder: (_) => const EducationFormPage(),
      ),
    );
    if (created != null && mounted) {
      _loadArticles();
    }
  }

  void _applySearch() {
    setState(() => _appliedQuery = _searchController.text.trim());
    _loadArticles();
  }

  void _resetFilters() {
    setState(() {
      _searchController.clear();
      _appliedQuery = '';
      _selectedCategory = 'all';
    });
    _loadArticles();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _cream,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: _green,
          onRefresh: () => _loadArticles(refreshAuth: true),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(context),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 22, 18, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Education',
                        style: TextStyle(
                          color: _green,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Belajar merawat. Belajar mengurangi.',
                        style: TextStyle(
                          color: _ink,
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.7,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Panduan sederhana agar barang bertahan lebih lama dan kebiasaan baik tumbuh setiap hari.',
                        style: TextStyle(
                          color: _muted,
                          fontSize: 14.5,
                          height: 1.55,
                        ),
                      ),
                      const SizedBox(height: 18),
                      const EducationBannerIllustration(),
                      const SizedBox(height: 20),
                      const Text(
                        'Cari konten',
                        style: TextStyle(
                          color: _muted,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              onSubmitted: (_) => _applySearch(),
                              style: const TextStyle(color: _ink, fontSize: 14),
                              decoration: InputDecoration(
                                hintText: 'Cari panduan edukasi…',
                                hintStyle: const TextStyle(
                                  color: _muted,
                                  fontSize: 14,
                                ),
                                filled: true,
                                fillColor: Colors.white,
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 12,
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(6),
                                  borderSide: const BorderSide(color: _border),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(6),
                                  borderSide: const BorderSide(color: _green),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: _applySearch,
                            style: OutlinedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: _green,
                              side: const BorderSide(color: _outlineBorder),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(6),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 12,
                              ),
                              minimumSize: const Size(0, 44),
                            ),
                            child: const Text(
                              'Cari',
                              style: TextStyle(fontWeight: FontWeight.w500),
                            ),
                          ),
                        ],
                      ),
                      if (_authStatus.canManage) ...[
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _openCreateArticle,
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('Tulis artikel'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _green,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(6),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 11),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      const Text(
                        'Kategori',
                        style: TextStyle(
                          color: _muted,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: _border),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedCategory,
                            isExpanded: true,
                            icon: const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: _green,
                            ),
                            style: const TextStyle(
                              color: _green,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                            items: _categories
                                .map(
                                  (cat) => DropdownMenuItem<String>(
                                    value: cat['value'],
                                    child: Text(cat['label']!),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _selectedCategory = value);
                                _loadArticles();
                              }
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (_isLoading)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 48),
                          child: Center(
                            child: CircularProgressIndicator(color: _green),
                          ),
                        )
                      else if (_errorMessage != null)
                        _buildErrorBox()
                      else ...[
                        Text(
                          '${_articles.length} artikel ${_hasActiveFilters ? 'ditemukan' : 'untuk kamu'}',
                          style: const TextStyle(color: _muted, fontSize: 13.5),
                        ),
                        const SizedBox(height: 12),
                        if (_articles.isEmpty)
                          _buildEmptyBox()
                        else
                          ..._articles.map(
                            (article) => Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: _EducationWebCard(
                                article: article,
                                onTap: () async {
                                  await Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) =>
                                          EducationDetailPage(article: article),
                                    ),
                                  );
                                  if (mounted) {
                                    _loadArticles();
                                  }
                                },
                              ),
                            ),
                          ),
                      ],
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

  Widget _buildErrorBox() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF0EA),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFEDC6BB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Gagal memuat artikel',
            style: TextStyle(
              color: Color(0xFFA63327),
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _errorMessage ?? 'Terjadi kesalahan saat menghubungi server PWS.',
            style: const TextStyle(color: Color(0xFF7B3E36), fontSize: 13.5),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: _loadArticles,
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: _green,
              side: const BorderSide(color: _outlineBorder),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            child: const Text('Coba lagi'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyBox() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _hasActiveFilters
                ? 'Belum menemukan yang kamu cari?'
                : 'Cerita baik segera hadir.',
            style: const TextStyle(
              color: _ink,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _hasActiveFilters
                ? 'Tidak ada konten yang cocok dengan pencarian atau filter ini.'
                : 'Belum ada artikel edukasi yang dipublikasikan.',
            style: const TextStyle(color: _muted, fontSize: 14),
          ),
          if (_hasActiveFilters) ...[
            const SizedBox(height: 14),
            OutlinedButton(
              onPressed: _resetFilters,
              style: OutlinedButton.styleFrom(
                foregroundColor: _green,
                side: const BorderSide(color: _outlineBorder),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              child: const Text('Reset pencarian dan filter'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [_darkGreen, Color(0xFF347C38)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
            tooltip: 'Kembali',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
          ),
          const SizedBox(width: 4),
          const Text(
            'EcoLove',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(width: 5),
          Image.asset(
            'assets/images/ecolove_logo.png',
            width: 24,
            height: 24,
            fit: BoxFit.contain,
          ),
          const Spacer(),
          if (!_authStatus.authenticated)
            GestureDetector(
              onTap: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const LoginPage()),
                );
                if (mounted) {
                  _loadArticles(refreshAuth: true);
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: _green,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Login',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            )
          else if (_authStatus.canManage)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Text(
                'Editor',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    return Container(
      color: _green,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      child: const Text(
        '© 2026 EcoLove. Faculty of Computer Science,\nUniversity of Indonesia.',
        textAlign: TextAlign.center,
        style: TextStyle(color: Colors.white, fontSize: 11, height: 1.5),
      ),
    );
  }
}

class _EducationWebCard extends StatelessWidget {
  final EducationArticle article;
  final VoidCallback onTap;

  const _EducationWebCard({required this.article, required this.onTap});

  static const Color _green = Color(0xFF287D35);
  static const Color _ink = Color(0xFF1F3024);
  static const Color _muted = Color(0xFF68766B);
  static const Color _border = Color(0xFFE5E9DF);
  static const Color _outlineBorder = Color(0xFF99BBA0);

  Widget _buildThumbnail() {
    final resolvedUrl = EducationApiService.resolveMediaUrl(article.imageUrl);
    if (resolvedUrl != null) {
      return Image.network(
        resolvedUrl,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _fallbackThumb(),
      );
    }
    if (article.imageAsset != null) {
      return Image.asset(article.imageAsset!, fit: BoxFit.cover);
    }
    return _fallbackThumb();
  }

  Widget _fallbackThumb() {
    return Container(
      color: const Color(0xFFE7EFE0),
      alignment: Alignment.center,
      child: const Icon(
        Icons.menu_book_outlined,
        size: 42,
        color: Color(0xFF548147),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _border),
      ),
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: onTap,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: AspectRatio(aspectRatio: 2.0, child: _buildThumbnail()),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 12, 4, 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  article.categoryLabel,
                  style: const TextStyle(
                    color: _green,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                GestureDetector(
                  onTap: onTap,
                  child: Text(
                    article.title,
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                      height: 1.35,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  article.summary,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 13.5,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: onTap,
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: _green,
                      side: const BorderSide(color: _outlineBorder),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Baca artikel',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text('→', style: TextStyle(fontSize: 15)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
