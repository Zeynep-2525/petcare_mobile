class Pet {
  // Ekip genelinde yazım hatasını önlemek için sabit tür kodları
  static const String speciesCat = 'cat';
  static const String speciesDog = 'dog';
  static const String speciesOther = 'other';

  final int? id;
  final String name;
  final String species;
  final String breed;
  final DateTime birthDate;
  final int targetWaterMl;
  final int targetFoodGr;
  final String? photoPath;

  const Pet({
    this.id,
    required this.name,
    required this.species,
    required this.breed,
    required this.birthDate,
    required this.targetWaterMl,
    required this.targetFoodGr,
    this.photoPath,
  });

  /// SQLite satırından (Map) Pet nesnesi üretir.
  factory Pet.fromMap(Map<String, dynamic> map) {
    return Pet(
      id: map['id'] as int?,
      name: map['name'] as String,
      species: map['species'] as String,
      breed: map['breed'] as String,
      birthDate: DateTime.parse(map['birth_date'] as String),
      targetWaterMl: map['target_water_ml'] as int,
      targetFoodGr: map['target_food_gr'] as int,
      photoPath: map['photo_path'] as String?,
    );
  }

  /// Pet nesnesini SQLite'a yazılacak Map formatına dönüştürür.
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'species': species,
      'breed': breed,
      'birth_date': birthDate.toIso8601String(),
      'target_water_ml': targetWaterMl,
      'target_food_gr': targetFoodGr,
      'photo_path': photoPath,
    };
  }

  /// Mevcut nesneyi bozmadan yalnızca değişen alanlarla yeni kopya üretir.
  Pet copyWith({
    int? id,
    String? name,
    String? species,
    String? breed,
    DateTime? birthDate,
    int? targetWaterMl,
    int? targetFoodGr,
    String? photoPath,
    bool clearPhoto = false,
  }) {
    return Pet(
      id: id ?? this.id,
      name: name ?? this.name,
      species: species ?? this.species,
      breed: breed ?? this.breed,
      birthDate: birthDate ?? this.birthDate,
      targetWaterMl: targetWaterMl ?? this.targetWaterMl,
      targetFoodGr: targetFoodGr ?? this.targetFoodGr,
      photoPath: clearPhoto ? null : (photoPath ?? this.photoPath),
    );
  }

  /// Doğum tarihine göre güncel yaşı okunabilir metin olarak döndürür.
  String get ageLabel {
    final now = DateTime.now();
    int years = now.year - birthDate.year;
    int months = now.month - birthDate.month;

    if (now.day < birthDate.day) {
      months--;
    }
    if (months < 0) {
      years--;
      months += 12;
    }

    if (years <= 0 && months <= 0) {
      return '1 aylıktan küçük';
    }
    if (years <= 0) {
      return '$months aylık';
    }
    if (months == 0) {
      return '$years yaşında';
    }
    return '$years yaş $months ay';
  }
}
