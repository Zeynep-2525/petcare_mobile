import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../models/care_event.dart';
import '../../models/pet.dart';
import '../../providers/care_provider.dart';
import '../../providers/pet_provider.dart';
import '../../providers/tracking_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/pet_avatar.dart';
import '../calendar/care_type_ui.dart';
import '../profile/pet_form_screen.dart';
import '../settings/settings_screen.dart';

/// Ana ekran: aktif hayvanın günlük mama/su takibi ve yaklaşan bakımlar.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _openSettings(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const SettingsScreen()));
  }

  void _openAddPetScreen(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const PetFormScreen()));
  }

  /// Ekranın altında kısa bir bilgi mesajı gösterir.
  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Provider işlemi başarısız olursa hata mesajını gösterir.
  void _showErrorIfFailed(
    BuildContext context,
    bool success,
    TrackingProvider tracking,
  ) {
    if (!success && context.mounted) {
      _showMessage(context, tracking.errorMessage ?? 'İşlem başarısız oldu.');
    }
  }

  Future<void> _undoLastChange(
    BuildContext context,
    TrackingProvider tracking,
  ) async {
    final success = await tracking.undoLastChange();
    if (!context.mounted) return;
    if (success) {
      _showMessage(context, 'Son ekleme geri alındı.');
    } else {
      _showErrorIfFailed(context, success, tracking);
    }
  }

  /// Bugünkü su ve mama miktarını elle düzenleme penceresini açar.
  Future<void> _openEditDialog(
    BuildContext context,
    TrackingProvider tracking,
  ) async {
    final result = await showDialog<({int water, int food})>(
      context: context,
      builder:
          (_) => _EditConsumptionDialog(
            initialWater: tracking.todayWater,
            initialFood: tracking.todayFood,
          ),
    );
    if (result == null) return; // Kullanıcı vazgeçti

    final success = await tracking.setTodayConsumption(
      water: result.water,
      food: result.food,
    );
    if (!context.mounted) return;
    if (success) {
      _showMessage(context, 'Bugünkü tüketim güncellendi.');
    } else {
      _showErrorIfFailed(context, success, tracking);
    }
  }

  @override
  Widget build(BuildContext context) {
    final petProvider = context.watch<PetProvider>();
    final tracking = context.watch<TrackingProvider>();
    final pets = petProvider.pets;
    final selectedPet = petProvider.selectedPet;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ana Sayfa'),
        actions: [
          IconButton(
            tooltip: 'Ayarlar',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => _openSettings(context),
          ),
        ],
      ),
      body: _buildBody(context, petProvider, tracking, pets, selectedPet),
    );
  }

  Widget _buildBody(
    BuildContext context,
    PetProvider petProvider,
    TrackingProvider tracking,
    List<Pet> pets,
    Pet? selectedPet,
  ) {
    if (petProvider.isLoading && pets.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (pets.isEmpty || selectedPet == null) {
      return EmptyState(
        icon: Icons.pets,
        title: 'Henüz Evcil Hayvan Yok',
        subtitle:
            'Günlük mama ve su takibine başlamak için önce bir evcil hayvan ekle.',
        actionLabel: 'Evcil Hayvan Ekle',
        onAction: () => _openAddPetScreen(context),
      );
    }

    final theme = Theme.of(context);

    return RefreshIndicator(
      // Aşağı çekince tüketim ve bakım verileri veritabanından yeniden okunur
      onRefresh: () async {
        final care = context.read<CareProvider>();
        await tracking.loadData();
        await care.refresh();
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          // 1. Aktif hayvan seçici
          _PetSelector(
            pets: pets,
            selectedPetId: selectedPet.id,
            onSelected: petProvider.selectPet,
          ),
          const SizedBox(height: 16),

          // 2. Bugünkü tüketim başlığı + geri al / düzenle butonları
          Row(
            children: [
              Expanded(
                child: Text('Bugünkü Tüketim', style: theme.textTheme.titleMedium),
              ),
              IconButton(
                tooltip: 'Son eklemeyi geri al',
                icon: const Icon(Icons.undo),
                onPressed:
                    tracking.canUndo
                        ? () => _undoLastChange(context, tracking)
                        : null,
              ),
              IconButton(
                tooltip: 'Elle düzenle',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => _openEditDialog(context, tracking),
              ),
            ],
          ),
          if (tracking.isLoading) const LinearProgressIndicator(),
          const SizedBox(height: 8),

          // 3. Su ve mama için dairesel ilerleme kartları
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _ConsumptionCard(
                  title: 'Su',
                  icon: Icons.water_drop_outlined,
                  color: AppTheme.waterColor,
                  amount: tracking.todayWater,
                  target: tracking.waterTarget,
                  unit: 'ml',
                  progress: tracking.waterProgress,
                  buttonLabel: '+${TrackingProvider.waterStep} ml Su',
                  onAdd: () async {
                    final success = await tracking.addWater();
                    if (context.mounted) {
                      _showErrorIfFailed(context, success, tracking);
                    }
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ConsumptionCard(
                  title: 'Mama',
                  icon: Icons.restaurant_outlined,
                  color: AppTheme.foodColor,
                  amount: tracking.todayFood,
                  target: tracking.foodTarget,
                  unit: 'g',
                  progress: tracking.foodProgress,
                  buttonLabel: '+${TrackingProvider.foodStep} g Mama',
                  onAdd: () async {
                    final success = await tracking.addFood();
                    if (context.mounted) {
                      _showErrorIfFailed(context, success, tracking);
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // 4. Yaklaşan bakımlar
          Text('Yaklaşan Bakımlar', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          const _UpcomingCareSection(),
        ],
      ),
    );
  }
}

/// Aktif evcil hayvanı seçmek için yatay kaydırılabilir çip listesi.
class _PetSelector extends StatelessWidget {
  final List<Pet> pets;
  final int? selectedPetId;
  final ValueChanged<Pet> onSelected;

  const _PetSelector({
    required this.pets,
    required this.selectedPetId,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: pets.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final pet = pets[index];
          return ChoiceChip(
            avatar: PetAvatar(
              photoPath: pet.photoPath,
              species: pet.species,
              radius: 12,
            ),
            label: Text(pet.name),
            selected: pet.id == selectedPetId,
            onSelected: (_) => onSelected(pet),
          );
        },
      ),
    );
  }
}

/// Su veya mama için dairesel ilerleme göstergesi ve hızlı ekleme butonu.
class _ConsumptionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final int amount;
  final int target;
  final String unit;
  final double progress;
  final String buttonLabel;
  final VoidCallback onAdd;

  const _ConsumptionCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.amount,
    required this.target,
    required this.unit,
    required this.progress,
    required this.buttonLabel,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final percent = (progress * 100).round();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(width: 6),
                Text(title, style: theme.textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 16),

            // Dairesel gösterge ve ortasında miktar bilgisi
            SizedBox(
              width: 110,
              height: 110,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 10,
                    strokeCap: StrokeCap.round,
                    color: color,
                    backgroundColor: color.withValues(alpha: 0.15),
                  ),
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$amount',
                          style: theme.textTheme.headlineSmall,
                        ),
                        Text(
                          target > 0 ? '/ $target $unit' : unit,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              target > 0 ? '%$percent tamamlandı' : 'Hedef belirlenmedi',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: onAdd,
                style: FilledButton.styleFrom(
                  backgroundColor: color,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                child: FittedBox(child: Text(buttonLabel)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Yaklaşan bakımlar bölümü: CareProvider'dan gelen, aktif hayvanın
/// tamamlanmamış en yakın 3 etkinliğini listeler.
class _UpcomingCareSection extends StatelessWidget {
  const _UpcomingCareSection();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final care = context.watch<CareProvider>();
    final events = care.upcomingEvents;

    if (events.isEmpty) {
      return Card(
        child: ListTile(
          leading: Icon(Icons.event_note_outlined, color: colorScheme.primary),
          title: Text(care.errorMessage ?? 'Yaklaşan bakım bulunmuyor'),
          subtitle: const Text(
            'Aşı, veteriner ve bakım hatırlatmaları burada görünecek.',
          ),
        ),
      );
    }

    return Card(
      child: Column(
        children: [for (final event in events) _UpcomingCareTile(event: event)],
      ),
    );
  }
}

/// Yaklaşan tek bir bakım etkinliğinin satırı: simge, başlık, tür ve tarih.
class _UpcomingCareTile extends StatelessWidget {
  final CareEvent event;

  const _UpcomingCareTile({required this.event});

  @override
  Widget build(BuildContext context) {
    // Simge ve renkler takvim ekranıyla aynı yerden gelir
    final color = careTypeColor(event.type);

    return ListTile(
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.15),
        child: Icon(careTypeIcon(event.type), color: color),
      ),
      title: Text(event.title),
      subtitle: Text(
        '${careTypeLabel(event.type)} • ${formatDate(event.scheduledAt)} '
        '${formatTime(event.scheduledAt)}',
      ),
    );
  }
}

/// Bugünkü su ve mama miktarını elle düzenlemek için açılan pencere.
/// Kaydet'e basılınca (water, food) değerlerini, vazgeçilirse null döndürür.
class _EditConsumptionDialog extends StatefulWidget {
  final int initialWater;
  final int initialFood;

  const _EditConsumptionDialog({
    required this.initialWater,
    required this.initialFood,
  });

  @override
  State<_EditConsumptionDialog> createState() => _EditConsumptionDialogState();
}

class _EditConsumptionDialogState extends State<_EditConsumptionDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _waterController;
  late final TextEditingController _foodController;

  @override
  void initState() {
    super.initState();
    _waterController = TextEditingController(text: '${widget.initialWater}');
    _foodController = TextEditingController(text: '${widget.initialFood}');
  }

  @override
  void dispose() {
    // Bellek sızıntısını önlemek için controller'lar kapatılır
    _waterController.dispose();
    _foodController.dispose();
    super.dispose();
  }

  /// Boş veya sayı olmayan değerleri reddeder.
  String? _validateAmount(String? value) {
    final number = int.tryParse(value?.trim() ?? '');
    if (number == null) return 'Geçerli bir sayı girin';
    if (number < 0) return 'Negatif olamaz';
    return null;
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop((
      water: int.parse(_waterController.text.trim()),
      food: int.parse(_foodController.text.trim()),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Bugünkü Tüketimi Düzenle'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _waterController,
              decoration: const InputDecoration(
                labelText: 'Su',
                suffixText: 'ml',
                prefixIcon: Icon(Icons.water_drop_outlined),
              ),
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              validator: _validateAmount,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _foodController,
              decoration: const InputDecoration(
                labelText: 'Mama',
                suffixText: 'g',
                prefixIcon: Icon(Icons.restaurant_outlined),
              ),
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              validator: _validateAmount,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Vazgeç'),
        ),
        FilledButton(onPressed: _save, child: const Text('Kaydet')),
      ],
    );
  }
}
