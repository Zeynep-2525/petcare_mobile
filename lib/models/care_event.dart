class CareEvent {
  // Takvim filtreleri ve JSON aşı şablonu için sabit kategori kodları
  static const String typeVaccine = 'vaccine';
  static const String typeVet = 'vet';
  static const String typeMedicine = 'medicine';
  static const String typeBath = 'bath';

  final int? id;
  final int petId;
  final String type;
  final String title;
  final String? notes;
  final DateTime scheduledAt;
  final bool isCompleted;
  final int? notificationId;

  const CareEvent({
    this.id,
    required this.petId,
    required this.type,
    required this.title,
    this.notes,
    required this.scheduledAt,
    this.isCompleted = false,
    this.notificationId,
  });

  /// SQLite satırından (Map) CareEvent nesnesi üretir.
  factory CareEvent.fromMap(Map<String, dynamic> map) {
    return CareEvent(
      id: map['id'] as int?,
      petId: map['pet_id'] as int,
      type: map['type'] as String,
      title: map['title'] as String,
      notes: map['notes'] as String?,
      scheduledAt: DateTime.parse(map['scheduled_at'] as String),
      isCompleted: (map['is_completed'] as int? ?? 0) == 1,
      notificationId: map['notification_id'] as int?,
    );
  }

  /// CareEvent nesnesini SQLite'a yazılacak Map formatına dönüştürür.
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'pet_id': petId,
      'type': type,
      'title': title,
      'notes': notes,
      'scheduled_at': scheduledAt.toIso8601String(),
      'is_completed': isCompleted ? 1 : 0,
      'notification_id': notificationId,
    };
  }

  /// Mevcut kaydı bozmadan güncellenmiş alanlarla yeni bir kopya üretir.
  CareEvent copyWith({
    int? id,
    int? petId,
    String? type,
    String? title,
    String? notes,
    DateTime? scheduledAt,
    bool? isCompleted,
    int? notificationId,
  }) {
    return CareEvent(
      id: id ?? this.id,
      petId: petId ?? this.petId,
      type: type ?? this.type,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      isCompleted: isCompleted ?? this.isCompleted,
      notificationId: notificationId ?? this.notificationId,
    );
  }
}
