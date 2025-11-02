import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;

class PlantIdService {
  static const String _apiKey = '1nNocIhrWrBNWRMlQfhsL1WAjr1HloEouTGCcmbDCUTmfpxCTv';
  static const String _baseUrl = 'https://plant.id/api/v3';

  /// Identifica uma planta a partir de bytes de imagem
  static Future<PlantIdentificationResult?> identifyPlant(Uint8List imageBytes) async {
    try {
      // Converte a imagem para base64
      final base64Image = base64Encode(imageBytes);

      final response = await http.post(
        Uri.parse('$_baseUrl/identification'),
        headers: {
          'Content-Type': 'application/json',
          'Api-Key': _apiKey,
        },
        body: json.encode({
          'images': ['data:image/jpeg;base64,$base64Image'],
          'similar_images': true,
          'health': 'all', // Inclui diagnóstico de saúde
          'disease_details': ['cause', 'treatment', 'classification', 'common_names'],
        }),
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = json.decode(response.body);
        return PlantIdentificationResult.fromJson(data);
      } else {
        return null;
      }
    } catch (e) {
      return null;
    }
  }
}

/// Resultado da identificação de planta
class PlantIdentificationResult {
  final List<PlantSuggestion> suggestions;
  final HealthAssessment? health;
  final bool isPlant;
  final double isPlantProbability;

  PlantIdentificationResult({
    required this.suggestions,
    this.health,
    required this.isPlant,
    required this.isPlantProbability,
  });

  factory PlantIdentificationResult.fromJson(Map<String, dynamic> json) {
    final result = json['result'] ?? json;
    final classification = result['classification'] ?? {};

    return PlantIdentificationResult(
      suggestions: (result['suggestions'] as List<dynamic>? ?? [])
          .map((s) => PlantSuggestion.fromJson(s))
          .toList(),
      health: result['is_healthy'] != null || result['disease'] != null
          ? HealthAssessment.fromJson(result)
          : null,
      isPlant: classification['suggestions']?[0]?['name'] == 'plant',
      isPlantProbability: (classification['suggestions']?[0]?['probability'] as num?)?.toDouble() ?? 1.0,
    );
  }
}

/// Sugestão de planta identificada
class PlantSuggestion {
  final String name;
  final double probability;
  final List<String> scientificName;
  final PlantDetails? details;
  final List<SimilarImage> similarImages;

  PlantSuggestion({
    required this.name,
    required this.probability,
    required this.scientificName,
    this.details,
    required this.similarImages,
  });

  factory PlantSuggestion.fromJson(Map<String, dynamic> json) {
    return PlantSuggestion(
      name: json['name'] ?? json['plant_name'] ?? '',
      probability: (json['probability'] ?? 0.0).toDouble(),
      scientificName: [
        if (json['plant_details']?['scientific_name'] != null)
          json['plant_details']['scientific_name']
      ],
      details: json['plant_details'] != null
          ? PlantDetails.fromJson(json['plant_details'])
          : null,
      similarImages: (json['similar_images'] as List<dynamic>? ?? [])
          .map((img) => SimilarImage.fromJson(img))
          .toList(),
    );
  }
}

/// Detalhes da planta
class PlantDetails {
  final String? scientificName;
  final List<String>? commonNames;
  final Taxonomy? taxonomy;
  final WikiDescription? description;
  final String? url;
  final String? imageUrl;
  final WateringInfo? watering;
  final List<String>? sunlight;

  PlantDetails({
    this.scientificName,
    this.commonNames,
    this.taxonomy,
    this.description,
    this.url,
    this.imageUrl,
    this.watering,
    this.sunlight,
  });

  factory PlantDetails.fromJson(Map<String, dynamic> json) {
    return PlantDetails(
      scientificName: json['scientific_name'],
      commonNames: (json['common_names'] as List<dynamic>?)
          ?.map((n) => n.toString())
          .toList(),
      taxonomy: json['taxonomy'] != null
          ? Taxonomy.fromJson(json['taxonomy'])
          : null,
      description: json['wiki_description'] != null
          ? WikiDescription.fromJson(json['wiki_description'])
          : null,
      url: json['url'],
      imageUrl: json['image']?['value'],
      watering: json['watering'] != null
          ? WateringInfo.fromJson(json['watering'])
          : null,
      sunlight: (json['sunlight'] as List<dynamic>?)
          ?.map((s) => s.toString())
          .toList(),
    );
  }
}

/// Informação sobre rega
class WateringInfo {
  final String? min;
  final String? max;

