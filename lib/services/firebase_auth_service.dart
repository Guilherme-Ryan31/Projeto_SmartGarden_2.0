import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';

class FirebaseAuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Pega o usuário atualmente logado
  User? get currentUser => _auth.currentUser;

  // Stream de mudanças de autenticação
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Verifica se está logado
  bool get isLoggedIn => _auth.currentUser != null;

  // Cadastrar novo usuário com email e senha
  Future<UserModel?> signUpWithEmailPassword({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      // Criar usuário no Firebase Auth
      final UserCredential credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (credential.user == null) return null;

      // Atualizar displayName
      await credential.user!.updateDisplayName(name);

      // Criar modelo de usuário
      final user = UserModel(
        uid: credential.user!.uid,
        name: name,
        email: email,
        photoUrl: null,
      );

      // Salvar dados do usuário no Firestore
      await _firestore.collection('users').doc(credential.user!.uid).set(user.toMap());

      return user;
    } on FirebaseAuthException catch (e) {
      print('Erro ao cadastrar: ${e.code} - ${e.message}');
      throw _handleAuthException(e);
    } catch (e) {
      print('Erro inesperado ao cadastrar: $e');
      throw Exception('Erro ao cadastrar usuário');
    }
  }

  // Login com email e senha
  Future<UserModel?> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    try {
      final UserCredential credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (credential.user == null) return null;

      // Buscar dados do usuário no Firestore
      final doc = await _firestore.collection('users').doc(credential.user!.uid).get();

      if (!doc.exists) {
        // Se não existir, criar com dados básicos
        final user = UserModel(
          uid: credential.user!.uid,
          name: credential.user!.displayName ?? 'Usuário',
          email: email,
          photoUrl: credential.user!.photoURL,
        );
        await _firestore.collection('users').doc(credential.user!.uid).set(user.toMap());
        return user;
      }

      return UserModel.fromMap(doc.data()!);
    } on FirebaseAuthException catch (e) {
      print('Erro ao fazer login: ${e.code} - ${e.message}');
      throw _handleAuthException(e);
    } catch (e) {
      print('Erro inesperado ao fazer login: $e');
      throw Exception('Erro ao fazer login');
    }
  }

  // Buscar dados do usuário atual
  Future<UserModel?> getUserData() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return null;

      final doc = await _firestore.collection('users').doc(user.uid).get();
      if (!doc.exists) return null;

      return UserModel.fromMap(doc.data()!);
    } catch (e) {
      print('Erro ao buscar dados do usuário: $e');
      return null;
    }
  }

  // Atualizar dados do usuário
  Future<void> updateUserData(UserModel userModel) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('Usuário não autenticado');

      await _firestore.collection('users').doc(user.uid).update(userModel.toMap());
    } catch (e) {
      print('Erro ao atualizar dados do usuário: $e');
      throw Exception('Erro ao atualizar dados do usuário');
    }
  }

  // Logout
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // Traduzir exceções do Firebase para mensagens amigáveis
  String _handleAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'Usuário não encontrado. Por favor, faça o cadastro primeiro.';
      case 'wrong-password':
        return 'Email ou senha incorretos.';
      case 'email-already-in-use':
        return 'Este email já está em uso. Tente fazer login.';
      case 'invalid-email':
        return 'Email inválido.';
      case 'weak-password':
        return 'A senha deve ter pelo menos 6 caracteres.';
      case 'operation-not-allowed':
        return 'Operação não permitida. Entre em contato com o suporte.';
      case 'invalid-credential':
        return 'Email ou senha incorretos.';
      case 'too-many-requests':
        return 'Muitas tentativas. Tente novamente mais tarde.';
      default:
        return 'Erro de autenticação: ${e.message}';
    }
  }
}
