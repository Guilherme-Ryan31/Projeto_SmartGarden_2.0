import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:bootstrap_icons/bootstrap_icons.dart';
import '../../services/gemini_plant_service.dart';
import 'scan_result_screen.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final ImagePicker _picker = ImagePicker();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // Abre a câmera IMEDIATAMENTE quando a tela carrega
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _takePicture();
    });
  }

  Future<void> _takePicture() async {
    try {
      print('📸 Abrindo câmera nativa do Android...');

      final XFile? image = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
        maxWidth: 1920,
        maxHeight: 1920,
        preferredCameraDevice: CameraDevice.rear,
      );

      if (image != null) {
        print('✅ Foto capturada: ${image.path}');
        await _processImage(image);
      } else {
        print('❌ Usuário cancelou a câmera');
        // Se cancelou, volta para a tela anterior
        if (mounted) Navigator.pop(context);
      }
    } catch (e) {
      print('❌ Erro ao abrir câmera: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao acessar câmera: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
        Navigator.pop(context);
      }
    }
  }

  Future<void> _processImage(XFile imageFile) async {
    if (!mounted) return;

    setState(() => _isLoading = true);

    try {
      print('📖 Lendo bytes da imagem...');
      final Uint8List imageBytes = await imageFile.readAsBytes();
      print('✅ Imagem carregada: ${imageBytes.length} bytes');

      print('🌿 Enviando para Gemini API...');
      final result = await GeminiPlantService.analyzePlant(imageBytes);

      if (!mounted) return;

      setState(() => _isLoading = false);

      if (result != null && result.identified) {
        print('✅ Planta identificada: ${result.commonName}');
        // Navega para a tela de resultado
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => ScanResultScreen(
              analysis: result,
              imageBytes: imageBytes,
            ),
          ),
        );
      } else {
        print('❌ Planta não identificada');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Não foi possível identificar a planta. Tente outra foto.'),
              backgroundColor: Colors.orange,
              behavior: SnackBarBehavior.floating,
            ),
          );
          Navigator.pop(context);
        }
      }
    } catch (e, stackTrace) {
      print('❌ ERRO ao processar imagem: $e');
      print('Stack trace: $stackTrace');

      if (!mounted) return;

      setState(() => _isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao identificar planta: $e'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 5),
        ),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0E520E),
      body: Center(
        child: _isLoading
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 4,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    "Identificando planta...",
                    style: GoogleFonts.montserratAlternates(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    "Aguarde alguns segundos",
                    style: GoogleFonts.workSans(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 32),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Text(
                      "Estamos analisando a imagem com IA para identificar a espécie da planta",
                      textAlign: TextAlign.center,
                      style: GoogleFonts.workSans(
                        color: Colors.white.withValues(alpha: 0.6),
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    BootstrapIcons.camera_fill,
                    size: 80,
                    color: Colors.white,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    "Aguarde...",
                    style: GoogleFonts.montserratAlternates(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
