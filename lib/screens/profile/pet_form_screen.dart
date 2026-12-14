import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../models/pet.dart';
import '../../providers/pet_provider.dart';
import '../../services/image_service.dart';
import '../../widgets/pet_avatar.dart';

class PetFormScreen extends StatefulWidget {
  /// Null ise yeni hayvan ekleme, dolu ise mevcut hayvanı düzenleme modunda açılır.
  final Pet? pet;

  const PetFormScreen({super.key, this.pet});

  @override
  State<PetFormScreen> createState() => _PetFormScreenState();
}

class _PetFormScreenState extends State<PetFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _imageService = ImageService();

  late final TextEditingController _nameController;
  late final TextEditingController _breedController;
  late final TextEditingController _weightController;
  late final TextEditingController _waterController;
  late final TextEditingController _foodController;

  late String _selectedSpecies;
  late DateTime _selectedBirthDate;
  String? _photoPath;
  bool _isSaving = false;

  bool get _isEditing => widget.pet != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.pet;

    _nameController = TextEditingController(text: existing?.name ?? '');
    _breedController = TextEditingController(text: existing?.breed ?? '');
    _weightController = TextEditingController();
    _waterController = TextEditingController(
      text: (existing?.targetWaterMl ?? 250).toString(),
    );
    _foodController = TextEditingController(
      text: (existing?.targetFoodGr ?? 100).toString(),
    );

    _selectedSpecies = existing?.species ?? Pet.speciesCat;
    _selectedBirthDate =
        existing?.birthDate ??
        DateTime.now().subtract(const Duration(days: 365));
    _photoPath = existing?.photoPath;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _breedController.dispose();
    _weightController.dispose();
    _waterController.dispose();
    _foodController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final savedPath = await _imageService.pickAndSaveImage(source);
      if (savedPath == null || !mounted) return;

      // Kullanıcı form içinde üst üste fotoğraf değiştirirse önceki kaydedilmemiş kopyayı sil
      if (_photoPath != null && _photoPath != widget.pet?.photoPath) {
        await _imageService.deleteImage(_photoPath);
      }

      setState(() {
        _photoPath = savedPath;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Fotoğraf seçilemedi: $e')));
    }
  }

  void _showPhotoSourceSheet() {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Galeriden Seç'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _pickPhoto(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined),
                title: const Text('Kamera ile Çek'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _pickPhoto(ImageSource.camera);
                },
              ),
              if (_photoPath != null)
                ListTile(
                  leading: Icon(
                    Icons.delete_outline,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  title: Text(
                    'Fotoğrafı Kaldır',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    if (_photoPath != widget.pet?.photoPath) {
                      await _imageService.deleteImage(_photoPath);
                    }
                    if (!mounted) return;
                    setState(() {
                      _photoPath = null;
                    });
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _selectBirthDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedBirthDate.isAfter(now) ? now : _selectedBirthDate,
      firstDate: DateTime(2000),
      lastDate: now,
    );

    if (picked != null) {
      setState(() {
        _selectedBirthDate = picked;
      });
    }
  }

  String _formatDisplayDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day.$month.${date.year}';
  }

  Future<void> _saveForm() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;

    setState(() => _isSaving = true);

    final provider = context.read<PetProvider>();
    final name = _nameController.text.trim();
    final breed = _breedController.text.trim();
    final targetWater = int.parse(_waterController.text.trim());
    final targetFood = int.parse(_foodController.text.trim());

    bool success;
    if (_isEditing) {
      final updatedPet = widget.pet!.copyWith(
        name: name,
        species: _selectedSpecies,
        breed: breed,
        birthDate: _selectedBirthDate,
        targetWaterMl: targetWater,
        targetFoodGr: targetFood,
        photoPath: _photoPath,
        clearPhoto: _photoPath == null,
      );
      success = await provider.updatePet(
        updatedPet,
        previousPhotoPath: widget.pet!.photoPath,
      );
    } else {
      final initialWeight = double.parse(
        _weightController.text.trim().replaceAll(',', '.'),
      );
      final newPet = Pet(
        name: name,
        species: _selectedSpecies,
        breed: breed,
        birthDate: _selectedBirthDate,
        targetWaterMl: targetWater,
        targetFoodGr: targetFood,
        photoPath: _photoPath,
      );
      success = await provider.addPet(newPet, initialWeight);
    }

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      Navigator.of(context).pop(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            provider.errorMessage ?? 'Kayıt sırasında hata oluştu.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Profili Düzenle' : 'Evcil Hayvan Ekle'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Fotoğraf Seçim Alanı
            Center(
              child: GestureDetector(
                onTap: _showPhotoSourceSheet,
                child: Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    PetAvatar(
                      photoPath: _photoPath,
                      species: _selectedSpecies,
                      radius: 52,
                    ),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: colorScheme.primary,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.camera_alt,
                        size: 18,
                        color: colorScheme.onPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: TextButton(
                onPressed: _showPhotoSourceSheet,
                child: Text(
                  _photoPath == null ? 'Fotoğraf Ekle' : 'Fotoğrafı Değiştir',
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Tür Seçimi
            Text('Tür', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(
                  value: Pet.speciesCat,
                  label: Text('Kedi'),
                  icon: Icon(Icons.pets),
                ),
                ButtonSegment(
                  value: Pet.speciesDog,
                  label: Text('Köpek'),
                  icon: Icon(Icons.pets),
                ),
                ButtonSegment(
                  value: Pet.speciesOther,
                  label: Text('Diğer'),
                  icon: Icon(Icons.cruelty_free),
                ),
              ],
              selected: {_selectedSpecies},
              onSelectionChanged: (selection) {
                setState(() {
                  _selectedSpecies = selection.first;
                });
              },
            ),
            const SizedBox(height: 20),

            // İsim
            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'İsim',
                hintText: 'Örn. Pamuk',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.badge_outlined),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Lütfen evcil hayvanın adını girin.';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Cins / Irk
            TextFormField(
              controller: _breedController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Cins / Irk',
                hintText: 'Örn. Tekir, Golden Retriever',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.category_outlined),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Lütfen cins bilgisini girin.';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Doğum Tarihi Seçici
            InkWell(
              onTap: _selectBirthDate,
              borderRadius: BorderRadius.circular(4),
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Doğum Tarihi',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.cake_outlined),
                  suffixIcon: Icon(Icons.calendar_today_outlined),
                ),
                child: Text(_formatDisplayDate(_selectedBirthDate)),
              ),
            ),
            const SizedBox(height: 16),

            // Başlangıç Kilosu (Sadece yeni hayvan eklerken gösterilir)
            if (!_isEditing) ...[
              TextFormField(
                controller: _weightController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Mevcut Kilo (kg)',
                  hintText: 'Örn. 4.2',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.monitor_weight_outlined),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Lütfen başlangıç kilosunu girin.';
                  }
                  final parsed = double.tryParse(
                    value.trim().replaceAll(',', '.'),
                  );
                  if (parsed == null || parsed <= 0 || parsed > 200) {
                    return 'Geçerli bir kilo değeri girin (0 - 200 kg).';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
            ],

            // Günlük Su ve Mama Hedefleri (Yan Yana)
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _waterController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Günlük Su (ml)',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.water_drop_outlined),
                    ),
                    validator: (value) {
                      final parsed = int.tryParse(value?.trim() ?? '');
                      if (parsed == null || parsed <= 0) {
                        return 'Geçerli ml girin.';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _foodController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Günlük Mama (gr)',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.restaurant_outlined),
                    ),
                    validator: (value) {
                      final parsed = int.tryParse(value?.trim() ?? '');
                      if (parsed == null || parsed <= 0) {
                        return 'Geçerli gr girin.';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),

            // Kaydet Butonu
            FilledButton.icon(
              onPressed: _isSaving ? null : _saveForm,
              icon:
                  _isSaving
                      ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                      : const Icon(Icons.check),
              label: Text(_isEditing ? 'Değişiklikleri Kaydet' : 'Kaydet'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
