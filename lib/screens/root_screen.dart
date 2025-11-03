import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:image_picker/image_picker.dart';

import 'scan/scan_result_screen.dart';
import 'notifications/notifications_screen.dart';
import 'home/home_screen.dart';
import 'plants/plant_list_screen.dart';
import 'profile/profile_screen.dart';
import '../services/gemini_plant_service.dart';

class RootScreen extends StatefulWidget {
  const RootScreen({super.key});

  @override
  State<RootScreen> createState() => _RootScreenState();
}

class _RootScreenState extends State<RootScreen> with SingleTickerProviderStateMixin {
  int _selectedIndex = 0;
  final ImagePicker _picker = ImagePicker();
  bool _isScanning = false;
  late AnimationController _scanAnimationController;
  late Animation<double> _scanAnimation;

  @override
  void initState() {
    super.initState();
    _scanAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _scanAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _scanAnimationController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _scanAnimationController.dispose();
    super.dispose();
  }

  final List<Widget> _pages = const [
    HomeScreen(),
    PlantScreen(),
    SizedBox.shrink(),
    NotificationsScreen(),
    ProfileScreen(),
  ];

  void _onTap(int index) {
    if (index == 2) {
      _openCameraDirectly();
      return;
    }
    setState(() => _selectedIndex = index);
  }

  Future<void> _openCameraDirectly() async {
    try {
      print('📸 Abrindo câmera DIRETAMENTE...');

      // Abre a câmera IMEDIATAMENTE
      final XFile? image = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
        maxWidth: 1920,
        maxHeight: 1920,
        preferredCameraDevice: CameraDevice.rear,
      );

      if (image != null) {
        print('✅ Foto capturada: ${image.path}');
        _processPlantImage(image);
      } else {
        print('❌ Usuário cancelou a câmera');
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
      }
    }
  }

  Future<void> _processPlantImage(XFile imageFile) async {
    setState(() => _isScanning = true);

    try {
      print('📖 Lendo imagem...');
      final Uint8List imageBytes = await imageFile.readAsBytes();
      print('✅ Imagem lida: ${imageBytes.length} bytes');

      print('🌿 Analisando planta com Gemini...');
      final result = await GeminiPlantService.analyzePlant(imageBytes).timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          print('⏰ Timeout na chamada da API');
          throw Exception('Tempo esgotado. Verifique sua conexão com a internet.');
        },
      );

      if (!mounted) return;

      setState(() => _isScanning = false);

      if (result != null && result.identified) {
        print('✅ Planta identificada: ${result.commonName}');
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ScanResultScreen(
              analysis: result,
              imageBytes: imageBytes,
            ),
          ),
        );
      } else {
        print('❌ Não foi possível identificar');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Não foi possível identificar a planta. Tente tirar outra foto.'),
            backgroundColor: Colors.orange,
            behavior: SnackBarBehavior.floating,
            duration: Duration(seconds: 4),
          ),
        );
      }
    } catch (e, stackTrace) {
      print('❌ ERRO COMPLETO: $e');
      print('📍 Stack trace: $stackTrace');

      if (!mounted) return;

      setState(() => _isScanning = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao identificar planta:\n${e.toString()}'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 6),
          action: SnackBarAction(
            label: 'Tentar novamente',
            textColor: Colors.white,
            onPressed: () => _openCameraDirectly(),
          ),
        ),
      );
    }
  }

  Widget _navIcon(
      {required IconData icon,
      required IconData activeIcon,
      required int index}) {
    final bool isSelected = _selectedIndex == index;
    const Color selectedColor = Color(0xFFEFEBE0);

    return Expanded(
      child: GestureDetector(
        onTap: () => _onTap(index),
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSelected ? activeIcon : icon,
              size: 26,
              color: isSelected ? selectedColor : Colors.white,
            ),
            const SizedBox(height: 8),
            Container(
              width: isSelected ? 40 : 0,
              height: 4,
              decoration: BoxDecoration(
                color: isSelected ? selectedColor : Colors.transparent,
                borderRadius: BorderRadius.circular(2),
              ),
            )
          ],
        ),
      ),
    );
  }
@override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          IndexedStack(index: _selectedIndex, children: _pages),

          // Loading overlay quando está escaneando
          if (_isScanning)
            Container(
              color: Colors.black.withValues(alpha: 0.85),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Animação de scanning
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        // Círculo externo pulsante
                        AnimatedBuilder(
                          animation: _scanAnimation,
                          builder: (context, child) {
                            return Container(
                              width: 120 + (_scanAnimation.value * 20),
                              height: 120 + (_scanAnimation.value * 20),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0xFF4CAF50).withValues(
                                    alpha: 0.3 + (_scanAnimation.value * 0.3),
                                  ),
                                  width: 3,
                                ),
                              ),
                            );
                          },
                        ),
                        // Ícone de planta
                        Container(
                          width: 100,
                          height: 100,
                          decoration: BoxDecoration(
                            color: const Color(0xFF4CAF50).withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            BootstrapIcons.flower1,
                            size: 50,
                            color: Color(0xFF4CAF50),
                          ),
                        ),
                        // Linha de scan animada
                        AnimatedBuilder(
                          animation: _scanAnimation,
                          builder: (context, child) {
                            return Positioned(
                              top: 10 + (_scanAnimation.value * 80),
                              child: Container(
                                width: 100,
                                height: 2,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF4CAF50),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFF4CAF50).withValues(alpha: 0.5),
                                      blurRadius: 10,
                                      spreadRadius: 2,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),
                    // Texto com pontinhos animados
                    AnimatedBuilder(
                      animation: _scanAnimation,
                      builder: (context, child) {
                        int dots = (_scanAnimation.value * 3).floor();
                        String dotsStr = '.' * (dots + 1);
                        return Text(
                          'Identificando planta$dotsStr',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Analisando com IA',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
      

      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF0E520E),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _navIcon(
                  icon: BootstrapIcons.house,
                  activeIcon: BootstrapIcons.house_fill,
                  index: 0,
                ),
                _navIcon(
                  icon: BootstrapIcons.flower1,
                  activeIcon: BootstrapIcons.flower1,
                  index: 1,
                ),
                _navIcon(
                  icon: BootstrapIcons.hr,
                  activeIcon: BootstrapIcons.hr,
                  index: 2,
                ),
                _navIcon(
                  icon: BootstrapIcons.bell,
                  activeIcon: BootstrapIcons.bell_fill,
                  index: 3,
                ),
                _navIcon(
                  icon: BootstrapIcons.person,
                  activeIcon: BootstrapIcons.person_fill,
                  index: 4,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}