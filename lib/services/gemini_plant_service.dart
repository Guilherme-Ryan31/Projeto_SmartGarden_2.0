import 'dart:typed_data';
import 'dart:convert';
import 'package:google_generative_ai/google_generative_ai.dart';

class GeminiPlantService {
  static const String _apiKey = 'AIzaSyDxMkJUU68uQFNiz1nwmc0SVy9FWQP8wsA';

  static Future<PlantAnalysis?> analyzePlant(Uint8List imageBytes) async {
    try {
      print('🌿 Iniciando análise da planta...');
      final model = GenerativeModel(
        model: 'gemini-2.0-flash',
        apiKey: _apiKey,
      );

      final prompt = '''
Analise esta imagem de uma planta e forneça as seguintes informações em formato JSON:

{
  "identified": true/false,
  "confidence": 0-100,
  "commonName": "nome popular em português",
  "scientificName": "nome científico",
  "family": "família botânica",
  "description": "descrição detalhada da planta em português (2-3 frases)",
  "careInstructions": {
    "watering": "Frequente/Moderada/Mínima",
    "sunlight": "Sol pleno/Meia-sombra/Sombra",
    "temperature": "temperatura ideal em °C",
    "humidity": "umidade ideal em %"
  },
  "healthStatus": "Saudável/Com problemas",
  "problems": [
    {
      "name": "nome do problema",
      "description": "descrição breve",
      "cause": "causa provável",
      "treatment": "tratamento recomendado"
    }
  ]
}

IMPORTANTE:
- Se não conseguir identificar, retorne "identified": false
- Seja específico e preciso nas informações
- Use português brasileiro
- Se a planta estiver saudável, retorne array vazio em "problems"
- Para temperatura e umidade, forneça valores numéricos realistas
''';

      print('📸 Enviando imagem para Gemini API...');
      final content = [
        Content.multi([
          TextPart(prompt),
          DataPart('image/jpeg', imageBytes),
        ])
      ];

      final response = await model.generateContent(content);
      print('✅ Resposta recebida do Gemini');
      final text = response.text;

      if (text == null) {
        print('❌ Resposta vazia do Gemini');
        return null;
      }

      print('📝 Processando resposta JSON...');
      print('📄 Resposta bruta: $text');

      // Remove markdown code blocks se existirem
      String cleanedText = text
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();

      print('🧹 Resposta limpa: $cleanedText');

      final analysis = PlantAnalysis.fromGeminiResponse(cleanedText);
      print('✅ Análise concluída: ${analysis.commonName}');
      return analysis;
    } catch (e) {
      print('❌ ERRO ao analisar planta: $e');
      print('Stack trace: ${StackTrace.current}');
      rethrow;
    }
  }
}

class PlantAnalysis {
  final bool identified;
  final double confidence;
  final String commonName;
  final String? scientificName;
  final String? family;
  final String? description;
  final CareInstructions? care;
  final String healthStatus;
  final List<PlantProblem> problems;

  PlantAnalysis({
    required this.identified,
    required this.confidence,
    required this.commonName,
    this.scientificName,
    this.family,
    this.description,
    this.care,
    required this.healthStatus,
    required this.problems,
  });

  factory PlantAnalysis.fromGeminiResponse(String jsonResponse) {
    try {
      // Parse manual para evitar problemas com JSON malformado
      final Map<String, dynamic> data = _parseJson(jsonResponse);

      return PlantAnalysis(
        identified: data['identified'] ?? false,
        confidence: (data['confidence'] ?? 0).toDouble(),
        commonName: data['commonName'] ?? 'Planta não identificada',
        scientificName: data['scientificName'],
        family: data['family'],
        description: data['description'],
        care: data['careInstructions'] != null
            ? CareInstructions.fromJson(data['careInstructions'])
            : null,
        healthStatus: data['healthStatus'] ?? 'Saudável',
        problems: (data['problems'] as List<dynamic>?)
                ?.map((p) => PlantProblem.fromJson(p))
                .toList() ??
            [],
      );
    } catch (e) {
      return PlantAnalysis(
        identified: false,
        confidence: 0,
        commonName: 'Erro ao processar resposta',
        healthStatus: 'Desconhecido',
        problems: [],
      );
    }
  }

