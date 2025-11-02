
class Plant {
  final String id;
  final String name;
  final String category;
  final String? imagePath;
  final DateTime createdAt;

  // Novos campos da API Perenual
  final String? scientificName;
  final String? careDescription;
  final String? watering;
  final String? sunlight;
  final int? apiId; // ID da planta na API Perenual

  Plant({
    required this.id,
    required this.name,
    required this.category,
    this.imagePath,
    DateTime? createdAt,
    this.scientificName,
    this.careDescription,
    this.watering,
    this.sunlight,
    this.apiId,
  }) : createdAt = createdAt ?? DateTime.now();

  // Serialização para JSON (salvar no SharedPreferences)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'imagePath': imagePath,
      'createdAt': createdAt.toIso8601String(),
      'scientificName': scientificName,
      'careDescription': careDescription,
      'watering': watering,
      'sunlight': sunlight,
      'apiId': apiId,
    };
  }

  // Desserialização do JSON (carregar do SharedPreferences)
  factory Plant.fromJson(Map<String, dynamic> json) {
    return Plant(
      id: json['id'] as String,
      name: json['name'] as String,
      category: json['category'] as String,
      imagePath: json['imagePath'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      scientificName: json['scientificName'] as String?,
      careDescription: json['careDescription'] as String?,
      watering: json['watering'] as String?,
      sunlight: json['sunlight'] as String?,
      apiId: json['apiId'] as int?,
    );
  }
}
