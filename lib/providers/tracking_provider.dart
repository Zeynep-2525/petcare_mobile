import 'package:flutter/foundation.dart';

import '../database/tracking_dao.dart';
import '../models/daily_log.dart';
import '../models/pet.dart';
import '../models/weight_log.dart';

/// Aktif evcil hayvanın günlük mama/su tüketimini ve kilo geçmişini yönetir.
/// Aktif hayvan PetProvider'dan gelir (main.dart'taki ProxyProvider ile).
class TrackingProvider extends ChangeNotifier {
  final TrackingDao _trackingDao;

  TrackingProvider({TrackingDao? trackingDao})
    : _trackingDao = trackingDao ?? TrackingDao();

  /// Ana ekrandaki hızlı ekleme butonlarının miktarları.
  static const int waterStep = 50; // ml
  static const int foodStep = 25; // g

  Pet? _pet;
  DailyLog? _todayLog;
  List<WeightLog> _weightLogs = [];
  bool _isLoading = false;
  String? _errorMessage;

  /// Bugün yapılan hızlı eklemelerin listesi; "geri al" en sondakini iptal eder.
  final List<({int water, int food})> _undoStack = [];

  // --- Ekranların okuyacağı dışa açık getter'lar ---

  Pet? get pet => _pet;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get canUndo => _undoStack.isNotEmpty;

  // Günlük tüketim ve hedefler
  int get todayWater => _todayLog?.waterAmount ?? 0;
  int get todayFood => _todayLog?.foodAmount ?? 0;
  int get waterTarget => _pet?.targetWaterMl ?? 0;
  int get foodTarget => _pet?.targetFoodGr ?? 0;

  /// Su hedefinin tamamlanma oranı (0.0 – 1.0), dairesel gösterge için.
  double get waterProgress => _progress(todayWater, waterTarget);

  /// Mama hedefinin tamamlanma oranı (0.0 – 1.0), dairesel gösterge için.
  double get foodProgress => _progress(todayFood, foodTarget);

  // Kilo geçmişi (eskiden yeniye sıralı)
  List<WeightLog> get weightLogs => List.unmodifiable(_weightLogs);

  /// İlk kaydedilen kilo (başlangıç kilosu).
  double? get startWeight =>
      _weightLogs.isEmpty ? null : _weightLogs.first.weight;

  /// En son kaydedilen kilo (güncel kilo).
  double? get currentWeight =>
      _weightLogs.isEmpty ? null : _weightLogs.last.weight;

  /// Başlangıçtan bugüne toplam kilo değişimi (artı: aldı, eksi: verdi).
  double? get totalWeightChange {
    if (startWeight == null || currentWeight == null) return null;
    return currentWeight! - startWeight!;
  }

  /// Tüketim miktarının hedefe oranını 0 ile 1 arasında hesaplar.
  double _progress(int amount, int target) {
    if (target <= 0) return 0;
    return (amount / target).clamp(0.0, 1.0);
  }

  // --- Aktif hayvan ---

  /// PetProvider'daki aktif hayvan değişince main.dart'tan çağrılır.
  /// Not: Bu metot widget ağacı oluşturulurken çağrıldığı için burada
  /// doğrudan notifyListeners() çağrılmaz; veriler arka planda yüklenir.
  void setPet(Pet? pet) {
    final isSamePet = pet?.id == _pet?.id;
    _pet = pet; // Hedefler düzenlenmiş olabilir, her durumda güncel tut
    if (isSamePet) return;

    _todayLog = null;
    _weightLogs = [];
    _undoStack.clear();
    _errorMessage = null;

    if (pet?.id != null) {
      _isLoading = true;
      loadData();
    } else {
      // Hayvan kalmadı (ör. tüm veriler silindi): ekranlar boş duruma
      // geçsin diye, widget ağacı oluşturulduktan hemen sonra haber verilir.
      _isLoading = false;
      Future.microtask(notifyListeners);
    }
  }

