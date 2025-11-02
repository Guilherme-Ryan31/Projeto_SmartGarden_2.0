import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/plant.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Referência à coleção de plantas do usuário atual
  CollectionReference<Map<String, dynamic>>? get _plantsCollection {
    final user = _auth.currentUser;
    if (user == null) return null;
    return _firestore.collection('users').doc(user.uid).collection('plants');
  }

  // Referência à coleção de favoritos do usuário atual
  CollectionReference<Map<String, dynamic>>? get _favoritesCollection {
    final user = _auth.currentUser;
    if (user == null) return null;
    return _firestore.collection('users').doc(user.uid).collection('favorites');
  }

  // Referência à coleção de recentes do usuário atual
  CollectionReference<Map<String, dynamic>>? get _recentsCollection {
    final user = _auth.currentUser;
    if (user == null) return null;
    return _firestore.collection('users').doc(user.uid).collection('recents');
  }

  // ============ PLANTAS ============

  // Adicionar planta
  Future<void> addPlant(Plant plant) async {
    try {
      final collection = _plantsCollection;
      if (collection == null) throw Exception('Usuário não autenticado');

      await collection.doc(plant.id).set(plant.toJson());
      print('✅ Planta adicionada ao Firestore: ${plant.name}');
    } catch (e) {
      print('❌ Erro ao adicionar planta: $e');
      throw Exception('Erro ao adicionar planta');
    }
  }

  // Atualizar planta
  Future<void> updatePlant(Plant plant) async {
    try {
      final collection = _plantsCollection;
      if (collection == null) throw Exception('Usuário não autenticado');

      await collection.doc(plant.id).update(plant.toJson());
      print('✅ Planta atualizada no Firestore: ${plant.name}');
    } catch (e) {
      print('❌ Erro ao atualizar planta: $e');
      throw Exception('Erro ao atualizar planta');
    }
  }

  // Remover planta
  Future<void> removePlant(String plantId) async {
    try {
      final collection = _plantsCollection;
      if (collection == null) throw Exception('Usuário não autenticado');

      await collection.doc(plantId).delete();

      // Também remove dos favoritos e recentes
      await removeFavorite(plantId);
      await removeRecent(plantId);

      print('✅ Planta removida do Firestore: $plantId');
    } catch (e) {
      print('❌ Erro ao remover planta: $e');
      throw Exception('Erro ao remover planta');
    }
  }

  // Buscar todas as plantas
  Future<List<Plant>> getAllPlants() async {
    try {
      final collection = _plantsCollection;
      if (collection == null) return [];

      final snapshot = await collection.orderBy('createdAt', descending: true).get();

      return snapshot.docs.map((doc) {
        return Plant.fromJson(doc.data());
      }).toList();
    } catch (e) {
      print('❌ Erro ao buscar plantas: $e');
      return [];
    }
  }

  // Stream de plantas (atualização em tempo real)
  Stream<List<Plant>>? getPlantsStream() {
    final collection = _plantsCollection;
    if (collection == null) return null;

    return collection.orderBy('createdAt', descending: true).snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => Plant.fromJson(doc.data())).toList();
    });
  }

  // ============ FAVORITOS ============

  // Adicionar favorito
  Future<void> addFavorite(String plantId) async {
    try {
      final collection = _favoritesCollection;
      if (collection == null) throw Exception('Usuário não autenticado');

      await collection.doc(plantId).set({
        'plantId': plantId,
        'addedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('❌ Erro ao adicionar favorito: $e');
    }
  }

  // Remover favorito
  Future<void> removeFavorite(String plantId) async {
    try {
      final collection = _favoritesCollection;
      if (collection == null) throw Exception('Usuário não autenticado');

      await collection.doc(plantId).delete();
    } catch (e) {
      print('❌ Erro ao remover favorito: $e');
    }
  }

  // Buscar favoritos
  Future<List<String>> getFavorites() async {
    try {
      final collection = _favoritesCollection;
      if (collection == null) return [];

      final snapshot = await collection.orderBy('addedAt', descending: true).get();
      return snapshot.docs.map((doc) => doc.id).toList();
    } catch (e) {
      print('❌ Erro ao buscar favoritos: $e');
      return [];
    }
  }

  // Stream de favoritos
  Stream<List<String>>? getFavoritesStream() {
    final collection = _favoritesCollection;
    if (collection == null) return null;

    return collection.orderBy('addedAt', descending: true).snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => doc.id).toList();
    });
  }

  // ============ RECENTES ============

  // Marcar como visualizado
  Future<void> markAsViewed(String plantId) async {
    try {
      final collection = _recentsCollection;
      if (collection == null) throw Exception('Usuário não autenticado');

      await collection.doc(plantId).set({
        'plantId': plantId,
        'viewedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('❌ Erro ao marcar como visualizado: $e');
    }
  }

  // Remover dos recentes
  Future<void> removeRecent(String plantId) async {
    try {
      final collection = _recentsCollection;
      if (collection == null) throw Exception('Usuário não autenticado');

      await collection.doc(plantId).delete();
    } catch (e) {
      print('❌ Erro ao remover dos recentes: $e');
    }
  }

  // Buscar recentes
  Future<List<String>> getRecents() async {
    try {
      final collection = _recentsCollection;
      if (collection == null) return [];

      final snapshot = await collection
          .orderBy('viewedAt', descending: true)
          .limit(50)
          .get();

      return snapshot.docs.map((doc) => doc.id).toList();
    } catch (e) {
      print('❌ Erro ao buscar recentes: $e');
      return [];
    }
  }

  // Stream de recentes
  Stream<List<String>>? getRecentsStream() {
    final collection = _recentsCollection;
    if (collection == null) return null;

    return collection
        .orderBy('viewedAt', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => doc.id).toList();
    });
  }
}
