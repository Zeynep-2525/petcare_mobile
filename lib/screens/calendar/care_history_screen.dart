import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/care_event.dart';
import '../../providers/care_provider.dart';
import 'care_type_ui.dart';

/// Aktif hayvanın tamamlanmış bakım kayıtlarını kategoriye göre filtreleyerek
/// en yeniden eskiye listeler.
class CareHistoryScreen extends StatelessWidget {
  const CareHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final care = context.watch<CareProvider>();
    final petId = care.activePetId;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Geçmiş Bakım Kayıtları'),),
      body: petId == null
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Geçmişi görmek için önce bir evcil hayvan ekleyin veya seçin.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : Column(
              children: [
                _buildFilters(context, care),
                const Divider(height: 1),
                Expanded(child: _buildList(care)),
              ],
            ),
    );
  }

  /// Tümü, Aşı, Veteriner, İlaç, Banyo filtre çipleri.
  Widget _buildFilters(BuildContext context, CareProvider care) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          ChoiceChip(
            label: const Text('Tümü'),
            selected: care.historyType == null,
            onSelected: (_) => context.read<CareProvider>().setHistoryType(null),
          ),
          for (final type in careTypes) ...[
            const SizedBox(width: 8),
            ChoiceChip(
              avatar: Icon(careTypeIcon(type), size: 18),
              label: Text(careTypeLabel(type)),
              selected: care.historyType == type,
              onSelected: (_) =>
                  context.read<CareProvider>().setHistoryType(type),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildList(CareProvider care) {
    final events = care.completedEvents;

    if (care.isLoading && events.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (events.isEmpty) {
      final type = care.historyType;
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            type == null
                ? 'Henüz tamamlanmış bakım kaydı yok.'
                : '${careTypeLabel(type)} kategorisinde tamamlanmış kayıt yok.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
      itemCount: events.length,
      itemBuilder: (context, index) => _buildTile(events[index]),
    );
  }

  Widget _buildTile(CareEvent event) {
    final color = careTypeColor(event.type);
    final notes = event.notes;
    final hasNotes = notes != null && notes.isNotEmpty;
    final dateText =
        '${formatDate(event.scheduledAt)} • ${formatTime(event.scheduledAt)}';

    return Card(
      child: ListTile(
        isThreeLine: hasNotes,
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.15),
          child: Icon(careTypeIcon(event.type), color: color),
        ),
        title: Text(event.title),
        subtitle: Text(
          hasNotes ? '$dateText\n$notes' : dateText,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Text(
          careTypeLabel(event.type),
          style: TextStyle(color: color, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
} 