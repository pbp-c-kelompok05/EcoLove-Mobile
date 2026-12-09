import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../auth/pages/login_page.dart';
import '../../models/event_model.dart';
import '../../services/event_api_service.dart';
import 'event_form_page.dart';

class EventDetailPage extends StatefulWidget {
  final EventItem event;

  const EventDetailPage({super.key, required this.event});

  @override
  State<EventDetailPage> createState() => _EventDetailPageState();
}

class _EventDetailPageState extends State<EventDetailPage> {
  static const Color _green = Color(0xFF287D35);
  static const Color _darkGreen = Color(0xFF102719);
  static const Color _cream = Color(0xFFFAF7F0);
  static const Color _sagePanel = Color(0xFFEFF4E8);
  static const Color _ink = Color(0xFF1F3024);
  static const Color _muted = Color(0xFF68766B);
  static const Color _border = Color(0xFFE5E9DF);
  static const Color _outlineBorder = Color(0xFF99BBA0);
  static const Color _statusFg = Color(0xFF548147);
  static const Color _danger = Color(0xFFA63327);

  late EventItem _event;
  EventAuthStatus _authStatus = const EventAuthStatus();
  List<EventCommentItem> _comments = [];
  bool _isLoadingComments = true;
  bool _isSubmittingParticipation = false;
  bool _isSubmittingComment = false;
  bool _isDeleting = false;
  final TextEditingController _commentController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _event = widget.event;
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshDetail());
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _refreshDetail() async {
    final request = context.read<CookieRequest>();
    try {
      final results = await Future.wait<Object>([
        EventApiService.fetchAuthStatus(request),
        EventApiService.fetchEventDetail(request, _event.id),
        EventApiService.fetchComments(request, _event.id),
      ]);
      if (!mounted) return;
      setState(() {
        _authStatus = results[0] as EventAuthStatus;
        _event = results[1] as EventItem;
        _comments = results[2] as List<EventCommentItem>;
        _isLoadingComments = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingComments = false);
    }
  }

  Future<void> _openEditEvent() async {
    final updated = await Navigator.of(context).push<EventItem?>(
      MaterialPageRoute<EventItem?>(
        builder: (_) => EventFormPage(existingEvent: _event),
      ),
    );
    if (updated != null && mounted) {
      setState(() => _event = updated);
    }
  }

  Future<void> _confirmDeleteEvent() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Event?'),
        content: Text(
          'Event "${_event.title}" akan dihapus permanen dari aplikasi dan web PWS.',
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
      await EventApiService.deleteEvent(request, _event.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Event berhasil dihapus.'),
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

  String _formatDateTimeWib(DateTime dt) {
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
    final hh = wib.hour.toString().padLeft(2, '0');
    final mm = wib.minute.toString().padLeft(2, '0');
    return '$day ${months[wib.month - 1]} ${wib.year} $hh:$mm WIB';
  }

  Future<void> _toggleParticipation() async {
    final request = context.read<CookieRequest>();
    if (!_authStatus.authenticated) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const LoginPage()),
      );
      if (mounted) {
        _refreshDetail();
      }
      return;
    }

    setState(() => _isSubmittingParticipation = true);
    try {
      final updated = await EventApiService.toggleParticipate(
        request,
        _event.id,
      );
      if (!mounted) return;
      setState(() {
        _event = updated;
        _isSubmittingParticipation = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            updated.isRegistered
                ? 'Pendaftaran berhasil. Sampai bertemu di kegiatan!'
                : 'Keikutsertaan dibatalkan.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmittingParticipation = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _addComment() async {
    final request = context.read<CookieRequest>();
    if (!_authStatus.authenticated) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Silakan login terlebih dahulu untuk berkomentar.'),
        ),
      );
      return;
    }

    final text = _commentController.text.trim();
    if (text.isEmpty) return;

    setState(() => _isSubmittingComment = true);
    try {
      final created = await EventApiService.postComment(
        request,
        _event.id,
        text,
      );
      if (!mounted) return;
      setState(() {
        _comments = [..._comments, created];
        _commentController.clear();
        _isSubmittingComment = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmittingComment = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _deleteComment(EventCommentItem comment) async {
    final request = context.read<CookieRequest>();
    try {
      await EventApiService.deleteComment(request, comment.id);
      if (!mounted) return;
      setState(() {
        _comments = _comments.where((c) => c.id != comment.id).toList();
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Komentar dihapus.')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Widget _buildCoverImage() {
    final resolvedUrl = EventApiService.resolveMediaUrl(_event.imageUrl);
    if (resolvedUrl != null) {
      return Image.network(
        resolvedUrl,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _fallbackCover(),
      );
    }
    if (_event.imageAsset != null) {
      return Image.asset(_event.imageAsset!, fit: BoxFit.cover);
    }
    return _fallbackCover();
  }

  Widget _fallbackCover() {
    return Container(
      color: const Color(0xFFE7EFE0),
      alignment: Alignment.center,
      child: const Icon(
        Icons.eco_outlined,
        size: 52,
        color: Color(0xFF548147),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loggedIn = _authStatus.authenticated;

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
                  padding: const EdgeInsets.fromLTRB(18, 20, 18, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        child: Text(
                          'Events / ${_event.title}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF8C9486),
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(7),
                        child: AspectRatio(
                          aspectRatio: 2.1,
                          child: _buildCoverImage(),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Text(
                            _event.categoryLabel,
                            style: const TextStyle(
                              color: _green,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: _sagePanel,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              _event.statusLabel,
                              style: const TextStyle(
                                color: _statusFg,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _event.title,
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 25,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.6,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        _event.description,
                        style: const TextStyle(
                          color: Color(0xFF65705D),
                          fontSize: 14.5,
                          height: 1.65,
                        ),
                      ),
                      const SizedBox(height: 22),
                      const Text(
                        'Sebelum ikut kegiatan',
                        style: TextStyle(
                          color: _ink,
                          fontSize: 17.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _bullet('Catat jadwal dan lokasi kegiatan.'),
                      _bullet('Daftarkan keikutsertaan sebelum event dimulai.'),
                      _bullet('Hubungi penyelenggara untuk kebutuhan khusus.'),
                      const SizedBox(height: 22),
                      _buildSchedulePanel(loggedIn),
                      const SizedBox(height: 16),
                      _buildRegistrationInfoPanel(loggedIn),
                      if (_authStatus.canManage) ...[
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _isDeleting ? null : _openEditEvent,
                                icon: const Icon(Icons.edit_outlined, size: 17),
                                label: const Text('Edit event'),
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
                                    : _confirmDeleteEvent,
                                icon: const Icon(
                                  Icons.delete_outline,
                                  size: 17,
                                ),
                                label: Text(
                                  _isDeleting ? 'Menghapus…' : 'Hapus event',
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
                      Text(
                        'Komentar komunitas (${_comments.length})',
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 17.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (_isLoadingComments)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Center(
                            child: CircularProgressIndicator(color: _green),
                          ),
                        )
                      else if (_comments.isEmpty)
                        const Padding(
                          padding: EdgeInsets.only(bottom: 12),
                          child: Text(
                            'Belum ada komentar. Mulai diskusinya!',
                            style: TextStyle(color: _muted, fontSize: 14),
                          ),
                        )
                      else
                        ..._comments.map(
                          (comment) => Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(7),
                              border: Border.all(color: _border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      comment.username,
                                      style: const TextStyle(
                                        color: _ink,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                    if (comment.canDelete)
                                      TextButton(
                                        onPressed: () =>
                                            _deleteComment(comment),
                                        style: TextButton.styleFrom(
                                          foregroundColor: _danger,
                                          padding: EdgeInsets.zero,
                                          minimumSize: const Size(48, 28),
                                        ),
                                        child: const Text(
                                          'Hapus',
                                          style: TextStyle(fontSize: 12.5),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  comment.body,
                                  style: const TextStyle(
                                    color: Color(0xFF65705D),
                                    fontSize: 14,
                                    height: 1.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (loggedIn)
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: _border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Tulis komentar',
                                style: TextStyle(
                                  color: Color(0xFF52604E),
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 8),
                              TextField(
                                controller: _commentController,
                                maxLines: 3,
                                decoration: InputDecoration(
                                  hintText:
                                      'Bagikan pertanyaan atau pengalamanmu…',
                                  hintStyle: const TextStyle(
                                    color: Color(0xFFA0A69A),
                                    fontSize: 14,
                                  ),
                                  filled: true,
                                  fillColor: Colors.white,
                                  contentPadding: const EdgeInsets.all(12),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(6),
                                    borderSide: const BorderSide(
                                      color: _border,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(6),
                                    borderSide: const BorderSide(color: _green),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              ElevatedButton(
                                onPressed: _isSubmittingComment
                                    ? null
                                    : _addComment,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _green,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 10,
                                  ),
                                ),
                                child: Text(
                                  _isSubmittingComment
                                      ? 'Mengirim…'
                                      : 'Kirim komentar',
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: _border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Bergabung dalam percakapan',
                                style: TextStyle(
                                  color: _ink,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Masuk untuk menulis komentar event.',
                                style: TextStyle(color: _muted, fontSize: 13.5),
                              ),
                              const SizedBox(height: 10),
                              ElevatedButton(
                                onPressed: () async {
                                  await Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => const LoginPage(),
                                    ),
                                  );
                                  if (mounted) _refreshDetail();
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _green,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                                child: const Text('Masuk'),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 22),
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
                        child: const Text('← Kembali ke events'),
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

  Widget _buildSchedulePanel(bool loggedIn) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFEDF0E6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Catat jadwalnya',
            style: TextStyle(
              color: _ink,
              fontSize: 17.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          _metaPair('Mulai', _formatDateTimeWib(_event.startsAt)),
          _metaPair('Selesai', _formatDateTimeWib(_event.endsAt)),
          _metaPair(
            _event.isOnline ? 'Platform online' : 'Lokasi',
            _event.location,
          ),
          _metaPair('Peserta terdaftar', '${_event.registrationCount} orang'),
          const SizedBox(height: 14),
          if (_event.isRegistered) ...[
            const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: Text(
                '✓ Kamu sudah terdaftar.',
                style: TextStyle(
                  color: _green,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _isSubmittingParticipation
                    ? null
                    : _toggleParticipation,
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: _green,
                  side: const BorderSide(color: _outlineBorder),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: Text(
                  _isSubmittingParticipation
                      ? 'Memproses…'
                      : 'Batalkan keikutsertaan',
                ),
              ),
            ),
          ] else
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed:
                    (!_event.registrationOpen || _isSubmittingParticipation)
                    ? null
                    : _toggleParticipation,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _green,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: _green.withValues(alpha: 0.45),
                  disabledForegroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: Text(
                  !_event.registrationOpen
                      ? 'Pendaftaran ditutup'
                      : (_isSubmittingParticipation
                            ? 'Memproses…'
                            : (loggedIn
                                  ? 'Daftar kegiatan'
                                  : 'Masuk untuk mendaftar')),
                ),
              ),
            ),
          const SizedBox(height: 10),
          const Text(
            'Pendaftaran ditutup saat event dimulai. Semua waktu dalam WIB (UTC+7).',
            style: TextStyle(color: _muted, fontSize: 12.5, height: 1.45),
          ),
        ],
      ),
    );
  }

  Widget _buildRegistrationInfoPanel(bool loggedIn) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _sagePanel,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Informasi pendaftaran',
            style: TextStyle(
              color: _ink,
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          if (loggedIn) ...[
            _metaPair(
              'Kontak penyelenggara',
              (_event.organizerContact?.isNotEmpty ?? false)
                  ? _event.organizerContact!
                  : 'Belum tersedia',
            ),
            _metaPair(
              'Link pertemuan',
              (_event.meetingLink?.isNotEmpty ?? false)
                  ? _event.meetingLink!
                  : 'Belum tersedia',
            ),
          ] else
            const Text(
              'Masuk untuk melihat kontak penyelenggara dan link pertemuan. Setelah masuk, kembali ke halaman ini untuk mendaftar.',
              style: TextStyle(
                color: Color(0xFF52604E),
                fontSize: 13.5,
                height: 1.5,
              ),
            ),
        ],
      ),
    );
  }

  Widget _metaPair(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: Color(0xFF89917F), fontSize: 12.5),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(color: Color(0xFF52604E), fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _bullet(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '•  ',
            style: TextStyle(color: Color(0xFF73A162), fontSize: 15),
          ),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: Color(0xFF7C8575),
                fontSize: 14,
                height: 1.45,
              ),
            ),
          ),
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
