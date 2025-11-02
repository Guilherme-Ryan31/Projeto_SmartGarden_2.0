import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'screens/auth/welcome_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/signup_screen.dart';
import 'screens/root_screen.dart';
import 'services/theme_provider.dart';
import 'services/plant_repository.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(
    ChangeNotifierProvider(
      create: (_) => ThemeProvider(),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Smart Garden',
          theme: ThemeProvider.lightTheme,
          darkTheme: ThemeProvider.darkTheme,
          themeMode: themeProvider.themeMode,
          home: const AuthChecker(),
          routes: {
            '/welcome': (_) => const WelcomeScreen(),
            '/login': (_) => const LoginScreen(),
            '/signup': (_) => const SignupScreen(),
            '/home': (_) => const RootScreen(),
          },
        );
      },
    );
  }
}

// Widget que verifica se o usuário está logado ao iniciar o app
class AuthChecker extends StatefulWidget {
  const AuthChecker({super.key});

  @override
  State<AuthChecker> createState() => _AuthCheckerState();
}

class _AuthCheckerState extends State<AuthChecker> {
  @override
  void initState() {
    super.initState();
    _checkAuthStatus();
  }

  Future<void> _checkAuthStatus() async {
    // Aguarda um pouco para garantir que o Firebase Auth inicializou
    await Future.delayed(const Duration(milliseconds: 500));

    // Verifica se o usuário está logado no Firebase Auth
    final user = FirebaseAuth.instance.currentUser;

    if (mounted) {
      if (user != null) {
        // Usuário logado - carrega dados do Firestore
        await PlantRepository.instance.loadFromFirestore();

        // Subscreve aos streams para atualizações em tempo real
        PlantRepository.instance.subscribeToStreams();

        // Navega para a home
        Navigator.pushReplacementNamed(context, '/home');
      } else {
        // Usuário não logado - vai para tela de boas-vindas
        Navigator.pushReplacementNamed(context, '/welcome');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Mostra um loading enquanto verifica o status de autenticação
    return const Scaffold(
      body: Center(
        child: CircularProgressIndicator(),
      ),
    );
  }
}


