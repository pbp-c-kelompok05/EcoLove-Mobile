import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../models/event_model.dart';
import '../../services/event_api_service.dart';

class EventFormPage extends StatefulWidget {
  final EventItem? existingEvent;

  const EventFormPage({super.key, this.existingEvent});

  @override
  State<EventFormPage> createState() => _EventFormPageState();
}

class _EventFormPageState extends State<EventFormPage> {
  static const Color _green = Color(0xFF287D35);
  static const Color _darkGreen = Color(0xFF102719);
  static const Color _cream = Color(0xFFFAF7F0);
  static const Color _ink = Color(0xFF1F3024);
  static const Color _muted = Color(0xFF68766B);
  static const Color _border = Color(0xFFE5E9DF);
  static const Color _outlineBorder = Color(0xFF99BBA0);

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _locationController;
  late final TextEditingController _contactController;
  late final TextEditingController _meetingLinkController;

  late String _category;
  late bool _isOnline;
  late DateTime _startsAt;
  late DateTime _endsAt;
  bool _isSaving = false;

  static const List<Map<String, String>> _categories = [
    {'value': 'reuse', 'label': 'Reuse & Repair'},
    {'value': 'waste', 'label': 'Minim Sampah'},
    {'value': 'community', 'label': 'Komunitas'},
    {'value': 'lifestyle', 'label': 'Gaya Hidup'},
  ];

