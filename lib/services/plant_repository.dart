// lib/services/plant_repository.dart
import 'dart:collection';
import 'package:flutter/foundation.dart';
import '../models/plant.dart';
import 'firestore_service.dart';

class PlantRepository {
  PlantRepository._internal() {
    _init();
  }

  // singleton
  static final PlantRepository instance = PlantRepository._internal();

  final FirestoreService _firestoreService = FirestoreService();

  // internal storage (cache local)
  final List<Plant> _plants = [];
  final ValueNotifier<List<Plant>> _plantsNotifier = ValueNotifier<List<Plant>>([]);
  ValueListenable<List<Plant>> get plantsListenable => _plantsNotifier;

  // favorites stored as list of ids (most recent first)
  final List<String> _favorites = [];
  final ValueNotifier<List<String>> _favoritesNotifier = ValueNotifier<List<String>>([]);
  ValueListenable<List<String>> get favoritesListenable => _favoritesNotifier;

  // recents stored as list of ids (most recent first)
  final List<String> _recents = [];
  final ValueNotifier<List<String>> _recentsNotifier = ValueNotifier<List<String>>([]);
  ValueListenable<List<String>> get recentsListenable => _recentsNotifier;

  // Inicializa e carrega dados do Firestore
  Future<void> _init() async {
    await loadFromFirestore();
  }

  // Recarregar dados do Firestore
  Future<void> loadFromFirestore() async {
    try {
      // Carrega plantas
      final plants = await _firestoreService.getAllPlants();
      _plants.clear();
      _plants.addAll(plants);
      _plantsNotifier.value = List.unmodifiable(_plants);

      // Carrega favoritos
      final favorites = await _firestoreService.getFavorites();
      _favorites.clear();
      _favorites.addAll(favorites);
      _favoritesNotifier.value = List.unmodifiable(_favorites);

      // Carrega recentes
      final recents = await _firestoreService.getRecents();
      _recents.clear();
      _recents.addAll(recents);
      _recentsNotifier.value = List.unmodifiable(_recents);

      debugPrint('✅ Dados carregados do Firestore: ${_plants.length} plantas');
    } catch (e) {
      debugPrint('❌ Erro ao carregar dados do Firestore: $e');
    }
  }

  // Subscrever aos streams do Firestore para atualizações em tempo real
  void subscribeToStreams() {
    // Stream de plantas
    _firestoreService.getPlantsStream()?.listen((plants) {
      _plants.clear();
      _plants.addAll(plants);
      _plantsNotifier.value = List.unmodifiable(_plants);
    });

    // Stream de favoritos
    _firestoreService.getFavoritesStream()?.listen((favorites) {
      _favorites.clear();
      _favorites.addAll(favorites);
      _favoritesNotifier.value = List.unmodifiable(_favorites);
    });

    // Stream de recentes
    _firestoreService.getRecentsStream()?.listen((recents) {
      _recents.clear();
      _recents.addAll(recents);
      _recentsNotifier.value = List.unmodifiable(_recents);
    });
  }


  // read-only view
  UnmodifiableListView<Plant> get plants => UnmodifiableListView(_plants);

  // safe getter by id
  Plant? getById(String id) {
    try {
      return _plants.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  // add
  void addPlant(Plant p) {
    // Adiciona localmente
    _plants.insert(0, p);
    _plantsNotifier.value = List.unmodifiable(_plants);

    // Salva no Firestore
    _firestoreService.addPlant(p).catchError((e) {
      debugPrint('Erro ao salvar planta no Firestore: $e');
    });
  }

  // update (replace existing by id)
  void updatePlant(Plant p) {
    final i = _plants.indexWhere((x) => x.id == p.id);
    if (i >= 0) {
      _plants[i] = p;
      _plantsNotifier.value = List.unmodifiable(_plants);

      // Atualiza no Firestore
      _firestoreService.updatePlant(p).catchError((e) {
        debugPrint('Erro ao atualizar planta no Firestore: $e');
      });
    }
  }

  // remove
  void removePlant(String id) {
    _plants.removeWhere((p) => p.id == id);
    _plantsNotifier.value = List.unmodifiable(_plants);

    // Remove dos favoritos e recentes localmente
    _favorites.removeWhere((fid) => fid == id);
    _favoritesNotifier.value = List.unmodifiable(_favorites);

    _recents.removeWhere((rid) => rid == id);
    _recentsNotifier.value = List.unmodifiable(_recents);

    // Remove do Firestore
    _firestoreService.removePlant(id).catchError((e) {
      debugPrint('Erro ao remover planta do Firestore: $e');
    });
  }

  // favorites: toggle
  void toggleFavorite(String id) {
    if (_favorites.contains(id)) {
      _favorites.remove(id);
      _firestoreService.removeFavorite(id);
    } else {
      _favorites.insert(0, id);
      _firestoreService.addFavorite(id);
    }
    _favoritesNotifier.value = List.unmodifiable(_favorites);
  }

  bool isFavorite(String id) => _favorites.contains(id);

  // mark viewed (recents)
  void markViewed(String id) {
    _recents.remove(id);
    _recents.insert(0, id);
    if (_recents.length > 50) _recents.removeRange(50, _recents.length);
    _recentsNotifier.value = List.unmodifiable(_recents);

    // Marca no Firestore
    _firestoreService.markAsViewed(id);
  }

  List<String> getCategoriesOrdered({bool includeAll = true}) {
    const base = <String>['Cactos', 'Frutíferas', 'Hortaliças', 'Ornamental', 'Suculentas'];

    final detected = _plants.map((p) => p.category).where((c) => c.isNotEmpty).toSet().toList();

    final extras = detected.where((c) => !base.contains(c)).toList();

    final result = <String>[];
    if (includeAll) result.add('Todas');

    result.addAll(base);

    result.addAll(extras);

    return result;
  }
}
