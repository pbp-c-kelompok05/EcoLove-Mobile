import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../auth/pages/login_page.dart';
import '../../models/event_model.dart';
import '../../services/event_api_service.dart';
import '../widgets/event_banner.dart';
import 'event_detail_page.dart';
import 'event_form_page.dart';

class EventsPage extends StatefulWidget {
  const EventsPage({super.key});

  @override
  State<EventsPage> createState() => _EventsPageState();
}

class _EventsPageState extends State<EventsPage> {
  static const Color _green = Color(0xFF287D35);
  static const Color _darkGreen = Color(0xFF102719);
  static const Color _cream = Color(0xFFFAF7F0);
  static const Color _ink = Color(0xFF1F3024);
  static const Color _muted = Color(0xFF68766B);
  static const Color _border = Color(0xFFE5E9DF);
  static const Color _outlineBorder = Color(0xFF99BBA0);
  static const Color _statusBg = Color(0xFFEFF4E8);
  static const Color _statusFg = Color(0xFF548147);

  final TextEditingController _searchController = TextEditingController();
  String _appliedQuery = '';
  String _selectedCategory = 'all';
  String _selectedStatus = 'all';

  List<EventItem> _events = [];
  EventAuthStatus _authStatus = const EventAuthStatus();
  bool _isLoading = true;
  String? _errorMessage;

  static const List<Map<String, String>> _categories = [
    {'value': 'all', 'label': 'Semua'},
    {'value': 'reuse', 'label': 'Reuse & Repair'},
    {'value': 'waste', 'label': 'Minim Sampah'},
    {'value': 'community', 'label': 'Komunitas'},
    {'value': 'lifestyle', 'label': 'Gaya Hidup'},
  ];