  static Map<String, dynamic> _parseJson(String text) {
    try {
      // Remove espaços extras e quebras de linha
      text = text.trim();

      // Primeiro tenta usar json.decode nativo
      try {
        return json.decode(text) as Map<String, dynamic>;
      } catch (e) {
        print('⚠️ JSON decode falhou, tentando extração manual: $e');
        // Se falhar, tenta fazer parse manual
        return _extractJsonObject(text);
      }
    } catch (e) {
      print('❌ Erro no parsing: $e');
      rethrow;
    }
  }

  static Map<String, dynamic> _extractJsonObject(String text) {
    final startIndex = text.indexOf('{');
    final endIndex = text.lastIndexOf('}');

    if (startIndex == -1 || endIndex == -1) {
      throw Exception('JSON não encontrado no texto');
    }

    final jsonStr = text.substring(startIndex, endIndex + 1);

    // Parse simples para JSON
    return _simpleJsonParse(jsonStr);
  }

  static Map<String, dynamic> _simpleJsonParse(String json) {
    // Remove espaços e quebras de linha desnecessárias
    json = json.replaceAll(RegExp(r'\s+'), ' ');

    final result = <String, dynamic>{};

    // Extrai valores principais
    result['identified'] = json.contains('"identified": true');
    result['confidence'] = _extractNumber(json, 'confidence') ?? 0;
    result['commonName'] = _extractString(json, 'commonName') ?? '';
    result['scientificName'] = _extractString(json, 'scientificName');
    result['family'] = _extractString(json, 'family');
    result['description'] = _extractString(json, 'description');
    result['healthStatus'] = _extractString(json, 'healthStatus') ?? 'Saudável';

    // Extrai cuidados
    final careMatch = RegExp(r'"careInstructions":\s*\{([^}]+)\}').firstMatch(json);
    if (careMatch != null) {
      final careStr = careMatch.group(1) ?? '';
      result['careInstructions'] = {
        'watering': _extractString(careStr, 'watering') ?? 'Moderada',
        'sunlight': _extractString(careStr, 'sunlight') ?? 'Meia-sombra',
        'temperature': _extractString(careStr, 'temperature') ?? '20',
        'humidity': _extractString(careStr, 'humidity') ?? '50',
      };
    }

    // Extrai problemas
    result['problems'] = <Map<String, dynamic>>[];
    final problemsMatch = RegExp(r'"problems":\s*\[(.*?)\]', dotAll: true).firstMatch(json);
    if (problemsMatch != null) {
      final problemsStr = problemsMatch.group(1) ?? '';
      if (problemsStr.contains('{')) {
        // Tem problemas
        final problems = <Map<String, dynamic>>[];
        final problemMatches = RegExp(r'\{([^}]+)\}').allMatches(problemsStr);

        for (final match in problemMatches) {
          final problemStr = match.group(1) ?? '';
          problems.add({
            'name': _extractString(problemStr, 'name') ?? '',
            'description': _extractString(problemStr, 'description') ?? '',
            'cause': _extractString(problemStr, 'cause') ?? '',
            'treatment': _extractString(problemStr, 'treatment') ?? '',
          });
        }
        result['problems'] = problems;
      }
    }

    return result;
  }

  static String? _extractString(String text, String key) {
    final pattern = '"$key":\\s*"([^"]*)"';
    final match = RegExp(pattern).firstMatch(text);
    return match?.group(1);
  }

  static double? _extractNumber(String text, String key) {
    final pattern = '"$key":\\s*([0-9.]+)';
    final match = RegExp(pattern).firstMatch(text);
    if (match != null) {
      return double.tryParse(match.group(1)!);
    }
    return null;
  }
}

class CareInstructions {
  final String watering;
  final String sunlight;
  final String temperature;
  final String humidity;

  CareInstructions({
    required this.watering,
    required this.sunlight,
    required this.temperature,
    required this.humidity,
  });

  factory CareInstructions.fromJson(Map<String, dynamic> json) {
    return CareInstructions(
      watering: json['watering'] ?? 'Moderada',
      sunlight: json['sunlight'] ?? 'Meia-sombra',
      temperature: json['temperature']?.toString() ?? '20',
      humidity: json['humidity']?.toString() ?? '50',
    );
  }
}

class PlantProblem {
  final String name;
  final String description;
  final String? cause;
  final String? treatment;

  PlantProblem({
    required this.name,
    required this.description,
    this.cause,
    this.treatment,
  });

  factory PlantProblem.fromJson(Map<String, dynamic> json) {
    return PlantProblem(
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      cause: json['cause'],
      treatment: json['treatment'],
    );
  }
}
