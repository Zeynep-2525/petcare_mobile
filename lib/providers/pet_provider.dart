import 'package:flutter/foundation.dart';

import '../database/pet_dao.dart';
import '../models/pet.dart';
import '../services/image_service.dart';

class PetProvider extends ChangeNotifier {
  final PetDao _petDao;
  final ImageService _imageService;

  PetProvider({PetDao? petDao, ImageService? imageService})
    : _petDao = petDao ?? PetDao(),
      _imageService = imageService ?? ImageService();

  List<Pet> _pets = [];
  Pet? _selectedPet;
  final Map<int, double> _latestWeights = {};
  bool _isLoading = false;
  String? _errorMessage;

  // Ekranların okuyacağı dışa açık getter'lar
  List<Pet> get pets => List.unmodifiable(_pets);
  Pet? get selectedPet => _selectedPet;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Belirli bir hayvanın önbellekteki en güncel kilosunu döndürür.
  double? getLatestWeightFor(int? petId) {
    if (petId == null) return null;
    return _latestWeights[petId];
  }

  /// Veritabanındaki tüm hayvanları ve en son kilo kayıtlarını yükler.
  Future<void> loadPets() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final loadedPets = await _petDao.getAllPets();
      _pets = loadedPets;

      _latestWeights.clear();
      for (final pet in _pets) {
        if (pet.id != null) {
          final latestLog = await _petDao.getLatestWeight(pet.id!);
          if (latestLog != null) {
            _latestWeights[pet.id!] = latestLog.weight;
          }
        }
      }

      // Seçili hayvanı koru veya listedeki ilk hayvanı varsayılan yap
      if (_pets.isEmpty) {
        _selectedPet = null;
      } else if (_selectedPet == null ||
          !_pets.any((p) => p.id == _selectedPet!.id)) {
        _selectedPet = _pets.first;
      } else {
        _selectedPet = _pets.firstWhere((p) => p.id == _selectedPet!.id);
      }
    } catch (e) {
      _errorMessage = 'Evcil hayvanlar yüklenirken hata oluştu: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Aktif evcil hayvanı değiştirir ve dinleyen ekranları günceller.
  void selectPet(Pet pet) {
    if (_selectedPet?.id == pet.id) return;
    _selectedPet = pet;
    notifyListeners();
  }

  /// Yeni evcil hayvanı başlangıç kilosuyla birlikte ekler ve aktif seçili yapar.
  Future<bool> addPet(Pet pet, double initialWeight) async {
    _errorMessage = null;

    try {
      final createdPet = await _petDao.insertPet(pet, initialWeight);
      _pets.add(createdPet);
      if (createdPet.id != null) {
        _latestWeights[createdPet.id!] = initialWeight;
      }
      _selectedPet = createdPet;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Evcil hayvan eklenemedi: $e';
      notifyListeners();
      return false;
    }
  }

  /// Mevcut hayvanın profil bilgilerini günceller; fotoğraf değiştiyse eskisini siler.
  Future<bool> updatePet(Pet updatedPet, {String? previousPhotoPath}) async {
    if (updatedPet.id == null) return false;
    _errorMessage = null;

    try {
      await _petDao.updatePet(updatedPet);

      final index = _pets.indexWhere((p) => p.id == updatedPet.id);
      if (index != -1) {
        _pets[index] = updatedPet;
      }
      if (_selectedPet?.id == updatedPet.id) {
        _selectedPet = updatedPet;
      }

      // Eski fotoğraf dosyası artık kullanılmıyorsa diskten temizle
      if (previousPhotoPath != null &&
          previousPhotoPath != updatedPet.photoPath) {
        await _imageService.deleteImage(previousPhotoPath);
      }

      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Profil güncellenemedi: $e';
      notifyListeners();
      return false;
    }
  }

  /// Hayvanı veritabanından ve fotoğrafını diskten siler.
  Future<bool> deletePet(int petId) async {
    _errorMessage = null;

    try {
      final targetIndex = _pets.indexWhere((p) => p.id == petId);
      final photoToDelete =
          targetIndex != -1 ? _pets[targetIndex].photoPath : null;

      await _petDao.deletePet(petId);
      await _imageService.deleteImage(photoToDelete);

      _pets.removeWhere((p) => p.id == petId);
      _latestWeights.remove(petId);

      if (_selectedPet?.id == petId) {
        _selectedPet = _pets.isNotEmpty ? _pets.first : null;
      }

      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Evcil hayvan silinemedi: $e';
      notifyListeners();
      return false;
    }
  }

  /// İstatistik ekranında yeni kilo eklendiğinde güncel kiloyu yeniler.
  Future<void> refreshLatestWeight(int petId) async {
    final latestLog = await _petDao.getLatestWeight(petId);
    if (latestLog != null) {
      _latestWeights[petId] = latestLog.weight;
      notifyListeners();
    }
  }
}
