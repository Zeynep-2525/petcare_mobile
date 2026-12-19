import '../models/care_event.dart';
import '../services/database_helper.dart';

class CareDao {
  final DatabaseHelper _dbHelper;

  CareDao({DatabaseHelper? dbHelper})
    : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  /// Yeni bakım etkinliğini kaydeder ve üretilen id ile birlikte geri döndürür.
  Future<CareEvent> insertEvent(CareEvent event) async {
    final db = await _dbHelper.database;
    final id = await db.insert('care_events', event.toMap());
    return event.copyWith(id: id);
  }

  /// Birden fazla etkinliği (ör. otomatik aşı takvimi) tek transaction içinde
  /// ekler. Biri başarısız olursa hiçbiri kaydedilmez.
  Future<List<CareEvent>> insertEvents(List<CareEvent> events) async {
    final db = await _dbHelper.database;

    return await db.transaction((txn) async {
      final saved = <CareEvent>[];
      for (final event in events) {
        final id = await txn.insert('care_events', event.toMap());
        saved.add(event.copyWith(id: id));
      }
      return saved;
    });
  }

  /// Mevcut etkinliği günceller (düzenleme formu için).
  Future<int> updateEvent(CareEvent event) async {
    if (event.id == null) {
      throw ArgumentError('Güncellenecek etkinliğin id değeri null olamaz.');
    }

    final db = await _dbHelper.database;
    return await db.update(
      'care_events',
      event.toMap(),
      where: 'id = ?',
      whereArgs: [event.id],
    );
  }

  /// Bir hayvanın etkinliklerini tarihe göre sıralı getirir.
  /// [completed] true ise yalnızca tamamlananlar, false ise yalnızca
  /// tamamlanmamışlar, null ise hepsi gelir.
  Future<List<CareEvent>> getEventsByPet(
    int petId, {
    bool? completed,
  }) async {
    final db = await _dbHelper.database;

    final where = StringBuffer('pet_id = ?');
    final args = <Object?>[petId];
    if (completed != null) {
      where.write(' AND is_completed = ?');
      args.add(completed ? 1 : 0);
    }

    final maps = await db.query(
      'care_events',
      where: where.toString(),
      whereArgs: args,
      orderBy: 'scheduled_at ASC',
    );
    return maps.map((map) => CareEvent.fromMap(map)).toList();
  }

  /// Seçilen güne ait etkinlikleri saat sırasına göre getirir.
  /// [petId] verilirse yalnızca o hayvanın etkinlikleri gelir.
  /// [type] verilirse kategori filtresi uygulanır (CareEvent.typeVaccine vb.).
  Future<List<CareEvent>> getEventsByDate(
    DateTime date, {
    int? petId,
    String? type,
  }) async {
    final dayStart = DateTime(date.year, date.month, date.day);
    final nextDay = dayStart.add(const Duration(days: 1));

    return _queryRange(dayStart, nextDay, petId: petId, type: type);
  }

  /// Takvimde nokta işaretleri çıkarmak için bir aydaki tüm etkinlikleri getirir.
  Future<List<CareEvent>> getEventsByMonth(DateTime month, {int? petId}) async {
    final monthStart = DateTime(month.year, month.month);
    final nextMonth = DateTime(month.year, month.month + 1);

    return _queryRange(monthStart, nextMonth, petId: petId);
  }

  /// Ana ekrandaki "Yaklaşan Bakımlar" için tamamlanmamış, en yakın
  /// etkinlikleri getirir. Bugünün saati geçmiş etkinlikleri de dahil olması
  /// için sayım bugünün başlangıcından yapılır.
  Future<List<CareEvent>> getUpcomingEvents({int? petId, int limit = 3}) async {
    final db = await _dbHelper.database;
    final today = DateTime.now();
    final todayStart = DateTime(today.year, today.month, today.day);

    final where = StringBuffer('is_completed = 0 AND scheduled_at >= ?');
    final args = <Object?>[todayStart.toIso8601String()];
    if (petId != null) {
      where.write(' AND pet_id = ?');
      args.add(petId);
    }

    final maps = await db.query(
      'care_events',
      where: where.toString(),
      whereArgs: args,
      orderBy: 'scheduled_at ASC',
      limit: limit,
    );
    return maps.map((map) => CareEvent.fromMap(map)).toList();
  }

  /// Geçmiş bakım ekranı için tamamlanmış etkinlikleri en yeniden eskiye
  /// getirir. [type] ile kategori filtresi, [petId] ile hayvan filtresi uygulanır.
  Future<List<CareEvent>> getCompletedEvents({
    int? petId,
    String? type,
  }) async {
    final db = await _dbHelper.database;

    final where = StringBuffer('is_completed = 1');
    final args = <Object?>[];
    if (petId != null) {
      where.write(' AND pet_id = ?');
      args.add(petId);
    }
    if (type != null) {
      where.write(' AND type = ?');
      args.add(type);
    }

    final maps = await db.query(
      'care_events',
      where: where.toString(),
      whereArgs: args,
      orderBy: 'scheduled_at DESC',
    );
    return maps.map((map) => CareEvent.fromMap(map)).toList();
  }

  /// Etkinliği tamamlandı olarak işaretler. [completed] false verilirse
  /// işaret geri alınır.
  Future<int> markAsCompleted(int id, {bool completed = true}) async {
    final db = await _dbHelper.database;
    return await db.update(
      'care_events',
      {'is_completed': completed ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Etkinliğe ait bildirim numarasını kaydeder (bildirim iptali için gerekli).
  Future<int> updateNotificationId(int id, int? notificationId) async {
    final db = await _dbHelper.database;
    return await db.update(
      'care_events',
      {'notification_id': notificationId},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Etkinliği siler.
  Future<int> deleteEvent(int id) async {
    final db = await _dbHelper.database;
    return await db.delete('care_events', where: 'id = ?', whereArgs: [id]);
  }

  /// [start] dahil, [end] hariç tarih aralığındaki etkinlikleri getirir.
  /// scheduled_at ISO-8601 metni olarak saklandığı için metin karşılaştırması
  /// tarih sırasıyla aynı sonucu verir.
  Future<List<CareEvent>> _queryRange(
    DateTime start,
    DateTime end, {
    int? petId,
    String? type,
  }) async {
    final db = await _dbHelper.database;

    final where = StringBuffer('scheduled_at >= ? AND scheduled_at < ?');
    final args = <Object?>[start.toIso8601String(), end.toIso8601String()];
    if (petId != null) {
      where.write(' AND pet_id = ?');
      args.add(petId);
    }
    if (type != null) {
      where.write(' AND type = ?');
      args.add(type);
    }

    final maps = await db.query(
      'care_events',
      where: where.toString(),
      whereArgs: args,
      orderBy: 'scheduled_at ASC',
    );
    return maps.map((map) => CareEvent.fromMap(map)).toList();
  }
}