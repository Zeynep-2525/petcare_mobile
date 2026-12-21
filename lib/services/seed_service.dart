import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../database/care_dao.dart';
import '../models/care_event.dart';
import '../models/daily_log.dart';
import '../models/pet.dart';
import '../models/weight_log.dart';
import 'database_helper.dart';
import 'image_service.dart';
import 'notification_service.dart';

/// Demo verisi yükleme işleminin sonucu.
enum SeedResult {
  /// Demo verileri veritabanına eklendi.
  loaded,

  /// Demo verileri zaten yüklüydü; tekrar eklenmedi.
  alreadyLoaded,
}

/// Sunum için örnek verileri yükler ve gerektiğinde tüm verileri sıfırlar.
class SeedService {
  final DatabaseHelper _dbHelper;
  final ImageService _imageService;

  SeedService({DatabaseHelper? dbHelper, ImageService? imageService})
    : _dbHelper = dbHelper ?? DatabaseHelper.instance,
      _imageService = imageService ?? ImageService();

  // ---------------------------------------------------------------------------
  // Demo verileri
  // ---------------------------------------------------------------------------

  /// İki örnek evcil hayvan profili.
  static final List<Pet> _demoPets = [
    Pet(
      name: 'Mia',
      species: Pet.speciesCat,
      breed: 'Tekir',
      birthDate: DateTime(2023, 3, 15),
      targetWaterMl: 250,
      targetFoodGr: 60,
    ),
    Pet(
      name: 'Karabaş',
      species: Pet.speciesDog,
      breed: 'Golden Retriever',
      birthDate: DateTime(2021, 6, 1),
      targetWaterMl: 1500,
      targetFoodGr: 350,
    ),
  ];

  /// Son 6 aya ait kilo değerleri (eskiden yeniye, ayda bir kayıt).
  static const List<List<double>> _demoWeights = [
    [3.6, 3.7, 3.9, 3.8, 4.0, 4.1, 4.2], // Mia
    [27.0, 27.4, 27.9, 28.3, 28.1, 28.6, 29.1], // Karabaş
  ];

  /// Son 7 güne ait (su ml, mama g) değerleri; ilk eleman bugündür.
  /// Bugünün değerleri, ana ekranda ilerlemenin görülebilmesi için yarımdır.
  static const List<List<(int, int)>> _demoDailyAmounts = [
    // Mia
    [(100, 25), (250, 60), (200, 55), (250, 60), (300, 65), (150, 50), (250, 60)],
    // Karabaş
    [
      (600, 150),
      (1500, 350),
      (1300, 325),
      (1550, 350),
      (1400, 300),
      (1500, 375),
      (1200, 350),
    ],
  ];

  /// Hayvan için örnek aşı, veteriner ve bakım etkinlikleri oluşturur.
  /// [daysFromToday] eksi ise geçmiş (tamamlanmış), artı ise gelecek etkinliktir.
  static List<CareEvent> _demoCareEvents(int petId, Pet pet, DateTime today) {
    DateTime dayAt(int daysFromToday, int hour) => DateTime(
      today.year,
      today.month,
      today.day + daysFromToday,
      hour,
    );

    final isCat = pet.species == Pet.speciesCat;

    return [
      CareEvent(
        petId: petId,
        type: CareEvent.typeVaccine,
        title: isCat ? 'Karma Aşı (FVRCP)' : 'Karma Aşı (DHPPi)',
        notes: 'Yıllık rapel dozu yapıldı.',
        scheduledAt: dayAt(-20, 11),
        isCompleted: true,
      ),
      CareEvent(
        petId: petId,
        type: CareEvent.typeBath,
        title: 'Banyo',
        scheduledAt: dayAt(1, 18),
      ),
      CareEvent(
        petId: petId,
        type: CareEvent.typeVet,
        title: 'Genel Veteriner Kontrolü',
        notes: 'Kilo ve diş kontrolü.',
        scheduledAt: dayAt(3, 14),
      ),
      CareEvent(
        petId: petId,
        type: CareEvent.typeMedicine,
        title: 'İç Parazit İlacı',
        scheduledAt: dayAt(7, 9),
      ),
      CareEvent(
        petId: petId,
        type: CareEvent.typeVaccine,
        title: 'Kuduz Aşısı',
        scheduledAt: dayAt(12, 11),
      ),
    ];
  }

