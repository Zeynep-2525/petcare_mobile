class WeightLog {
  final int? id;
  final int petId;
  final double weight;
  final DateTime recordedAt;

  const WeightLog({
    this.id,
    required this.petId,
    required this.weight,
    required this.recordedAt,
  });

  /// SQLite satırından (Map) WeightLog nesnesi üretir.
  factory WeightLog.fromMap(Map<String, dynamic> map) {
    return WeightLog(
      id: map['id'] as int?,
      petId: map['pet_id'] as int,
      weight: (map['weight'] as num).toDouble(),
      recordedAt: DateTime.parse(map['recorded_at'] as String),
    );
  }

  /// WeightLog nesnesini SQLite'a yazılacak Map formatına dönüştürür.
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'pet_id': petId,
      'weight': weight,
      'recorded_at': recordedAt.toIso8601String(),
    };
  }

  /// Mevcut kaydı bozmadan güncellenmiş alanlarla yeni bir kopya üretir.
  WeightLog copyWith({
    int? id,
    int? petId,
    double? weight,
    DateTime? recordedAt,
  }) {
    return WeightLog(
      id: id ?? this.id,
      petId: petId ?? this.petId,
      weight: weight ?? this.weight,
      recordedAt: recordedAt ?? this.recordedAt,
    );
  }
}