  /// Aktif hayvanın bugünkü kaydını ve kilo geçmişini veritabanından yükler.
  Future<void> loadData() async {
    final petId = _pet?.id;
    if (petId == null) return;

    try {
      final todayLog = await _trackingDao.getTodayLog(petId, DateTime.now());
      final weightLogs = await _trackingDao.getWeightLogsByPet(petId);

      // Yükleme sürerken başka bir hayvan seçildiyse eski sonucu kullanma
      if (_pet?.id != petId) return;

      _todayLog = todayLog;
      _weightLogs = weightLogs;
      _errorMessage = null;
    } catch (e) {
      _errorMessage = 'Takip verileri yüklenirken hata oluştu: $e';
    } finally {
      if (_pet?.id == petId) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  // --- Günlük mama ve su ---

  /// Bugünkü su miktarına ekleme yapar (varsayılan +50 ml).
  Future<bool> addWater([int amount = waterStep]) {
    return _changeConsumption(water: amount, food: 0, saveForUndo: true);
  }

  /// Bugünkü mama miktarına ekleme yapar (varsayılan +25 g).
  Future<bool> addFood([int amount = foodStep]) {
    return _changeConsumption(water: 0, food: amount, saveForUndo: true);
  }

  /// Son hızlı eklemeyi geri alır (örneğin yanlışlıkla basılan +50 ml).
  Future<bool> undoLastChange() async {
    if (_undoStack.isEmpty) return false;
    final last = _undoStack.removeLast();
    return _changeConsumption(
      water: -last.water,
      food: -last.food,
      saveForUndo: false,
    );
  }

  /// Bugünkü su ve mama miktarlarını elle girilen değerlerle değiştirir.
  Future<bool> setTodayConsumption({
    required int water,
    required int food,
  }) async {
    final petId = _pet?.id;
    if (petId == null) return false;
    _errorMessage = null;

    try {
      _todayLog = await _trackingDao.setConsumption(
        petId,
        DateTime.now(),
        waterAmount: water,
        foodAmount: food,
      );
      // Elle düzenlemeden sonra eski hızlı eklemeler geri alınamaz
      _undoStack.clear();
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Tüketim güncellenemedi: $e';
      notifyListeners();
      return false;
    }
  }

  /// Su/mama miktarını veritabanında değiştirir ve ekranları günceller.
  Future<bool> _changeConsumption({
    required int water,
    required int food,
    required bool saveForUndo,
  }) async {
    final petId = _pet?.id;
    if (petId == null) return false;
    _errorMessage = null;

    try {
      _todayLog = await _trackingDao.incrementConsumption(
        petId,
        DateTime.now(),
        water,
        food,
      );
      if (saveForUndo) {
        _undoStack.add((water: water, food: food));
      }
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Tüketim kaydedilemedi: $e';
      notifyListeners();
      return false;
    }
  }

  // --- Kilo geçmişi ---

  /// Yeni kilo kaydı ekler ve listeyi tarihe göre sıralı tutar.
  Future<bool> addWeight(double weight, DateTime recordedAt) async {
    final petId = _pet?.id;
    if (petId == null) return false;
    _errorMessage = null;

    try {
      final created = await _trackingDao.insertWeightLog(
        WeightLog(petId: petId, weight: weight, recordedAt: recordedAt),
      );
      _weightLogs.add(created);
      _weightLogs.sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Kilo kaydı eklenemedi: $e';
      notifyListeners();
      return false;
    }
  }

  /// Kilo kaydını siler.
  Future<bool> deleteWeight(int weightLogId) async {
    _errorMessage = null;

    try {
      await _trackingDao.deleteWeightLog(weightLogId);
      _weightLogs.removeWhere((log) => log.id == weightLogId);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Kilo kaydı silinemedi: $e';
      notifyListeners();
      return false;
    }
  }
}
