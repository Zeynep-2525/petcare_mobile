class DailyLog {
  final int? id;
  final int petId;
  final String date; // 'YYYY-MM-DD' formatında gün anahtarı
  final int foodAmount;
  final int waterAmount;

  const DailyLog({
    this.id,
    required this.petId,
    required this.date,
    this.foodAmount = 0,
    this.waterAmount = 0,
  });

  /// DateTime nesnesini veritabanında kullanılan 'YYYY-MM-DD' formatına çevirir.
  static String formatDate(DateTime dateTime) {
    final year = dateTime.year.toString().padLeft(4, '0');
    final month = dateTime.month.toString().padLeft(2, '0');
    final day = dateTime.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  /// SQLite satırından (Map) DailyLog nesnesi üretir.
  factory DailyLog.fromMap(Map<String, dynamic> map) {
    return DailyLog(
      id: map['id'] as int?,
      petId: map['pet_id'] as int,
      date: map['date'] as String,
      foodAmount: map['food_amount'] as int? ?? 0,
      waterAmount: map['water_amount'] as int? ?? 0,
    );
  }

  /// DailyLog nesnesini SQLite'a yazılacak Map formatına dönüştürür.
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'pet_id': petId,
      'date': date,
      'food_amount': foodAmount,
      'water_amount': waterAmount,
    };
  }

  /// Mevcut kaydı bozmadan güncellenmiş alanlarla yeni bir kopya üretir.
  DailyLog copyWith({
    int? id,
    int? petId,
    String? date,
    int? foodAmount,
    int? waterAmount,
  }) {
    return DailyLog(
      id: id ?? this.id,
      petId: petId ?? this.petId,
      date: date ?? this.date,
      foodAmount: foodAmount ?? this.foodAmount,
      waterAmount: waterAmount ?? this.waterAmount,
    );
  }
}
