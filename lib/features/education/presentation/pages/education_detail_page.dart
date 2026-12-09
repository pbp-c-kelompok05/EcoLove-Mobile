import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../models/education_model.dart';
import '../../services/education_api_service.dart';
import 'education_form_page.dart';

class EducationDetailPage extends StatefulWidget {
  final EducationArticle article;

  const EducationDetailPage({super.key, required this.article});

  @override
  State<EducationDetailPage> createState() => _EducationDetailPageState();
}

class _EducationDetailPageState extends State<EducationDetailPage> {
  static const Color _green = Color(0xFF287D35);
  static const Color _darkGreen = Color(0xFF102719);
  static const Color _cream = Color(0xFFFAF7F0);
  static const Color _ink = Color(0xFF1F3024);
  static const Color _muted = Color(0xFF68766B);
  static const Color _outlineBorder = Color(0xFF99BBA0);
  static const Color _danger = Color(0xFFA63327);

  late EducationArticle _article;
  EducationAuthStatus _authStatus = const EducationAuthStatus();
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    _article = widget.article;
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshDetail());
  }

  Future<void> _refreshDetail() async {
    final request = context.read<CookieRequest>();
    try {
      final results = await Future.wait<Object>([
        EducationApiService.fetchAuthStatus(request),
        EducationApiService.fetchArticleDetail(request, _article.id),
      ]);
      if (!mounted) return;
      setState(() {
        _authStatus = results[0] as EducationAuthStatus;
        _article = results[1] as EducationArticle;
      });
    } catch (_) {
      // Keep already-loaded article if refresh fails
    }
  }

  Future<void> _openEditArticle() async {
    final updated = await Navigator.of(context).push<EducationArticle?>(
      MaterialPageRoute<EducationArticle?>(
        builder: (_) => EducationFormPage(existingArticle: _article),
      ),
    );
    if (updated != null && mounted) {
      setState(() => _article = updated);
    }
  }

  Future<void> _confirmDeleteArticle() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Artikel?'),
        content: Text(
          'Artikel "${_article.title}" akan dihapus permanen dari aplikasi dan web PWS.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: _danger,
              foregroundColor: Colors.white,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isDeleting = true);
    final request = context.read<CookieRequest>();
    try {
      await EducationApiService.deleteArticle(request, _article.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Artikel berhasil dihapus.'),
          backgroundColor: _green,
        ),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isDeleting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  String _formatDate(DateTime dt) {
    final wib = dt.toUtc().add(const Duration(hours: 7));
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final day = wib.day.toString().padLeft(2, '0');
    return '$day ${months[wib.month - 1]} ${wib.year}';
  }

  Widget _buildCoverImage() {
    final resolvedUrl = EducationApiService.resolveMediaUrl(_article.imageUrl);
    if (resolvedUrl != null) {
      return Image.network(
        resolvedUrl,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _fallbackCover(),
      );
    }
    if (_article.imageAsset != null) {
      return Image.asset(_article.imageAsset!, fit: BoxFit.cover);
    }
    return _fallbackCover();
  }

  Widget _fallbackCover() {
    return Container(
      color: const Color(0xFFE7EFE0),
      alignment: Alignment.center,
      child: const Icon(
        Icons.menu_book_outlined,
        size: 52,
        color: Color(0xFF548147),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _cream,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: _green,
          onRefresh: _refreshDetail,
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
                      Text(
                        'Education / ${_article.categoryLabel}',
                        style: const TextStyle(
                          color: _green,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _article.title,
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.7,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${_article.authorName} · Diperbarui ${_formatDate(_article.updatedAt)}',
                        style: const TextStyle(color: _muted, fontSize: 13.5),
                      ),
                      const SizedBox(height: 20),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(7),
                        child: AspectRatio(
                          aspectRatio: 2.1,
                          child: _buildCoverImage(),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        _article.summary,
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w500,
                          height: 1.6,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        _article.body,
                        style: const TextStyle(
                          color: Color(0xFF65705D),
                          fontSize: 14.5,
                          height: 1.7,
                        ),
                      ),
                      if (_authStatus.canManage) ...[
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _isDeleting
                                    ? null
                                    : _openEditArticle,
                                icon: const Icon(Icons.edit_outlined, size: 17),
                                label: const Text('Edit artikel'),
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: _green,
                                  side: const BorderSide(color: _outlineBorder),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 11,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: _isDeleting
                                    ? null
                                    : _confirmDeleteArticle,
                                icon: const Icon(
                                  Icons.delete_outline,
                                  size: 17,
                                ),
                                label: Text(
                                  _isDeleting ? 'Menghapus…' : 'Hapus artikel',
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _danger,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 11,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 24),
                      OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: _green,
                          side: const BorderSide(color: _outlineBorder),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 10,
                          ),
                        ),
                        child: const Text('← Kembali ke education'),
                      ),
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
