import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/plant_id_service.dart';

// --- A Tela Principal de Scan ---
class ScanScreen extends StatefulWidget {
  final List<CameraDescription> cameras;
  const ScanScreen({super.key, required this.cameras});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  late CameraController _cameraController;
  late Future<void> _initializeControllerFuture;
  final PlantIdService _apiService = PlantIdService();
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    // Inicializa a câmera traseira
    _cameraController = CameraController(widget.cameras[0], ResolutionPreset.high);
    _initializeControllerFuture = _cameraController.initialize();
  }

  @override
  void dispose() {
    _cameraController.dispose();
    super.dispose();
  }

  Future<void> _processImage(String imagePath) async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await _apiService.identifyPlant(imagePath);

      if (!mounted) return;

      setState(() => _isLoading = false);
      _showResultSheet(result);
    } on PlantIdException catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = e.message;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = 'Erro inesperado: $e';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Erro ao identificar a planta: $e"),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _takePicture() async {
    try {
      await _initializeControllerFuture;
      final image = await _cameraController.takePicture();
      _processImage(image.path);
    } catch (e) {
      // Tratar erro de câmera aqui
    }
  }

  Future<void> _pickFromGallery() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      _processImage(pickedFile.path);
    }
  }
  
  void _showResultSheet(PlantIdentificationResult result) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        builder: (_, controller) => PlantResultSheet(
          scrollController: controller,
          plantResult: result,
        ),
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: Stack(
        children: [
          // Background com gradiente e ícone
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0xFF0E520E),
                  const Color(0xFF0E520E).withOpacity(0.8),
                ],
              ),
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.local_florist,
                    size: 120,
                    color: Colors.white.withOpacity(0.3),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    "Identifique sua planta",
                    style: GoogleFonts.montserratAlternates(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 48),
                    child: Text(
                      "Selecione uma foto da galeria para identificar",
                      textAlign: TextAlign.center,
                      style: GoogleFonts.workSans(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Overlay UI
          _buildOverlayUI(),

          // Indicador de Carregamento
          if (_isLoading)
            Container(
              color: Colors.black.withOpacity(0.7),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CircularProgressIndicator(
                      color: Color(0xFFFDB94F),
                      strokeWidth: 4,
                    ),
                    const SizedBox(height: 24),
                    Text(
                      "Identificando planta...",
                      style: GoogleFonts.montserratAlternates(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Isso pode levar alguns segundos",
                      style: GoogleFonts.workSans(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildOverlayUI() {
    return SafeArea(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Icon(Icons.flash_on, color: Colors.white),
                 Text("Identifique a planta", style: GoogleFonts.montserratAlternates(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white, size: 30),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          // Footer
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                IconButton(
                  icon: const Icon(Icons.photo_library, color: Colors.white, size: 30),
                  onPressed: _pickFromGallery,
                ),
                GestureDetector(
                  onTap: _takePicture,
                  child: Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      border: Border.all(color: Colors.grey, width: 4),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.flip_camera_ios, color: Colors.white, size: 30),
                  onPressed: () {
                    // Lógica para trocar de câmera
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}


// --- Widget para o Bottom Sheet de Resultados ---
class PlantResultSheet extends StatelessWidget {
  final ScrollController scrollController;
  final PlantIdentificationResult plantResult;

  const PlantResultSheet({
    super.key,
    required this.scrollController,
    required this.plantResult,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: ListView(
        controller: scrollController,
        padding: const EdgeInsets.all(20.0),
        children: [
          // Indicador de "puxar"
          Center(
            child: Container(
              width: 40,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Header do Resultado
          ListTile(
            leading: const CircleAvatar(
              backgroundColor: Colors.green,
              child: Icon(Icons.check, color: Colors.white),
            ),
            title: Text(
              "Planta identificada com sucesso!",
              style: GoogleFonts.montserratAlternates(
                color: Colors.green,
                fontWeight: FontWeight.bold,
              ),
            ),
            subtitle: Text(
              "Confiança: ${plantResult.confidencePercent}",
              style: GoogleFonts.workSans(
                color: Colors.grey,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Nome da Planta
          Text(
            plantResult.displayName,
            style: GoogleFonts.montserratAlternates(
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),

          if (plantResult.commonName != null && plantResult.commonName != plantResult.scientificName)
            Text(
              plantResult.scientificName,
              style: GoogleFonts.workSans(
                fontSize: 16,
                color: Colors.grey,
                fontStyle: FontStyle.italic,
              ),
            ),

          if (plantResult.family != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.category, size: 16, color: Colors.grey),
                const SizedBox(width: 4),
                Text(
                  'Família: ${plantResult.family}',
                  style: GoogleFonts.workSans(
                    fontSize: 14,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: 24),

          // Descrição
          Text(
            "Descrição",
            style: GoogleFonts.montserratAlternates(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            plantResult.shortDescription,
            style: GoogleFonts.workSans(color: Colors.grey),
          ),

          if (plantResult.url != null) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () {
                // Abrir URL em navegador
              },
              icon: const Icon(Icons.open_in_new),
              label: Text(
                'Mais informações',
                style: GoogleFonts.workSans(),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF0E520E),
                side: const BorderSide(color: Color(0xFF0E520E)),
              ),
            ),
          ],

          const SizedBox(height: 24),

          // Botão de adicionar à coleção
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(context);
                // TODO: Adicionar planta à coleção
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Funcionalidade em desenvolvimento'),
                    backgroundColor: Colors.orange,
                  ),
                );
              },
              icon: const Icon(Icons.add),
              label: Text(
                'Adicionar à minha coleção',
                style: GoogleFonts.montserratAlternates(
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0E520E),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}