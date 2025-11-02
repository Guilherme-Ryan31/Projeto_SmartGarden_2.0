import 'dart:convert';
import 'package:http/http.dart' as http;

class PerenualApiService {
  static const String _baseUrl = 'https://perenual.com/api';
  static const String _apiKey = 'sk-m2Tf6906761ac11ff13255'; // Sua API key

  /// Busca plantas pelo nome
  static Future<List<PlantSearchResult>> searchPlants(String query) async {
    if (query.trim().isEmpty) return [];

    try {
      final url = Uri.parse('$_baseUrl/species-list?key=$_apiKey&q=$query');
      print('🔍 Buscando plantas: $url'); // Debug

      final response = await http.get(url);
      print('📡 Status: ${response.statusCode}'); // Debug

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('📦 Dados recebidos: ${data.toString().substring(0, data.toString().length > 200 ? 200 : data.toString().length)}'); // Debug

        final List<dynamic> plants = data['data'] ?? [];
        print('🌱 Plantas encontradas: ${plants.length}'); // Debug

        return plants.map((json) => PlantSearchResult.fromJson(json)).toList();
      } else {
        print('❌ Erro ${response.statusCode}: ${response.body}'); // Debug
        throw Exception('Erro ao buscar plantas: ${response.statusCode}');
      }
    } catch (e) {
      print('💥 Exceção: $e'); // Debug
      throw Exception('Erro na requisição: $e');
    }
  }

  /// Busca detalhes de uma planta específica pelo ID
  static Future<PlantDetails?> getPlantDetails(int plantId) async {
    try {
      final url = Uri.parse('$_baseUrl/species/details/$plantId?key=$_apiKey');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return PlantDetails.fromJson(data);
      } else {
        return null;
      }
    } catch (e) {
      return null;
    }
  }
}

/// Modelo para resultado de busca
class PlantSearchResult {
  final int id;
  final String commonName;
  final List<String> scientificName;
  final String? imageUrl;
  final String? cycle;
  final String? watering;
  final List<String> sunlight;

  PlantSearchResult({
    required this.id,
    required this.commonName,
    required this.scientificName,
    this.imageUrl,
    this.cycle,
    this.watering,
    required this.sunlight,
  });

  factory PlantSearchResult.fromJson(Map<String, dynamic> json) {
    // Helper para converter campos que podem ser String ou List
    List<String> parseListField(dynamic value) {
      if (value == null) return [];
      if (value is String) return value.isEmpty ? [] : [value];
      if (value is List) return List<String>.from(value);
      return [];
    }

    return PlantSearchResult(
      id: json['id'] ?? 0,
      commonName: json['common_name'] ?? '',
      scientificName: parseListField(json['scientific_name']),
      imageUrl: json['default_image']?['thumbnail'],
      cycle: json['cycle'],
      watering: json['watering'],
      sunlight: parseListField(json['sunlight']),
    );
  }
}

/// Modelo para detalhes completos da planta
class PlantDetails {
  final int id;
  final String commonName;
  final List<String> scientificName;
  final String? description;
  final String? imageUrl;
  final String? watering;
  final List<String> sunlight;
  final String? maintenance;
  final String? careLevel;
  final bool? indoor;
  final String? growthRate;

  PlantDetails({
    required this.id,
    required this.commonName,
    required this.scientificName,
    this.description,
    this.imageUrl,
    this.watering,
    required this.sunlight,
    this.maintenance,
    this.careLevel,
    this.indoor,
    this.growthRate,
  });

  factory PlantDetails.fromJson(Map<String, dynamic> json) {
    // Helper para converter campos que podem ser String ou List
    List<String> parseListField(dynamic value) {
      if (value == null) return [];
      if (value is String) return value.isEmpty ? [] : [value];
      if (value is List) return List<String>.from(value);
      return [];
    }

    return PlantDetails(
      id: json['id'] ?? 0,
      commonName: json['common_name'] ?? '',
      scientificName: parseListField(json['scientific_name']),
      description: json['description'],
      imageUrl: json['default_image']?['original_url'],
      watering: json['watering'],
      sunlight: parseListField(json['sunlight']),
      maintenance: json['maintenance'],
      careLevel: json['care_level'],
      indoor: json['indoor'],
      growthRate: json['growth_rate'],
    );
  }

  /// Gera uma descrição amigável dos cuidados
  String getCareDescription() {
    List<String> parts = [];

    if (watering != null) {
      String wateringText = '';
      switch (watering?.toLowerCase()) {
        case 'frequent':
          wateringText = 'Regar frequentemente, mantendo o solo sempre úmido';
          break;
        case 'average':
          wateringText = 'Regar moderadamente, deixando o solo secar levemente entre regas';
          break;
        case 'minimum':
          wateringText = 'Regar pouco, deixando o solo secar bem entre regas';
          break;
        default:
          wateringText = 'Rega: $watering';
      }
      parts.add(wateringText);
    }

    if (sunlight.isNotEmpty) {
      String sunText = '';
      if (sunlight.contains('full_sun') || sunlight.contains('full sun')) {
        sunText = 'Necessita de sol pleno';
      } else if (sunlight.contains('part_shade') || sunlight.contains('part shade')) {
        sunText = 'Prefere sol parcial ou meia-sombra';
      } else if (sunlight.contains('full_shade') || sunlight.contains('full shade')) {
        sunText = 'Prefere sombra total';
      } else {
        sunText = 'Luminosidade: ${sunlight.join(", ")}';
      }
      parts.add(sunText);
    }

    if (parts.isEmpty) {
      return 'Informações de cuidados não disponíveis. Consulte um especialista para cuidados específicos.';
    }

    return '${parts.join('. ')}.';
  }
}
