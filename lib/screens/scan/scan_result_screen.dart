import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:uuid/uuid.dart';
import '../../services/plant_id_service.dart';
import '../../services/plant_repository.dart';
import '../../models/plant.dart';

class ScanResultScreen extends StatelessWidget {
  final PlantIdentificationResult result;
  final Uint8List imageBytes;

  const ScanResultScreen({
    super.key,
    required this.result,
    required this.imageBytes,
  });

  @override
  Widget build(BuildContext context) {
    final suggestion = result.suggestions.first;
    final details = suggestion.details;
    final health = result.health;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: CustomScrollView(
        slivers: [
          // AppBar com imagem
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            backgroundColor: const Color(0xFF0E520E),
            leading: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                margin: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: Color(0xFF0E520E),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close, color: Colors.white),
              ),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Image.memory(
                    imageBytes,
                    fit: BoxFit.cover,
                  ),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.7),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Conteúdo
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header de sucesso
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.green.shade200),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.check_circle, color: Colors.green, size: 28),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Planta identificada com sucesso!',
                                style: GoogleFonts.montserratAlternates(
                                  color: Colors.green,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              Text(
                                'Confiança: ${(suggestion.probability * 100).toStringAsFixed(1)}%',
                                style: GoogleFonts.workSans(
                                  color: Colors.green.shade700,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Nome da planta
                  Text(
                    suggestion.name,
                    style: GoogleFonts.montserratAlternates(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Nome científico e família
                  if (details != null) ...[
                    if (details.scientificName != null)
                      Row(
                        children: [
                          const Icon(BootstrapIcons.mortarboard, size: 16, color: Colors.grey),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              details.scientificName!,
                              style: GoogleFonts.workSans(
                                fontSize: 14,
                                color: Colors.grey,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 4),
                    if (details.taxonomy?.family != null)
                      Row(
                        children: [
                          const Text('Família', style: TextStyle(fontSize: 12, color: Colors.grey)),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0E520E).withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              details.taxonomy!.family!,
                              style: GoogleFonts.workSans(
                                fontSize: 12,
                                color: const Color(0xFF0E520E),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],

                  const SizedBox(height: 24),

                  // Descrição
                  if (details?.description != null) ...[
                    Text(
                      'Descrição',
                      style: GoogleFonts.montserratAlternates(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      details!.description!.value.length > 300
                          ? '${details.description!.value.substring(0, 300)}...'
                          : details.description!.value,
                      style: GoogleFonts.workSans(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],

                  // Condições Ideais
                  Text(
                    'Condições Ideais',
                    style: GoogleFonts.montserratAlternates(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildConditionCard(
                          icon: BootstrapIcons.droplet_fill,
                          iconColor: Colors.blue,
                          label: 'Água',
                          value: details?.watering?.display ?? 'Moderada',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildConditionCard(
                          icon: BootstrapIcons.sun_fill,
                          iconColor: Colors.orange,
                          label: 'Luz',
                          value: details?.sunlight?.first.replaceAll('_', ' ') ?? 'Moderada',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildConditionCard(
                          icon: BootstrapIcons.thermometer_half,
                          iconColor: Colors.red,
                          label: 'Temperatura',
                          value: '20°C',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildConditionCard(
                          icon: BootstrapIcons.moisture,
                          iconColor: Colors.teal,
                          label: 'Umidade do ar',
                          value: '50%',
                        ),
                      ),
                    ],
                  ),

                  // Diagnóstico de Problemas
                  if (health != null && health.diseases.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    Text(
                      'Diagnóstico de Problemas',
                      style: GoogleFonts.montserratAlternates(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...health.diseases.take(3).map((disease) => _buildDiseaseCard(disease)),
                  ] else ...[
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.green.shade200),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.check_circle, color: Colors.green.shade700),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Nenhum problema detectado na planta',
                              style: GoogleFonts.workSans(
                                color: Colors.green.shade700,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 32),

                  // Botão "Deseja cadastrar essa planta?"
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => _registerPlant(context, suggestion),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0E520E),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'Deseja cadastrar essa planta?',
                        style: GoogleFonts.montserratAlternates(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConditionCard({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Icon(icon, color: iconColor, size: 28),
          const SizedBox(height: 8),
          Text(
            label,
            style: GoogleFonts.workSans(
              fontSize: 12,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: GoogleFonts.montserratAlternates(
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildDiseaseCard(Disease disease) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.orange.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.orange.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(BootstrapIcons.exclamation_triangle, color: Colors.orange.shade700, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  disease.getShortDescription(),
                  style: GoogleFonts.montserratAlternates(
                    fontWeight: FontWeight.bold,
                    color: Colors.orange.shade900,
                  ),
                ),
              ),
            ],
          ),
          if (disease.cause != null) ...[
            const SizedBox(height: 8),
            Text(
              'Causa: ${disease.cause}',
              style: GoogleFonts.workSans(
                fontSize: 12,
                color: Colors.orange.shade800,
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _registerPlant(BuildContext context, PlantSuggestion suggestion) {
    final repo = PlantRepository.instance;

    // Cria uma nova planta com os dados da API
    final plant = Plant(
      id: const Uuid().v4(),
      name: suggestion.name,
      category: 'Ornamental',
      imagePath: suggestion.similarImages.isNotEmpty
          ? suggestion.similarImages.first.url
          : null,
      createdAt: DateTime.now(),
      scientificName: suggestion.details?.scientificName,
      careDescription: suggestion.details?.description?.value,
      watering: suggestion.details?.watering?.display,
      sunlight: suggestion.details?.sunlight?.join(', '),
    );

    // Adiciona ao repositório
    repo.addPlant(plant);

    // Exibe mensagem de sucesso
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${plant.name} foi adicionada às suas plantas!'),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );

    // Volta para a tela inicial
    Navigator.of(context).popUntil((route) => route.isFirst);
  }
}
