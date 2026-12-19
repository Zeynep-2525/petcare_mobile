import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../database/care_dao.dart';
import '../models/care_event.dart';
import '../models/pet.dart';
import '../services/notification_service.dart';

class CareProvider extends ChangeNotifier {
  static const String _templateAsset = 'assets/data/vaccines_template.json';

  // Otomatik aşı takviminde etkinliklerin varsayılan saati
  static const int _defaultEventHour = 10;

  final CareDao _careDao;

  CareProvider({CareDao? careDao}) : _careDao = careDao ?? CareDao();

  int? _activePetId;
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = _dateOnly(DateTime.now());

  List<CareEvent> _events = [];
  List<CareEvent> _upcomingEvents = [];
  List<CareEvent> _completedEvents = [];
  String? _historyType;

  bool _isLoading = false;
  String? _errorMessage;

  // ---------------------------------------------------------------------------
  // Getter'lar
  // ---------------------------------------------------------------------------

  int? get activePetId => _activePetId;
  DateTime get focusedDay => _focusedDay;
  DateTime get selectedDay => _selectedDay;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Aktif hayvanın tüm etkinlikleri.
  List<CareEvent> get events => List.unmodifiable(_events);

  /// Seçili güne ait etkinlikler.
  List<CareEvent> get selectedDayEvents =>
      List.unmodifiable(eventsForDay(_selectedDay));

  /// Ana ekrandaki yaklaşan bakımlar.
  List<CareEvent> get upcomingEvents => List.unmodifiable(_upcomingEvents);

  /// Geçmiş ekranındaki tamamlanan etkinlikler.
  List<CareEvent> get completedEvents => List.unmodifiable(_completedEvents);

  /// Geçmiş ekranındaki kategori filtresi.
  String? get historyType => _historyType;

  /// Verilen günün etkinliklerini getirir.
  List<CareEvent> eventsForDay(DateTime day) {
    return _events.where((e) => _isSameDay(e.scheduledAt, day)).toList();
  }

  // ---------------------------------------------------------------------------
  // Yükleme ve seçim
  // ---------------------------------------------------------------------------

  Future<void> setActivePet(int? petId) async {
    _activePetId = petId;
    await refresh();
  }

