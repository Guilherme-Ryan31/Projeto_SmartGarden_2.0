import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

class PlantIdService {
  // API Key da Plant.id
  static const String _apiKey = 'GzJpidjDvX0vMCG3NGVAWcZUNyvSGcvvP5PjbubHjOo5AxSWxO';
  static const String _apiEndpoint = 'https://api.plant.id/v2/identify';
  static const String _healthCheckEndpoint = 'https://api.plant.id/v2/health_check';

  // Testar conexão com a API
  Future<bool> testConnection() async {
    try {
      final response = await http.get(
        Uri.parse(_healthCheckEndpoint),
        headers: {'Api-Key': _apiKey},
      ).timeout(const Duration(seconds: 10));

      return response.statusCode == 200;
    } catch (e) {
      print('❌ Erro ao testar conexão: $e');
      return false;
    }
  }

  // Identificar planta a partir de um arquivo de imagem
  Future<PlantIdentificationResult> identifyPlant(String imagePath) async {
    try {
      // Ler e converter imagem para base64
      final imageFile = File(imagePath);
      final imageBytes = await imageFile.readAsBytes();
      final base64Image = base64Encode(imageBytes);

      print('📤 Enviando imagem para identificação... (${imageBytes.length} bytes)');

      // Fazer requisição POST
      final response = await http.post(
        Uri.parse(_apiEndpoint),
        headers: {
          'Content-Type': 'application/json',
          'Api-Key': _apiKey,
        },
        body: jsonEncode({
          'images': [base64Image],
          'modifiers': ['similar_images'],
          'plant_details': [
            'common_names',
            'taxonomy',
            'url',
            'wiki_description',
            'watering',
          ],
        }),
      ).timeout(const Duration(seconds: 30));

      print('📥 Resposta recebida: ${response.statusCode}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);

        if (data['suggestions'] != null && data['suggestions'].isNotEmpty) {
          return PlantIdentificationResult.fromJson(data['suggestions'][0]);
        } else {
          throw PlantIdException('Nenhuma planta foi identificada na imagem.');
        }
      } else if (response.statusCode == 401) {
        throw PlantIdException('API Key inválida. Verifique sua configuração.');
      } else if (response.statusCode == 429) {
        throw PlantIdException('Limite de requisições excedido. Tente novamente mais tarde.');
      } else {
        throw PlantIdException('Erro ${response.statusCode}: ${response.body}');
      }
    } on SocketException {
      throw PlantIdException('Sem conexão com a internet. Verifique sua rede.');
    } on http.ClientException {
      throw PlantIdException('Erro de conexão com o servidor.');
    } catch (e) {
      if (e is PlantIdException) {
        rethrow;
      }
      throw PlantIdException('Erro ao identificar planta: $e');
    }
  }
}

// Modelo de resultado da identificação
class PlantIdentificationResult {
  final String scientificName;
  final String? commonName;
  final double probability;
  final String? family;
  final String? genus;
  final String? wikiDescription;
  final String? url;

  PlantIdentificationResult({
    required this.scientificName,
    this.commonName,
    required this.probability,
    this.family,
    this.genus,
    this.wikiDescription,
    this.url,
  });

  factory PlantIdentificationResult.fromJson(Map<String, dynamic> json) {
    final plantDetails = json['plant_details'];
    final taxonomy = plantDetails?['taxonomy'];

    return PlantIdentificationResult(
      scientificName: json['plant_name'] ?? 'Desconhecida',
      commonName: plantDetails?['common_names']?.isNotEmpty == true
          ? plantDetails['common_names'][0]
          : null,
      probability: (json['probability'] ?? 0.0).toDouble(),
      family: taxonomy?['family'],
      genus: taxonomy?['genus'],
      wikiDescription: plantDetails?['wiki_description']?['value'],
      url: plantDetails?['url'],
    );
  }

  // Retorna descrição truncada para UI
  String get shortDescription {
    if (wikiDescription == null || wikiDescription!.isEmpty) {
      return 'Sem descrição disponível.';
    }

    if (wikiDescription!.length <= 200) {
      return wikiDescription!;
    }

    return '${wikiDescription!.substring(0, 200)}...';
  }

  // Retorna o nome para exibição (prioriza comum, depois científico)
  String get displayName {
    return commonName ?? scientificName;
  }

  // Retorna porcentagem de confiança formatada
  String get confidencePercent {
    return '${(probability * 100).toStringAsFixed(1)}%';
  }
}

// Exceção customizada para erros da API
class PlantIdException implements Exception {
  final String message;

  PlantIdException(this.message);

  @override
  String toString() => message;
}
