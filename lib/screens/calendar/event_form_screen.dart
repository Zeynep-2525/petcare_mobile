import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/care_event.dart';
import '../../providers/care_provider.dart';
import 'care_type_ui.dart';

/// Yeni bakım etkinliği ekler veya mevcut etkinliği düzenler.
/// Kaydedilirse Navigator.pop(context, true) ile geri döner.
class EventFormScreen extends StatefulWidget {
  final int petId;

  /// Doluysa düzenleme modunda açılır.
  final CareEvent? event;

  /// Yeni etkinlikte başlangıç tarihi (takvimde seçili gün).
  final DateTime? initialDate;

  const EventFormScreen({
    super.key,
    required this.petId,
    this.event,
    this.initialDate,
  });

  @override
  State<EventFormScreen> createState() => _EventFormScreenState();
}

class _EventFormScreenState extends State<EventFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _notesController;

  late String _type;
  late DateTime _date;
  late TimeOfDay _time;
  late bool _notify;
  bool _saving = false;

  bool get _isEditing => widget.event != null;

  @override
  void initState() {
    super.initState();
    final e = widget.event;

    _titleController = TextEditingController(text: e?.title ?? '');
    _notesController = TextEditingController(text: e?.notes ?? '');
    _type = e?.type ?? CareEvent.typeVaccine;

    final base = e?.scheduledAt ?? widget.initialDate ?? DateTime.now();
    _date = DateTime(base.year, base.month, base.day);
    _time = e != null
        ? TimeOfDay.fromDateTime(e.scheduledAt)
        : const TimeOfDay(hour: 10, minute: 0);

    // Yeni kayıtta bildirim varsayılan olarak açık gelir
    _notify = e == null ? true : e.notificationId != null;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  DateTime get _scheduledAt =>
      DateTime(_date.year, _date.month, _date.day, _time.hour, _time.minute);

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked != null) {
      setState(() => _time = picked);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    final provider = context.read<CareProvider>();

    final notes = _notesController.text.trim();
    final event = CareEvent(
      id: widget.event?.id,
      petId: widget.petId,
      type: _type,
      title: _titleController.text.trim(),
      notes: notes.isEmpty ? null : notes,
      scheduledAt: _scheduledAt,
      isCompleted: widget.event?.isCompleted ?? false,
    );

    final bool ok;
    if (_isEditing) {
      ok = await provider.updateEvent(event, notify: _notify);
    } else {
      ok = (await provider.addEvent(event, notify: _notify)) != null;
    }

    if (!mounted) return;

    if (ok) {
      Navigator.pop(context, true);
    } else {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Etkinlik kaydedilemedi.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPast = _scheduledAt.isBefore(DateTime.now());

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Etkinliği Düzenle' : 'Yeni Bakım Etkinliği'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Etkinlik türü', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final type in careTypes)
                  ChoiceChip(
                    avatar: Icon(careTypeIcon(type), size: 18),
                    label: Text(careTypeLabel(type)),
                    selected: _type == type,
                    onSelected: (_) => setState(() => _type = type),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _titleController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Başlık',
                hintText: 'Örn. Kuduz aşısı',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Lütfen bir başlık girin';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _notesController,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Açıklama / notlar (isteğe bağlı)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickDate,
                    icon: const Icon(Icons.calendar_today),
                    label: Text(formatDate(_date)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickTime,
                    icon: const Icon(Icons.access_time),
                    label: Text(
                      '${_time.hour.toString().padLeft(2, '0')}:'
                      '${_time.minute.toString().padLeft(2, '0')}',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Bildirim gönder'),
              subtitle: Text(
                isPast
                    ? 'Geçmiş tarih için bildirim kurulmaz'
                    : 'Etkinlik saatinde telefona bildirim düşer',
              ),
              value: _notify,
              onChanged: (value) => setState(() => _notify = value),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save),
              label: const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );
  }
} 