import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/pet.dart';
import '../../providers/pet_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/pet_avatar.dart';
import 'pet_detail_screen.dart';
import 'pet_form_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<PetProvider>();
      if (provider.pets.isEmpty && !provider.isLoading) {
        provider.loadPets();
      }
    });
  }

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

  Future<void> _openAddPetScreen(BuildContext context) async {
    final created = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const PetFormScreen()));

    if (created == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Yeni evcil hayvan eklendi.')),
      );
    }
  }

  void _openDetailScreen(BuildContext context, Pet pet) {
    if (pet.id == null) return;
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => PetDetailScreen(petId: pet.id!)));
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PetProvider>();
    final pets = provider.pets;
    final selectedPetId = provider.selectedPet?.id;

    return Scaffold(
      appBar: AppBar(title: const Text('Evcil Hayvanlarım')),
      body: _buildBody(context, provider, pets, selectedPetId),
      floatingActionButton:
          pets.isEmpty
              ? null
              : FloatingActionButton.extended(
                onPressed: () => _openAddPetScreen(context),
                icon: const Icon(Icons.add),
                label: const Text('Yeni Ekle'),
              ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    PetProvider provider,
    List<Pet> pets,
    int? selectedPetId,
  ) {
    if (provider.isLoading && pets.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (pets.isEmpty) {
      return EmptyState(
        icon: Icons.pets,
        title: 'Henüz Evcil Hayvan Eklenmedi',
        subtitle:
            'Dostunun günlük mama, su ve aşı takibine başlamak için ilk profilini oluştur.',
        actionLabel: 'Evcil Hayvan Ekle',
        onAction: () => _openAddPetScreen(context),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
      itemCount: pets.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final pet = pets[index];
        final isSelected = pet.id == selectedPetId;
        final latestWeight = provider.getLatestWeightFor(pet.id);

        return _PetCard(
          pet: pet,
          speciesLabel: _speciesLabel(pet.species),
          latestWeight: latestWeight,
          isSelected: isSelected,
          onTap: () => _openDetailScreen(context, pet),
          onSelectActive: () {
            provider.selectPet(pet);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('${pet.name} aktif hayvan seçildi.')),
            );
          },
        );
      },
    );
  }
}

class _PetCard extends StatelessWidget {
  final Pet pet;
  final String speciesLabel;
  final double? latestWeight;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onSelectActive;

  const _PetCard({
    required this.pet,
    required this.speciesLabel,
    required this.latestWeight,
    required this.isSelected,
    required this.onTap,
    required this.onSelectActive,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      elevation: 0,
      color:
          isSelected
              ? colorScheme.secondaryContainer
              : colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side:
            isSelected
                ? BorderSide(color: colorScheme.primary, width: 1.5)
                : BorderSide.none,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              PetAvatar(
                photoPath: pet.photoPath,
                species: pet.species,
                radius: 28,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            pet.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (isSelected) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: colorScheme.primary,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'Aktif',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colorScheme.onPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$speciesLabel • ${pet.breed}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      latestWeight != null
                          ? '${latestWeight!.toStringAsFixed(1)} kg  •  Su: ${pet.targetWaterMl} ml  •  Mama: ${pet.targetFoodGr} gr'
                          : 'Su: ${pet.targetWaterMl} ml  •  Mama: ${pet.targetFoodGr} gr',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (!isSelected)
                IconButton(
                  tooltip: 'Aktif Hayvan Seç',
                  icon: const Icon(Icons.radio_button_unchecked),
                  onPressed: onSelectActive,
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Icon(Icons.check_circle, color: colorScheme.primary),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
