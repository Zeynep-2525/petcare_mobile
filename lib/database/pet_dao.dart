import '../models/pet.dart';
import '../models/weight_log.dart';
import '../services/database_helper.dart';

class PetDao {
  final DatabaseHelper _dbHelper;

  PetDao({DatabaseHelper? dbHelper})
    : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  /// Yeni evcil hayvanı ve başlangıç kilosunu tek bir transaction içinde kaydeder.
  /// İki işlemden biri başarısız olursa veritabanı değişiklikleri geri alınır.
  Future<Pet> insertPet(Pet pet, double initialWeight) async {
    final db = await _dbHelper.database;

    return await db.transaction((txn) async {
      // 1. Hayvan profilini pets tablosuna ekle ve üretilen id'yi al
      final petId = await txn.insert('pets', pet.toMap());

      // 2. Başlangıç kilosunu aynı transaction içinde weight_logs tablosuna yaz
      final initialWeightLog = WeightLog(
        petId: petId,
        weight: initialWeight,
        recordedAt: DateTime.now(),
      );
      await txn.insert('weight_logs', initialWeightLog.toMap());

      return pet.copyWith(id: petId);
    });
  }

  /// Kayıtlı tüm evcil hayvanları eklenme sırasına göre getirir.
  Future<List<Pet>> getAllPets() async {
    final db = await _dbHelper.database;
    final maps = await db.query('pets', orderBy: 'id ASC');
    return maps.map((map) => Pet.fromMap(map)).toList();
  }

  /// Verilen id'ye sahip evcil hayvanı getirir; bulunamazsa null döndürür.
  Future<Pet?> getPetById(int id) async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      'pets',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (maps.isEmpty) return null;
    return Pet.fromMap(maps.first);
  }

  /// Hayvanın weight_logs tablosundaki en güncel kilo kaydını döndürür.
  Future<WeightLog?> getLatestWeight(int petId) async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      'weight_logs',
      where: 'pet_id = ?',
      whereArgs: [petId],
      orderBy: 'recorded_at DESC, id DESC',
      limit: 1,
    );

    if (maps.isEmpty) return null;
    return WeightLog.fromMap(maps.first);
  }

  /// Mevcut evcil hayvanın profil bilgilerini günceller.
  Future<int> updatePet(Pet pet) async {
    if (pet.id == null) {
      throw ArgumentError(
        'Güncellenecek evcil hayvanın id değeri null olamaz.',
      );
    }

    final db = await _dbHelper.database;
    return await db.update(
      'pets',
      pet.toMap(),
      where: 'id = ?',
      whereArgs: [pet.id],
    );
  }

  /// Evcil hayvanı siler (ON DELETE CASCADE ile bağlı tüm kayıtlar da silinir).
  Future<int> deletePet(int id) async {
    final db = await _dbHelper.database;
    return await db.delete('pets', where: 'id = ?', whereArgs: [id]);
  }
}
