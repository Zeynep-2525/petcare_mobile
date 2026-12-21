import 'package:sqflite/sqflite.dart';

import '../models/daily_log.dart';
import '../models/weight_log.dart';
import '../services/database_helper.dart';

/// Günlük mama/su tüketimi (daily_logs) ve kilo geçmişi (weight_logs)
/// tablolarındaki veritabanı işlemlerini yönetir.
class TrackingDao {
  final DatabaseHelper _dbHelper;

  TrackingDao({DatabaseHelper? dbHelper})
    : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  // ---------------------------------------------------------------------------
  // Günlük kayıtlar (daily_logs)
  // ---------------------------------------------------------------------------

  /// Hayvanın verilen güne ait kaydını getirir.
  /// O gün için kayıt yoksa önce sıfır değerleriyle oluşturur.
  Future<DailyLog> getTodayLog(int petId, DateTime date) async {
    final db = await _dbHelper.database;
    final dateKey = DailyLog.formatDate(date);

    await _ensureDailyLogExists(db, petId, dateKey);
    return await _getDailyLog(db, petId, dateKey);
  }

  /// Günün su ve mama miktarını verilen değerler kadar artırır.
  /// Negatif değer verilirse azaltır (geri alma); miktar 0'ın altına düşmez.
  /// Güncellenmiş günlük kaydı döndürür.
  Future<DailyLog> incrementConsumption(
    int petId,
    DateTime date,
    int waterDelta,
    int foodDelta,
  ) async {
    final db = await _dbHelper.database;
    final dateKey = DailyLog.formatDate(date);

    return await db.transaction((txn) async {
      // 1. O gün için kayıt yoksa sıfır değerleriyle oluştur
      await _ensureDailyLogExists(txn, petId, dateKey);

      // 2. Mevcut değerin üzerine ekle; MAX(0, ...) eksi değeri engeller
      await txn.rawUpdate(
        '''
        UPDATE daily_logs
        SET water_amount = MAX(0, water_amount + ?),
            food_amount = MAX(0, food_amount + ?)
        WHERE pet_id = ? AND date = ?
        ''',
        [waterDelta, foodDelta, petId, dateKey],
      );

      return await _getDailyLog(txn, petId, dateKey);
    });
  }

  /// Günün su ve mama miktarını elle girilen değerlerle değiştirir.
  /// Güncellenmiş günlük kaydı döndürür.
  Future<DailyLog> setConsumption(
    int petId,
    DateTime date, {
    required int waterAmount,
    required int foodAmount,
  }) async {
    final db = await _dbHelper.database;
    final dateKey = DailyLog.formatDate(date);

    return await db.transaction((txn) async {
      await _ensureDailyLogExists(txn, petId, dateKey);

      await txn.update(
        'daily_logs',
        {
          'water_amount': waterAmount < 0 ? 0 : waterAmount,
          'food_amount': foodAmount < 0 ? 0 : foodAmount,
        },
        where: 'pet_id = ? AND date = ?',
        whereArgs: [petId, dateKey],
      );

      return await _getDailyLog(txn, petId, dateKey);
    });
  }

  /// Hayvanın tüm günlük kayıtlarını en yeni gün en üstte olacak şekilde getirir.
  Future<List<DailyLog>> getDailyLogsByPet(int petId) async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      'daily_logs',
      where: 'pet_id = ?',
      whereArgs: [petId],
      orderBy: 'date DESC',
    );
    return maps.map((map) => DailyLog.fromMap(map)).toList();
  }

  /// O gün için kayıt yoksa sıfır değerleriyle ekler.
  /// Tablodaki UNIQUE (pet_id, date) kuralı ve ConflictAlgorithm.ignore
  /// sayesinde aynı hayvan ve tarih için ikinci bir kayıt oluşmaz.
  Future<void> _ensureDailyLogExists(
    DatabaseExecutor db,
    int petId,
    String dateKey,
  ) async {
    final emptyLog = DailyLog(petId: petId, date: dateKey);
    await db.insert(
      'daily_logs',
      emptyLog.toMap(),
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  /// Hayvanın verilen güne (YYYY-MM-DD) ait kaydını okur.
  Future<DailyLog> _getDailyLog(
    DatabaseExecutor db,
    int petId,
    String dateKey,
  ) async {
    final maps = await db.query(
      'daily_logs',
      where: 'pet_id = ? AND date = ?',
      whereArgs: [petId, dateKey],
      limit: 1,
    );
    return DailyLog.fromMap(maps.first);
  }

  // ---------------------------------------------------------------------------
  // Kilo kayıtları (weight_logs)
  // ---------------------------------------------------------------------------

  /// Yeni kilo kaydı ekler ve veritabanının verdiği id ile birlikte döndürür.
  Future<WeightLog> insertWeightLog(WeightLog log) async {
    final db = await _dbHelper.database;
    final id = await db.insert('weight_logs', log.toMap());
    return log.copyWith(id: id);
  }

  /// Hayvanın kilo kayıtlarını tarihe göre eskiden yeniye sıralı getirir
  /// (grafikte soldan sağa doğru çizilebilmesi için).
  Future<List<WeightLog>> getWeightLogsByPet(int petId) async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      'weight_logs',
      where: 'pet_id = ?',
      whereArgs: [petId],
      orderBy: 'recorded_at ASC, id ASC',
    );
    return maps.map((map) => WeightLog.fromMap(map)).toList();
  }

  /// Verilen id'ye sahip kilo kaydını siler; silinen satır sayısını döndürür.
  Future<int> deleteWeightLog(int id) async {
    final db = await _dbHelper.database;
    return await db.delete('weight_logs', where: 'id = ?', whereArgs: [id]);
  }
}