  bool get _isEditing => widget.existingEvent != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existingEvent;
    _titleController = TextEditingController(text: e?.title ?? '');
    _descriptionController = TextEditingController(text: e?.description ?? '');
    _locationController = TextEditingController(text: e?.location ?? '');
    _contactController = TextEditingController(text: e?.organizerContact ?? '');
    _meetingLinkController = TextEditingController(text: e?.meetingLink ?? '');
    _category = e?.category ?? 'reuse';
    _isOnline = e?.isOnline ?? false;
    final defaultStart = DateTime.now().add(const Duration(days: 2));
    _startsAt = e?.startsAt.toLocal() ??
        DateTime(defaultStart.year, defaultStart.month, defaultStart.day, 9, 0);
    _endsAt = e?.endsAt.toLocal() ?? _startsAt.add(const Duration(hours: 2));
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    _contactController.dispose();
    _meetingLinkController.dispose();
    super.dispose();
  }

  String _formatDateTime(DateTime dt) {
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
    final d = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$d ${months[dt.month - 1]} ${dt.year} $hh:$mm WIB';
  }

  Future<void> _pickDateTime({required bool isStart}) async {
    final current = isStart ? _startsAt : _endsAt;
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2024),
      lastDate: DateTime(2032),
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (pickedTime == null || !mounted) return;

    final combined = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );

    setState(() {
      if (isStart) {
        _startsAt = combined;
        if (_endsAt.isBefore(_startsAt)) {
          _endsAt = _startsAt.add(const Duration(hours: 2));
        }
      } else {
        _endsAt = combined;
      }
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;

    if (_endsAt.isBefore(_startsAt)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Waktu selesai tidak boleh sebelum waktu mulai.'),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    final request = context.read<CookieRequest>();
    final payload = <String, dynamic>{
      'title': _titleController.text.trim(),
      'category': _category,
      'description': _descriptionController.text.trim(),
      'starts_at': _startsAt.toUtc().toIso8601String(),
      'ends_at': _endsAt.toUtc().toIso8601String(),
      'location': _locationController.text.trim(),
      'is_online': _isOnline,
      'organizer_contact': _contactController.text.trim(),
      'meeting_link': _meetingLinkController.text.trim(),
    };

    try {
      final saved = _isEditing
          ? await EventApiService.updateEvent(
              request,
              widget.existingEvent!.id,
              payload,
            )
          : await EventApiService.createEvent(request, payload);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'Event berhasil diperbarui!'
                : 'Event berhasil dibuat!',
          ),
          backgroundColor: _green,
        ),
      );
      Navigator.of(context).pop(saved);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFFA0A69A), fontSize: 14),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: _border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: _green),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: Color(0xFFBC493C)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: Color(0xFFBC493C)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _cream,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [_darkGreen, Color(0xFF347C38)],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: Colors.white,
                      ),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 34,
                        minHeight: 34,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _isEditing ? 'Edit Event' : 'Buat Event',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 22, 18, 32),
                child: Form(
                  key: _formKey,
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Informasi Kegiatan',
                          style: TextStyle(
                            color: _green,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 14),
                        _label('Judul event'),
                        TextFormField(
                          controller: _titleController,
                          decoration: _inputDecoration(
                            'Contoh: Workshop Repair Pakaian',
                          ),
                          validator: (v) =>
                              (v == null || v.trim().isEmpty)
                                  ? 'Judul wajib diisi.'
                                  : null,
                        ),
                        const SizedBox(height: 14),
                        _label('Kategori'),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: _border),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _category,
                              isExpanded: true,
                              icon: const Icon(
                                Icons.keyboard_arrow_down_rounded,
                                color: _green,
                              ),
                              style: const TextStyle(
                                color: _ink,
                                fontSize: 14,
                              ),
                              items: _categories
                                  .map(
                                    (c) => DropdownMenuItem<String>(
                                      value: c['value'],
                                      child: Text(c['label']!),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() => _category = val);
                                }
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        _label('Deskripsi'),
                        TextFormField(
                          controller: _descriptionController,
                          maxLines: 4,
                          decoration: _inputDecoration(
                            'Jelaskan kegiatan, manfaat, dan hal yang perlu dibawa…',
                          ),
                          validator: (v) =>
                              (v == null || v.trim().isEmpty)
                                  ? 'Deskripsi wajib diisi.'
                                  : null,
                        ),
                        const SizedBox(height: 14),
                        _label('Waktu Mulai (WIB)'),
                        _datePickerTile(
                          _formatDateTime(_startsAt),
                          () => _pickDateTime(isStart: true),
                        ),
                        const SizedBox(height: 14),
                        _label('Waktu Selesai (WIB)'),
                        _datePickerTile(
                          _formatDateTime(_endsAt),
                          () => _pickDateTime(isStart: false),
                        ),
                        const SizedBox(height: 14),
                        _label('Lokasi / Platform'),
                        TextFormField(
                          controller: _locationController,
                          decoration: _inputDecoration(
                            'Contoh: Taman Lingkar UI, Depok / Zoom',
                          ),
                          validator: (v) =>
                              (v == null || v.trim().isEmpty)
                                  ? 'Lokasi wajib diisi.'
                                  : null,
                        ),
                        const SizedBox(height: 10),
                        SwitchListTile.adaptive(
                          value: _isOnline,
                          activeTrackColor: _green,
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'Acara online',
                            style: TextStyle(color: _ink, fontSize: 14),
                          ),
                          onChanged: (val) => setState(() => _isOnline = val),
                        ),
                        const SizedBox(height: 10),
                        _label('Kontak penyelenggara (opsional)'),
                        TextFormField(
                          controller: _contactController,
                          decoration: _inputDecoration(
                            'Email / WhatsApp / Instagram penyelenggara',
                          ),
                        ),
                        const SizedBox(height: 14),
                        _label('Link pertemuan (opsional)'),
                        TextFormField(
                          controller: _meetingLinkController,
                          keyboardType: TextInputType.url,
                          decoration: _inputDecoration('https://...'),
                        ),
                        const SizedBox(height: 22),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: _isSaving
                                    ? null
                                    : () => Navigator.of(context).pop(),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: _green,
                                  side: const BorderSide(color: _outlineBorder),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                ),
                                child: const Text('Batal'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: _isSaving ? null : _submit,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _green,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                ),
                                child: Text(
                                  _isSaving
                                      ? 'Menyimpan…'
                                      : (_isEditing
                                            ? 'Simpan Perubahan'
                                            : 'Publikasikan Event'),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          color: _muted,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _datePickerTile(String value, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: _border),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(value, style: const TextStyle(color: _ink, fontSize: 14)),
            const Icon(Icons.calendar_today_outlined, size: 18, color: _green),
          ],
        ),
      ),
    );
  }
}