  Future<void> refresh() async {
    final petId = _activePetId;

    if (petId == null) {
      _events = [];
      _upcomingEvents = [];
      _completedEvents = [];
      notifyListeners();
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _events = await _careDao.getEventsByPet(petId);
      _upcomingEvents = await _careDao.getUpcomingEvents(
        petId: petId,
        limit: 3,
      );
      _completedEvents = await _careDao.getCompletedEvents(
        petId: petId,
        type: _historyType,
      );
    } catch (e) {
      debugPrint('CareProvider.refresh hatası: $e');
      _errorMessage = 'Bakım kayıtları yüklenemedi.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void selectDay(DateTime selected, DateTime focused) {
    _selectedDay = _dateOnly(selected);
    _focusedDay = focused;
    notifyListeners();
  }

  void changeFocusedDay(DateTime focused) {
    _focusedDay = focused;
  }

  Future<void> setHistoryType(String? type) async {
    _historyType = type;
    await refresh();
  }

  // ---------------------------------------------------------------------------
  // Etkinlik işlemleri
  // ---------------------------------------------------------------------------

  Future<CareEvent?> addEvent(CareEvent event, {bool notify = true}) async {
    try {
      var saved = await _careDao.insertEvent(event);

      if (notify && saved.scheduledAt.isAfter(DateTime.now())) {
        saved = await _scheduleNotification(saved);
      }

      await refresh();
      return saved;
    } catch (e) {
      debugPrint('CareProvider.addEvent hatası: $e');
      _errorMessage = 'Etkinlik kaydedilemedi.';
      notifyListeners();
      return null;
    }
  }

  Future<bool> updateEvent(CareEvent event, {bool notify = true}) async {
    try {
      final old = _events.where((e) => e.id == event.id);
      if (old.isNotEmpty) {
        await _cancelNotification(old.first);
      }

      var updated = _withNotificationId(event, null);
      await _careDao.updateEvent(updated);

      if (notify && updated.scheduledAt.isAfter(DateTime.now())) {
        updated = await _scheduleNotification(updated);
      }

      await refresh();
      return true;
    } catch (e) {
      debugPrint('CareProvider.updateEvent hatası: $e');
      _errorMessage = 'Etkinlik güncellenemedi.';
      notifyListeners();
      return false;
    }
  }

  Future<void> markAsCompleted(CareEvent event) async {
    final id = event.id;
    if (id == null) return;

    try {
      await _cancelNotification(event);
      await _careDao.markAsCompleted(id);
      await refresh();
    } catch (e) {
      debugPrint('CareProvider.markAsCompleted hatası: $e');
      _errorMessage = 'Etkinlik işaretlenemedi.';
      notifyListeners();
    }
  }

  Future<void> deleteEvent(CareEvent event) async {
    final id = event.id;
    if (id == null) return;

    try {
      await _cancelNotification(event);
      await _careDao.deleteEvent(id);
      await refresh();
    } catch (e) {
      debugPrint('CareProvider.deleteEvent hatası: $e');
      _errorMessage = 'Etkinlik silinemedi.';
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------------------
  // Otomatik aşı takvimi
  // ---------------------------------------------------------------------------

  Future<int> generateVaccineSchedule(Pet pet) async {
    final petId = pet.id;
    if (petId == null) return 0;

    try {
      final raw = await rootBundle.loadString(_templateAsset);
      final decoded = jsonDecode(raw) as Map<String, dynamic>;

      final templates = (decoded[pet.species] as List<dynamic>?) ?? [];
      if (templates.isEmpty) return 0;

      final existing = await _careDao.getEventsByPet(petId);
      final existingKeys = existing
          .map((e) => _eventKey(e.type, e.title, e.scheduledAt))
          .toSet();

      final newEvents = <CareEvent>[];

      for (final item in templates) {
        final map = item as Map<String, dynamic>;
        final offsetDays = map['offset_days'] as int;

        final scheduledAt = DateTime(
          pet.birthDate.year,
          pet.birthDate.month,
          pet.birthDate.day + offsetDays,
          _defaultEventHour,
        );

        final type = map['type'] as String;
        final title = map['title'] as String;

        if (existingKeys.contains(_eventKey(type, title, scheduledAt))) {
          continue;
        }

        newEvents.add(
          CareEvent(
            petId: petId,
            type: type,
            title: title,
            notes: map['notes'] as String?,
            scheduledAt: scheduledAt,
          ),
        );
      }

      if (newEvents.isEmpty) return 0;

      final saved = await _careDao.insertEvents(newEvents);

      final now = DateTime.now();
      for (final event in saved) {
        if (event.scheduledAt.isAfter(now)) {
          await _scheduleNotification(event);
        }
      }

      await refresh();
      return saved.length;
    } catch (e) {
      debugPrint('CareProvider.generateVaccineSchedule hatası: $e');
      _errorMessage = 'Aşı takvimi oluşturulamadı.';
      notifyListeners();
      return 0;
    }
  }

  // ---------------------------------------------------------------------------
  // Bildirim bağlantıları
  // ---------------------------------------------------------------------------

  /// Etkinlik için gerçek yerel bildirim kurar.
  Future<CareEvent> _scheduleNotification(CareEvent event) async {
    final id = event.id;
    if (id == null) return event;

    final scheduled =
        await NotificationService.instance.scheduleNotification(event);

    final notificationId = scheduled ? id : null;

    await _careDao.updateNotificationId(id, notificationId);

    return _withNotificationId(event, notificationId);
  }

  /// Etkinliğe bağlı bekleyen bildirimi iptal eder.
  Future<void> _cancelNotification(CareEvent event) async {
    final notificationId = event.notificationId;
    if (notificationId == null) return;

    await NotificationService.instance.cancelNotification(notificationId);
  }

  // ---------------------------------------------------------------------------
  // Yardımcılar
  // ---------------------------------------------------------------------------

  CareEvent _withNotificationId(CareEvent e, int? notificationId) {
    return CareEvent(
      id: e.id,
      petId: e.petId,
      type: e.type,
      title: e.title,
      notes: e.notes,
      scheduledAt: e.scheduledAt,
      isCompleted: e.isCompleted,
      notificationId: notificationId,
    );
  }

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _eventKey(String type, String title, DateTime date) =>
      '$type|$title|${date.year}-${date.month}-${date.day}';
}
