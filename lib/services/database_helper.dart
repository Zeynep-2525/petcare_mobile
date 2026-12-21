import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  // Uygulama genelinde tek bir örnek kullanmak için Singleton yapısı
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  /// Açık veritabanı bağlantısını döndürür; yoksa ilk kez başlatır.
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('petcare.db');
    return _database!;
  }

  Future<Database> _initDB(String fileName) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, fileName);

    return await openDatabase(
      path,
      version: 1,
      onConfigure: _onConfigure,
      onCreate: _onCreate,
    );
  }

  /// Her veritabanı bağlantısı açıldığında Foreign Key desteğini etkinleştirir.
  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON;');
  }

  /// Veritabanı ilk kez oluşturulduğunda 4 tabloyu ve indeksleri kurar.
  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE pets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        species TEXT NOT NULL,
        breed TEXT NOT NULL,
        birth_date TEXT NOT NULL,
        target_water_ml INTEGER NOT NULL,
        target_food_gr INTEGER NOT NULL,
        photo_path TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE weight_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        pet_id INTEGER NOT NULL,
        weight REAL NOT NULL,
        recorded_at TEXT NOT NULL,
        FOREIGN KEY (pet_id) REFERENCES pets (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE care_events (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        pet_id INTEGER NOT NULL,
        type TEXT NOT NULL,
        title TEXT NOT NULL,
        notes TEXT,
        scheduled_at TEXT NOT NULL,
        is_completed INTEGER NOT NULL DEFAULT 0,
        notification_id INTEGER,
        FOREIGN KEY (pet_id) REFERENCES pets (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE daily_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        pet_id INTEGER NOT NULL,
        date TEXT NOT NULL,
        food_amount INTEGER NOT NULL DEFAULT 0,
        water_amount INTEGER NOT NULL DEFAULT 0,
        UNIQUE (pet_id, date),
        FOREIGN KEY (pet_id) REFERENCES pets (id) ON DELETE CASCADE
      )
    ''');

    // pet_id bazlı sorguları ve CASCADE silme işlemlerini hızlandıran indeksler
    await db.execute(
      'CREATE INDEX idx_weight_logs_pet_id ON weight_logs (pet_id)',
    );
    await db.execute(
      'CREATE INDEX idx_care_events_pet_id ON care_events (pet_id)',
    );
    await db.execute(
      'CREATE INDEX idx_daily_logs_pet_date ON daily_logs (pet_id, date)',
    );
  }

  /// Testlerde veya uygulama kapanırken veritabanı bağlantısını kapatır.
  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
    }
  }
}