  WateringInfo({this.min, this.max});

  factory WateringInfo.fromJson(Map<String, dynamic> json) {
    return WateringInfo(
      min: json['min'],
      max: json['max'],
    );
  }

  String get display {
    if (max != null) return _translateWatering(max!);
    if (min != null) return _translateWatering(min!);
    return 'Moderada';
  }

  String _translateWatering(String value) {
    switch (value.toLowerCase()) {
      case 'frequent':
        return 'Frequente';
      case 'average':
        return 'Moderada';
      case 'minimum':
        return 'Mínima';
      default:
        return value;
    }
  }
}

/// Descrição da Wikipedia
class WikiDescription {
  final String value;
  final String? citation;
  final String? license;

  WikiDescription({
    required this.value,
    this.citation,
    this.license,
  });

  factory WikiDescription.fromJson(Map<String, dynamic> json) {
    return WikiDescription(
      value: json['value'] ?? '',
      citation: json['citation'],
      license: json['license_name'],
    );
  }
}

/// Taxonomia da planta
class Taxonomy {
  final String? family;
  final String? genus;
  final String? order;
  final String? phylum;
  final String? kingdom;

  Taxonomy({
    this.family,
    this.genus,
    this.order,
    this.phylum,
    this.kingdom,
  });

  factory Taxonomy.fromJson(Map<String, dynamic> json) {
    return Taxonomy(
      family: json['family'],
      genus: json['genus'],
      order: json['order'],
      phylum: json['phylum'],
      kingdom: json['kingdom'],
    );
  }
}

/// Imagem similar
class SimilarImage {
  final String url;
  final double similarity;
  final String? license;
  final String? citation;

  SimilarImage({
    required this.url,
    required this.similarity,
    this.license,
    this.citation,
  });

  factory SimilarImage.fromJson(Map<String, dynamic> json) {
    return SimilarImage(
      url: json['url'] ?? json['url_small'] ?? '',
      similarity: (json['similarity'] ?? 0.0).toDouble(),
      license: json['license_name'],
      citation: json['citation'],
    );
  }
}

/// Avaliação de saúde da planta
class HealthAssessment {
  final bool isHealthy;
  final double isHealthyProbability;
  final List<Disease> diseases;

  HealthAssessment({
    required this.isHealthy,
    required this.isHealthyProbability,
    required this.diseases,
  });

  factory HealthAssessment.fromJson(Map<String, dynamic> json) {
    final isHealthy = json['is_healthy']?['binary'] ?? true;
    final probability = (json['is_healthy']?['probability'] ?? 1.0).toDouble();

    return HealthAssessment(
      isHealthy: isHealthy,
      isHealthyProbability: probability,
      diseases: (json['disease']?['suggestions'] as List<dynamic>? ?? [])
          .map((d) => Disease.fromJson(d))
          .toList(),
    );
  }
}

/// Doença ou problema detectado
class Disease {
  final String name;
  final double probability;
  final String? commonName;
  final String? cause;
  final String? treatment;
  final List<SimilarImage> similarImages;

  Disease({
    required this.name,
    required this.probability,
    this.commonName,
    this.cause,
    this.treatment,
    required this.similarImages,
  });

  factory Disease.fromJson(Map<String, dynamic> json) {
    final details = json['details'] ?? {};
    final commonNames = details['common_names'] as List<dynamic>?;

    return Disease(
      name: json['name'] ?? '',
      probability: (json['probability'] ?? 0.0).toDouble(),
      commonName: commonNames?.isNotEmpty == true ? commonNames![0] : null,
      cause: details['cause'],
      treatment: details['treatment']?['chemical']?.isNotEmpty == true
          ? details['treatment']['chemical'].join(', ')
          : details['treatment']?['biological']?.isNotEmpty == true
              ? details['treatment']['biological'].join(', ')
              : null,
      similarImages: (json['similar_images'] as List<dynamic>? ?? [])
          .map((img) => SimilarImage.fromJson(img))
          .toList(),
    );
  }

  /// Retorna uma descrição curta do problema
  String getShortDescription() {
    if (commonName != null) return commonName!;
    // Converte nome técnico para algo legível
    return name
        .replaceAll('_', ' ')
        .split(' ')
        .map((word) => word.isEmpty ? '' : word[0].toUpperCase() + word.substring(1))
        .join(' ');
  }
}

/// Exceção customizada para erros da API
class PlantIdException implements Exception {
  final String message;

  PlantIdException(this.message);

  @override
  String toString() => message;
}