  static const List<Map<String, String>> _statusOptions = [
    {'value': 'all', 'label': 'Semua waktu'},
    {'value': 'upcoming', 'label': 'Mendatang'},
    {'value': 'ongoing', 'label': 'Berlangsung'},
    {'value': 'finished', 'label': 'Selesai'},
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _loadEvents(refreshAuth: true),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool get _hasActiveFilters =>
      _appliedQuery.isNotEmpty ||
      _selectedCategory != 'all' ||
      _selectedStatus != 'all';

  Future<void> _loadEvents({bool refreshAuth = false}) async {
    final request = context.read<CookieRequest>();
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final eventsFuture = EventApiService.fetchEvents(
        request,
        query: _appliedQuery,
        category: _selectedCategory,
        status: _selectedStatus,
      );
      if (refreshAuth) {
        final results = await Future.wait<Object>([
          EventApiService.fetchAuthStatus(request),
          eventsFuture,
        ]);
        if (!mounted) return;
        setState(() {
          _authStatus = results[0] as EventAuthStatus;
          _events = results[1] as List<EventItem>;
          _isLoading = false;
        });
      } else {
        final fetched = await eventsFuture;
        if (!mounted) return;
        setState(() {
          _events = fetched;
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

  Future<void> _openCreateEvent() async {
    final created = await Navigator.of(context).push<EventItem?>(
      MaterialPageRoute<EventItem?>(builder: (_) => const EventFormPage()),
    );
    if (created != null && mounted) {
      _loadEvents();
    }
  }

  void _applySearch() {
    setState(() => _appliedQuery = _searchController.text.trim());
    _loadEvents();
  }

  void _resetFilters() {
    setState(() {
      _searchController.clear();
      _appliedQuery = '';
      _selectedCategory = 'all';
      _selectedStatus = 'all';
    });
    _loadEvents();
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _cream,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: _green,
          onRefresh: () => _loadEvents(refreshAuth: true),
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
                        'Events',
                        style: TextStyle(
                          color: _green,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Langkah kecil. Dampak bersama.',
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
                        'Ikut kegiatan, bertemu komunitas, dan temukan cara baru untuk memberi bumi kesempatan.',
                        style: TextStyle(
                          color: _muted,
                          fontSize: 14.5,
                          height: 1.55,
                        ),
                      ),
                      const SizedBox(height: 18),
                      const EventBannerIllustration(),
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
                                hintText: 'Cari kegiatan atau lokasi…',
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
                            onPressed: _openCreateEvent,
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('Buat event'),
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
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _categories.map((cat) {
                          final isSelected = _selectedCategory == cat['value'];
                          return InkWell(
                            onTap: () {
                              setState(() => _selectedCategory = cat['value']!);
                              _loadEvents();
                            },
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected ? _green : Colors.white,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: isSelected
                                      ? _green
                                      : const Color(0xFFE4EBDF),
                                ),
                              ),
                              child: Text(
                                cat['label']!,
                                style: TextStyle(
                                  color: isSelected ? Colors.white : _green,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: _border),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedStatus,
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
                            items: _statusOptions
                                .map(
                                  (opt) => DropdownMenuItem<String>(
                                    value: opt['value'],
                                    child: Text(opt['label']!),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _selectedStatus = value);
                                _loadEvents();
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
                          '${_events.length} kegiatan ${_hasActiveFilters ? 'ditemukan' : 'untuk kamu'}',
                          style: const TextStyle(color: _muted, fontSize: 13.5),
                        ),
                        const SizedBox(height: 12),
                        if (_events.isEmpty)
                          _buildEmptyBox()
                        else
                          ..._events.map(
                            (event) => Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: _EventWebCard(
                                event: event,
                                dateTimeLabel: _formatDateTimeWib(
                                  event.startsAt,
                                ),
                                statusBg: _statusBg,
                                statusFg: _statusFg,
                                onTap: () async {
                                  await Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) =>
                                          EventDetailPage(event: event),
                                    ),
                                  );
                                  if (mounted) {
                                    _loadEvents();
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
            'Gagal memuat kegiatan',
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
            onPressed: _loadEvents,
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
                : 'Belum ada event yang dipublikasikan.',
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
                  _loadEvents(refreshAuth: true);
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

class _EventWebCard extends StatelessWidget {
  final EventItem event;
  final String dateTimeLabel;
  final Color statusBg;
  final Color statusFg;
  final VoidCallback onTap;

  const _EventWebCard({
    required this.event,
    required this.dateTimeLabel,
    required this.statusBg,
    required this.statusFg,
    required this.onTap,
  });

  static const Color _green = Color(0xFF287D35);
  static const Color _ink = Color(0xFF1F3024);
  static const Color _muted = Color(0xFF68766B);
  static const Color _border = Color(0xFFE5E9DF);
  static const Color _outlineBorder = Color(0xFF99BBA0);

  Widget _buildThumbnail() {
    final resolvedUrl = EventApiService.resolveMediaUrl(event.imageUrl);
    if (resolvedUrl != null) {
      return Image.network(
        resolvedUrl,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _fallbackThumb(),
      );
    }
    if (event.imageAsset != null) {
      return Image.asset(event.imageAsset!, fit: BoxFit.cover);
    }
    return _fallbackThumb();
  }

  Widget _fallbackThumb() {
    return Container(
      color: const Color(0xFFE7EFE0),
      alignment: Alignment.center,
      child: const Icon(
        Icons.eco_outlined,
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
                  event.categoryLabel,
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
                    event.title,
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                      height: 1.35,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  dateTimeLabel,
                  style: const TextStyle(color: _muted, fontSize: 13),
                ),
                const SizedBox(height: 2),
                Text(
                  '${event.isOnline ? 'Online' : 'Offline'} · ${event.location}',
                  style: const TextStyle(color: _muted, fontSize: 13),
                ),
                const SizedBox(height: 8),
                Text(
                  event.description,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 13.5,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    event.statusLabel,
                    style: TextStyle(
                      color: statusFg,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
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
                          'Lihat detail',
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
