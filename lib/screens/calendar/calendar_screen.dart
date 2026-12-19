import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../database/pet_dao.dart';
import '../../models/care_event.dart';
import '../../models/pet.dart';
import '../../providers/care_provider.dart';
import 'care_type_ui.dart';
import 'event_form_screen.dart';
import 'care_history_screen.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  static const String _locale = 'tr_TR';

  late final Future<void> _localeReady =
      initializeDateFormatting(_locale);

  @override
  Widget build(BuildContext context) {
    final care = context.watch<CareProvider>();
    final petId = care.activePetId;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bakım Takvimi'),
        actions: [
          IconButton(
            tooltip: 'Bakım Geçmişi',
            icon: const Icon(Icons.history),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const CareHistoryScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: FutureBuilder<void>(
        future: _localeReady,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (petId == null) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Takvimi görmek için önce bir evcil hayvan ekleyin veya seçin.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return _buildBody(care, petId);
        },
      ),
      floatingActionButton: petId == null
          ? null
          : FloatingActionButton.extended(
              heroTag: 'calendar_add_event',
              onPressed: () => _openForm(petId),
              icon: const Icon(Icons.add),
              label: const Text('Etkinlik Ekle'),
            ),
    );
  }

  Widget _buildBody(CareProvider care, int petId) {
    final scheme = Theme.of(context).colorScheme;
    final dayEvents = care.selectedDayEvents;

    return Column(
      children: [
        TableCalendar<CareEvent>(
          locale: _locale,
          firstDay: DateTime.utc(2000, 1, 1),
          lastDay: DateTime.utc(2100, 12, 31),
          focusedDay: care.focusedDay,
          startingDayOfWeek: StartingDayOfWeek.monday,
          availableCalendarFormats: const {
            CalendarFormat.month: 'Ay',
          },
          calendarFormat: CalendarFormat.month,
          rowHeight: 44,
          daysOfWeekHeight: 24,
          headerStyle: const HeaderStyle(
            formatButtonVisible: false,
            titleCentered: true,
          ),
          calendarStyle: CalendarStyle(
            todayDecoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.25),
              shape: BoxShape.circle,
            ),
            selectedDecoration: BoxDecoration(
              color: scheme.primary,
              shape: BoxShape.circle,
            ),
          ),
          selectedDayPredicate: (day) =>
              isSameDay(care.selectedDay, day),
          eventLoader: care.eventsForDay,
          onDaySelected: care.selectDay,
          onPageChanged: care.changeFocusedDay,
          calendarBuilders: CalendarBuilders<CareEvent>(
            markerBuilder: (context, day, events) {
              if (events.isEmpty) return null;

              final types = events.map((e) => e.type).toSet().take(3);

              return Positioned(
                bottom: 4,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final type in types)
                      Container(
                        width: 6,
                        height: 6,
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        decoration: BoxDecoration(
                          color: careTypeColor(type),
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  DateFormat('d MMMM y', _locale)
                      .format(care.selectedDay),
                  style: Theme.of(context).textTheme.titleMedium,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              TextButton.icon(
                onPressed: () => _generateVaccineSchedule(petId),
                icon: const Icon(Icons.vaccines),
                label: const Text('Aşı Takvimi'),
              ),
            ],
          ),
        ),
        Expanded(
          child: dayEvents.isEmpty
              ? const Center(
                  child: Text('Bu gün için etkinlik yok'),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 88),
                  itemCount: dayEvents.length,
                  itemBuilder: (context, index) =>
                      _buildEventTile(care, dayEvents[index], petId),
                ),
        ),
      ],
    );
  }

  Widget _buildEventTile(
    CareProvider care,
    CareEvent event,
    int petId,
  ) {
    final color = careTypeColor(event.type);

    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.15),
          child: Icon(
            careTypeIcon(event.type),
            color: color,
          ),
        ),
        title: Text(
          event.title,
          style: event.isCompleted
              ? const TextStyle(
                  decoration: TextDecoration.lineThrough,
                )
              : null,
        ),
        subtitle: Text(
          '${careTypeLabel(event.type)} • ${formatTime(event.scheduledAt)}',
        ),
        trailing: event.isCompleted
            ? const Icon(Icons.check_circle, color: Colors.green)
            : IconButton(
                icon: const Icon(Icons.check_circle_outline),
                tooltip: 'Tamamlandı olarak işaretle',
                onPressed: () => care.markAsCompleted(event),
              ),
        onTap: () => _showDetails(petId, event),
      ),
    );
  }

  void _showDetails(int petId, CareEvent event) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.title,
                  style: Theme.of(sheetContext).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                _detailRow(
                  careTypeIcon(event.type),
                  careTypeLabel(event.type),
                ),
                _detailRow(
                  Icons.schedule,
                  '${formatDate(event.scheduledAt)} • ${formatTime(event.scheduledAt)}',
                ),
                _detailRow(
                  Icons.notifications,
                  event.notificationId != null
                      ? 'Bildirim açık'
                      : 'Bildirim kapalı',
                ),
                if (event.notes != null && event.notes!.isNotEmpty)
                  _detailRow(Icons.notes, event.notes!),
                if (event.isCompleted)
                  _detailRow(Icons.check_circle, 'Tamamlandı'),
                const SizedBox(height: 16),
                Row(
                  children: [
                    if (!event.isCompleted)
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () {
                            Navigator.of(sheetContext).pop();
                            context.read<CareProvider>()
                                .markAsCompleted(event);
                          },
                          icon: const Icon(Icons.check),
                          label: const Text('Tamamlandı'),
                        ),
                      )
                    else
                      const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.edit),
                      tooltip: 'Düzenle',
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        _openForm(petId, event: event);
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline),
                      tooltip: 'Sil',
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        _confirmDelete(event);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _detailRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }

  Future<void> _openForm(
    int petId, {
    CareEvent? event,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => EventFormScreen(
          petId: petId,
          event: event,
          initialDate: context.read<CareProvider>().selectedDay,
        ),
      ),
    );
  }

  Future<void> _confirmDelete(CareEvent event) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Etkinlik silinsin mi?'),
        content: Text('"${event.title}" kalıcı olarak silinecek.'),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await context.read<CareProvider>().deleteEvent(event);
    }
  }

  Future<void> _generateVaccineSchedule(int petId) async {
    final care = context.read<CareProvider>();
    final messenger = ScaffoldMessenger.of(context);

    final pet = await PetDao().getPetById(petId);

    if (!mounted) return;

    if (pet == null) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Evcil hayvan bulunamadı.'),
        ),
      );
      return;
    }

    if (pet.species != Pet.speciesCat &&
        pet.species != Pet.speciesDog) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Otomatik aşı takvimi yalnızca kedi ve köpekler için hazırlandı.',
          ),
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Aşı takvimi oluşturulsun mu?'),
        content: Text(
          '${pet.name} için doğum tarihine göre önerilen aşı ve bakım '
          'kayıtları takvime eklenecek. Tarihler yalnızca önerilerdir; '
          'veteriner hekiminize danışarak kontrol edin ve gerekirse değiştirin.',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(true),
            child: const Text('Oluştur'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final count = await care.generateVaccineSchedule(pet);

    if (!mounted) return;

    final message = count > 0
        ? '$count etkinlik takvime eklendi.'
        : care.errorMessage ??
            'Yeni etkinlik eklenmedi. Takvim zaten oluşturulmuş olabilir.';

    messenger.showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}