  /// Tüm demo verilerini tek bir transaction içinde veritabanına aktarır.
  /// Demo hayvanlar zaten kayıtlıysa hiçbir şey eklemez (mükerrer kayıt önlenir).
  /// Bir adım bile başarısız olursa transaction tüm eklemeleri geri alır.
  /// Kayıtlar eklendikten sonra gelecekteki etkinliklere hatırlatma kurulur.
  Future<SeedResult> loadDemoData() async {
    final db = await _dbHelper.database;
    final now = DateTime.now();
    final savedEvents = <CareEvent>[];

    final result = await db.transaction((txn) async {
      // 1. Mükerrer kontrolü: demo hayvanlardan biri zaten varsa çık
      if (await _demoDataExists(txn)) {
        return SeedResult.alreadyLoaded;
      }

      for (var i = 0; i < _demoPets.length; i++) {
        final pet = _demoPets[i];

        // 2. Hayvan profilini ekle ve üretilen id'yi al
        final petId = await txn.insert('pets', pet.toMap());

        // 3. Son 6 ayın kilo kayıtları (her kayıt arasında ~30 gün)
        final weights = _demoWeights[i];
        for (var w = 0; w < weights.length; w++) {
          final monthsAgo = weights.length - 1 - w;
          final weightLog = WeightLog(
            petId: petId,
            weight: weights[w],
            recordedAt: now.subtract(Duration(days: 30 * monthsAgo)),
          );
          await txn.insert('weight_logs', weightLog.toMap());
        }

        // 4. Son 7 günün mama ve su tüketimleri
        final dailyAmounts = _demoDailyAmounts[i];
        for (var day = 0; day < dailyAmounts.length; day++) {
          final (water, food) = dailyAmounts[day];
          final dailyLog = DailyLog(
            petId: petId,
            date: DailyLog.formatDate(now.subtract(Duration(days: day))),
            waterAmount: water,
            foodAmount: food,
          );
          await txn.insert(
            'daily_logs',
            dailyLog.toMap(),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }

        // 5. Örnek aşı, veteriner ve bakım etkinlikleri
        for (final event in _demoCareEvents(petId, pet, now)) {
          final eventId = await txn.insert('care_events', event.toMap());
          savedEvents.add(event.copyWith(id: eventId));
        }
      }

      return SeedResult.loaded;
    });

    await _scheduleReminders(savedEvents);
    return result;
  }

  /// Tamamlanmamış etkinlikler için bildirim kurar ve numarasını kaydeder.
  /// İzin verilmezse veya hata olursa demo verileri yine de yüklü kalır.
  Future<void> _scheduleReminders(List<CareEvent> events) async {
    if (events.isEmpty) return;

    try {
      final notifications = NotificationService.instance;
      // İzin bir kez istenir; reddedilirse her etkinlikte tekrar sorulmaz
      if (!await notifications.requestPermission()) return;

      final careDao = CareDao(dbHelper: _dbHelper);
      for (final event in events.where((e) => !e.isCompleted)) {
        if (await notifications.scheduleNotification(event)) {
          await careDao.updateNotificationId(event.id!, event.id);
        }
      }
    } catch (e) {
      debugPrint('Demo hatırlatmaları kurulamadı: $e');
    }
  }

  /// Demo hayvanlardan herhangi biri (aynı ad, tür ve ırk) kayıtlı mı?
  Future<bool> _demoDataExists(DatabaseExecutor db) async {
    for (final pet in _demoPets) {
      final maps = await db.query(
        'pets',
        columns: ['id'],
        where: 'name = ? AND species = ? AND breed = ?',
        whereArgs: [pet.name, pet.species, pet.breed],
        limit: 1,
      );
      if (maps.isNotEmpty) return true;
    }
    return false;
  }

  // ---------------------------------------------------------------------------
  // Sıfırlama
  // ---------------------------------------------------------------------------

  /// Tüm tablolardaki verileri tek transaction içinde siler, hayvan
  /// fotoğraflarını diskten temizler ve bekleyen hatırlatmaları iptal eder.
  Future<void> clearAllData() async {
    final db = await _dbHelper.database;

    // Silmeden önce fotoğraf yollarını al (kayıtlar silinince kaybolur)
    final photoRows = await db.query(
      'pets',
      columns: ['photo_path'],
      where: 'photo_path IS NOT NULL',
    );

    // Bildirim numaraları da kayıtlarla birlikte silineceği için önce alınır
    final notificationRows = await db.query(
      'care_events',
      columns: ['notification_id'],
      where: 'notification_id IS NOT NULL',
    );

    await db.transaction((txn) async {
      // Önce bağlı tablolar, en son pets tablosu silinir
      await txn.delete('daily_logs');
      await txn.delete('weight_logs');
      await txn.delete('care_events');
      await txn.delete('pets');
    });

    for (final row in photoRows) {
      await _imageService.deleteImage(row['photo_path'] as String?);
    }

    try {
      for (final row in notificationRows) {
        await NotificationService.instance.cancelNotification(
          row['notification_id'] as int,
        );
      }
    } catch (e) {
      debugPrint('Hatırlatmalar iptal edilemedi: $e');
    }
  }
}
