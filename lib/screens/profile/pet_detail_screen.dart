import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/pet.dart';
import '../../providers/pet_provider.dart';
import '../../widgets/pet_avatar.dart';
import 'pet_form_screen.dart';

class PetDetailScreen extends StatelessWidget {
  final int petId;

  const PetDetailScreen({super.key, required this.petId});

  String _speciesLabel(String species) {
    switch (species) {
      case Pet.speciesCat:
        return 'Kedi';
      case Pet.speciesDog:
        return 'Köpek';
      default:
        return 'Diğer';
    }
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day.$month.${date.year}';
  }

  String _calculateAge(DateTime birthDate) {
    final now = DateTime.now();
    if (birthDate.isAfter(now)) return '0 ay';

    int years = now.year - birthDate.year;
    int months = now.month - birthDate.month;

    if (now.day < birthDate.day) {
      months--;
    }
    if (months < 0) {
      years--;
      months += 12;
    }

    if (years == 0 && months == 0) {
      return '1 aydan küçük';
    }
    if (years == 0) {
      return '$months aylık';
    }
    if (months == 0) {
      return '$years yaşında';
    }
    return '$years yaş $months aylık';
  }

  Future<void> _openEditScreen(BuildContext context, Pet pet) async {
    final updated = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => PetFormScreen(pet: pet)));

    if (updated == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil bilgileri güncellendi.')),
      );
    }
  }

  Future<void> _confirmAndDelete(BuildContext context, Pet pet) async {
    if (pet.id == null) return;

    final provider = context.read<PetProvider>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final colorScheme = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          title: Text('${pet.name} silinsin mi?'),
          content: const Text(
            'Bu profili sildiğinizde evcil hayvana ait tüm kilo geçmişi, günlük su/mama kayıtları ve bakım/aşı hatırlatıcıları da kalıcı olarak silinecektir.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Vazgeç'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: colorScheme.error,
                foregroundColor: colorScheme.onError,
              ),
              child: const Text('Sil'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    final success = await provider.deletePet(pet.id!);
    if (success) {
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(content: Text('${pet.name} profili silindi.')),
      );
    } else {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            provider.errorMessage ?? 'Silme işlemi başarısız oldu.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PetProvider>();
    final petIndex = provider.pets.indexWhere((p) => p.id == petId);

    // Silme işlemi tamamlanıp ekran kapanırken güvenli boş görünüm döndür
    if (petIndex == -1) {
      return const Scaffold();
    }

    final pet = provider.pets[petIndex];
    final isSelected = provider.selectedPet?.id == pet.id;
    final latestWeight = provider.getLatestWeightFor(pet.id);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(pet.name),
        actions: [
          IconButton(
            tooltip: 'Profili Düzenle',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _openEditScreen(context, pet),
          ),
          IconButton(
            tooltip: 'Profili Sil',
            icon: Icon(Icons.delete_outline, color: colorScheme.error),
            onPressed: () => _confirmAndDelete(context, pet),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Üst Profil Başlık Kartı
          Card(
            elevation: 0,
            color: colorScheme.surfaceContainerLow,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
              child: Column(
                children: [
                  PetAvatar(
                    photoPath: pet.photoPath,
                    species: pet.species,
                    radius: 54,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    pet.name,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${_speciesLabel(pet.species)} • ${pet.breed}',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (isSelected)
                    Chip(
                      avatar: Icon(
                        Icons.check_circle,
                        size: 18,
                        color: colorScheme.onSecondaryContainer,
                      ),
                      label: const Text('Aktif Evcil Hayvan'),
                      backgroundColor: colorScheme.secondaryContainer,
                    )
                  else
                    OutlinedButton.icon(
                      onPressed: () {
                        provider.selectPet(pet);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('${pet.name} aktif hayvan seçildi.'),
                          ),
                        );
                      },
                      icon: const Icon(Icons.pets, size: 18),
                      label: const Text('Aktif Hayvan Olarak Seç'),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Kimlik ve Sağlık Özeti
          Text(
            'Genel Bilgiler',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            elevation: 0,
            color: colorScheme.surfaceContainerLow,
            child: Column(
              children: [
                _InfoTile(
                  icon: Icons.category_outlined,
                  label: 'Tür ve Cins',
                  value: '${_speciesLabel(pet.species)} (${pet.breed})',
                ),
                const Divider(height: 1, indent: 56),
                _InfoTile(
                  icon: Icons.cake_outlined,
                  label: 'Doğum Tarihi',
                  value: _formatDate(pet.birthDate),
                ),
                const Divider(height: 1, indent: 56),
                _InfoTile(
                  icon: Icons.hourglass_bottom_outlined,
                  label: 'Yaş',
                  value: _calculateAge(pet.birthDate),
                ),
                const Divider(height: 1, indent: 56),
                _InfoTile(
                  icon: Icons.monitor_weight_outlined,
                  label: 'Güncel Kilo',
                  value:
                      latestWeight != null
                          ? '${latestWeight.toStringAsFixed(1)} kg'
                          : 'Kayıt yok',
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Günlük Beslenme Hedefleri
          Text(
            'Günlük Hedefler',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _TargetCard(
                  icon: Icons.water_drop_outlined,
                  label: 'Su Hedefi',
                  value: '${pet.targetWaterMl} ml',
                  containerColor: colorScheme.primaryContainer,
                  contentColor: colorScheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _TargetCard(
                  icon: Icons.restaurant_outlined,
                  label: 'Mama Hedefi',
                  value: '${pet.targetFoodGr} gr',
                  containerColor: colorScheme.tertiaryContainer,
                  contentColor: colorScheme.onTertiaryContainer,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ListTile(
      leading: Icon(icon, color: colorScheme.primary),
      title: Text(
        label,
        style: theme.textTheme.bodySmall?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
      ),
      subtitle: Text(
        value,
        style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
      ),
    );
  }
}

class _TargetCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color containerColor;
  final Color contentColor;

  const _TargetCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.containerColor,
    required this.contentColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      color: containerColor,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: contentColor),
            const SizedBox(height: 12),
            Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(color: contentColor),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: contentColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
