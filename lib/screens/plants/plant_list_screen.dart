
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../../models/plant.dart';
import 'plant_detail_screen.dart';
import '../../services/plant_repository.dart';
import '../../services/perenual_api_service.dart';

class PlantScreen extends StatefulWidget {
  const PlantScreen({super.key});

  @override
  State<PlantScreen> createState() => _PlantScreenState();
}

class _PlantScreenState extends State<PlantScreen> {
  int _selectedCategory = 0;
  final ImagePicker _picker = ImagePicker();
  final repo = PlantRepository.instance;

  // Modo de seleção
  bool _isSelectionMode = false;
  final Set<String> _selectedPlantIds = {};

  final List<String> _categories = [
    "Todas",
    "Cactos",
    "Frutíferas",
    "Hortaliças",
    "Ornamental",
    "Suculentas",
  ];

  @override
  void initState() {
    super.initState();
    // Se estiver vazio, popula amostras (opcional)
    if (repo.plantsListenable.value.isEmpty) _initSample();
  }

  void _initSample() {
    // Dados estáticos removidos - plantas agora vêm da API Perenual
  }

  ImageProvider _imageProviderFor(Plant p) {
    final path = p.imagePath;
    if (path == null || path.isEmpty) return const AssetImage('assets/images/orquidea.png');
    if (kIsWeb) {
      if (path.startsWith('http')) return NetworkImage(path);
      return AssetImage(path);
    } else {
      try {
        final f = File(path);
        if (f.existsSync()) return FileImage(f);
      } catch (_) {}
      return AssetImage(path);
    }
  }

  Future<void> _openAddEditDialog({Plant? editing}) async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AddEditPlantDialog(
        picker: _picker,
        categories: _categories.where((c) => c != 'Todas').toList(),
        initial: editing,
      ),
    );
    // garantir rebuild após possível alteração no repo
    setState(() {});
  }

  Future<void> _onSearchPressed() async {
    final listSnapshot = repo.plantsListenable.value;
    final found = await showSearch<Plant?>(
      context: context,
      delegate: PlantSearchDelegate(listSnapshot),
    );
    if (found != null) {
      repo.markViewed(found.id);
      Navigator.push(context, MaterialPageRoute(builder: (_) => PlantDetailScreen(plant: found)));
    }
  }

  void _enterSelectionMode() {
    setState(() {
      _isSelectionMode = true;
      _selectedPlantIds.clear();
    });
  }

  void _exitSelectionMode() {
    setState(() {
      _isSelectionMode = false;
      _selectedPlantIds.clear();
    });
  }

  void _togglePlantSelection(String plantId) {
    setState(() {
      if (_selectedPlantIds.contains(plantId)) {
        _selectedPlantIds.remove(plantId);
      } else {
        _selectedPlantIds.add(plantId);
      }
    });
  }

  Future<void> _deleteSelectedPlants() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Remover ${_selectedPlantIds.length} planta(s)?'),
        content: const Text('Esta ação não pode ser desfeita.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Remover'),
          ),
        ],
      ),
    );

    if (ok == true) {
      for (final id in _selectedPlantIds) {
        repo.removePlant(id);
      }
      _exitSelectionMode();
    }
  }

  void _editSelectedPlant() {
    if (_selectedPlantIds.length != 1) return;
    final plantId = _selectedPlantIds.first;
    final plant = repo.getById(plantId);
    if (plant != null) {
      _openAddEditDialog(editing: plant);
      _exitSelectionMode();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: const Color(0xFF0E520E),
        elevation: 0,
        automaticallyImplyLeading: false,
        toolbarHeight: 80,
        title: _isSelectionMode
            ? Row(
                children: [
                  GestureDetector(
                    onTap: _exitSelectionMode,
                    child: Container(
                      margin: const EdgeInsets.only(right: 12),
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Theme.of(context).colorScheme.surface
                            : const Color(0xFFEFEFE9),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.close,
                        size: 22,
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Theme.of(context).colorScheme.onSurface
                            : const Color(0xFF0E520E),
                      ),
                    ),
                  ),
                  Text(
                    'Selecionar plantas',
                    style: GoogleFonts.montserratAlternates(
                      color: const Color(0xFFFDB94F),
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  const Spacer(),
                  if (_selectedPlantIds.length == 1)
                    Tooltip(
                      message: 'Editar',
                      child: GestureDetector(
                        onTap: _editSelectedPlant,
                        child: Container(
                          margin: const EdgeInsets.only(right: 12),
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Theme.of(context).brightness == Brightness.dark
                                ? Theme.of(context).colorScheme.surface
                                : const Color(0xFFEFEFE9),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            BootstrapIcons.pencil,
                            size: 22,
                            color: Theme.of(context).brightness == Brightness.dark
                                ? Theme.of(context).colorScheme.onSurface
                                : const Color(0xFF0E520E),
                          ),
                        ),
                      ),
                    ),
                  if (_selectedPlantIds.isNotEmpty)
                    Tooltip(
                      message: 'Excluir',
                      child: GestureDetector(
                        onTap: _deleteSelectedPlants,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Theme.of(context).brightness == Brightness.dark
                                ? Theme.of(context).colorScheme.surface
                                : const Color(0xFFEFEFE9),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            BootstrapIcons.trash,
                            size: 22,
                            color: Theme.of(context).brightness == Brightness.dark
                                ? Colors.red.shade300
                                : Colors.red,
                          ),
                        ),
                      ),
                    ),
                ],
              )
            : Row(
                children: [
                  Text(
                    "Minhas Plantas",
                    style: GoogleFonts.montserratAlternates(
                      color: const Color(0xFFFDB94F),
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Spacer(),
                  Tooltip(
                    message: 'Buscar planta',
                    child: GestureDetector(
                      onTap: _onSearchPressed,
                      child: Container(
                        margin: const EdgeInsets.only(right: 12),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? Theme.of(context).colorScheme.surface
                              : const Color(0xFFEFEFE9),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          BootstrapIcons.search,
                          size: 22,
                          color: Theme.of(context).brightness == Brightness.dark
                              ? Theme.of(context).colorScheme.onSurface
                              : const Color(0xFF0E520E),
                        ),
                      ),
                    ),
                  ),
                  Tooltip(
                    message: 'Adicionar planta',
                    child: GestureDetector(
                      onTap: () => _openAddEditDialog(),
                      child: Container(
                        margin: const EdgeInsets.only(right: 12),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? Theme.of(context).colorScheme.surface
                              : const Color(0xFFEFEFE9),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          BootstrapIcons.plus,
                          size: 22,
                          color: Theme.of(context).brightness == Brightness.dark
                              ? Theme.of(context).colorScheme.onSurface
                              : const Color(0xFF0E520E),
                        ),
                      ),
                    ),
                  ),
                  Tooltip(
                    message: 'Menu',
                    child: Theme(
                      data: Theme.of(context).copyWith(
                        splashColor: Colors.transparent,
                        highlightColor: Colors.transparent,
                        hoverColor: Colors.transparent,
                      ),
                      child: PopupMenuButton<String>(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        splashRadius: 0.1,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Theme.of(context).brightness == Brightness.dark
                                ? Theme.of(context).colorScheme.surface
                                : const Color(0xFFEFEFE9),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.more_vert,
                            size: 22,
                            color: Theme.of(context).brightness == Brightness.dark
                                ? Theme.of(context).colorScheme.onSurface
                                : const Color(0xFF0E520E),
                          ),
                        ),
                        onSelected: (value) {
                          if (value == 'select') {
                            _enterSelectionMode();
                          }
                        },
                        itemBuilder: (context) => [
                          const PopupMenuItem(
                            height: 40,
                            value: 'select',
                            child: Row(
                              children: [
                                Icon(BootstrapIcons.check_circle, size: 18),
                                SizedBox(width: 12),
                                Text('Selecionar plantas', style: TextStyle(fontSize: 14)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
      body: ValueListenableBuilder<List<Plant>>(
        valueListenable: repo.plantsListenable,
        builder: (context, plants, _) {
          final filtered = _selectedCategory == 0
              ? plants
              : plants.where((p) => p.category == _categories[_selectedCategory]).toList();

          return Column(
            children: [
              // categorias
              Container(
                color: Colors.transparent,
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: List.generate(_categories.length, (index) {
                      final selected = index == _selectedCategory;
                      return GestureDetector(
                        onTap: () => setState(() => _selectedCategory = index),
                        child: Container(
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 14),
                          decoration: BoxDecoration(
                            color: selected ? const Color(0xFF0E520E).withOpacity(0.12) : Colors.transparent,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            _categories[index],
                            style: TextStyle(
                                color: selected ? const Color(0xFF0E520E) : Colors.grey, fontWeight: FontWeight.w600),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              // lista
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final plant = filtered[index];
                    final isSelected = _selectedPlantIds.contains(plant.id);

                    return Row(
                      children: [
                        // Checkbox animado à esquerda do card
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOutBack,
                          width: _isSelectionMode ? 44 : 0,
                          child: _isSelectionMode
                              ? GestureDetector(
                                  onTap: () => _togglePlantSelection(plant.id),
                                  child: Container(
                                    width: 32,
                                    height: 32,
                                    margin: const EdgeInsets.only(right: 8),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: isSelected
                                            ? const Color(0xFF0E520E)
                                            : Colors.grey.shade400,
                                        width: 2,
                                      ),
                                      color: isSelected
                                          ? const Color(0xFF0E520E)
                                          : Colors.transparent,
                                    ),
                                    child: isSelected
                                        ? const Icon(
                                            Icons.check,
                                            color: Colors.white,
                                            size: 20,
                                          )
                                        : null,
                                  ),
                                )
                              : const SizedBox.shrink(),
                        ),
                        // Card da planta
                        Expanded(
                          child: Card(
                            color: Theme.of(context).colorScheme.surface,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                              leading: CircleAvatar(
                                radius: 26,
                                backgroundImage: _imageProviderFor(plant),
                                backgroundColor: Colors.grey.shade200,
                              ),
                              title: Text(
                                plant.name,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: Theme.of(context).colorScheme.onSurface,
                                ),
                              ),
                              subtitle: Text(
                                'Atualizado há ${_timeAgo(plant.createdAt)}',
                                style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                              ),
                              onTap: () {
                                if (_isSelectionMode) {
                                  _togglePlantSelection(plant.id);
                                } else {
                                  repo.markViewed(plant.id);
                                  Navigator.push(context, MaterialPageRoute(builder: (_) => PlantDetailScreen(plant: plant)));
                                }
                              },
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  String _timeAgo(DateTime dt) {
    final d = DateTime.now().difference(dt);
    if (d.inDays > 0) return '${d.inDays}d';
    if (d.inHours > 0) return '${d.inHours}h';
    if (d.inMinutes > 0) return '${d.inMinutes}m';
    return 'agora';
  }
}

/// SearchDelegate
class PlantSearchDelegate extends SearchDelegate<Plant?> {
  final List<Plant> plants;
  PlantSearchDelegate(this.plants) : super(searchFieldLabel: 'Buscar planta');

  @override
  List<Widget>? buildActions(BuildContext context) {
    return [if (query.isNotEmpty) IconButton(onPressed: () => query = '', icon: const Icon(Icons.clear))];
  }

  @override
  Widget? buildLeading(BuildContext context) => IconButton(onPressed: () => close(context, null), icon: const Icon(Icons.arrow_back));

  @override
  Widget buildResults(BuildContext context) {
    final results = plants.where((p) => p.name.toLowerCase().contains(query.toLowerCase())).toList();
    return ListView.builder(
      itemCount: results.length,
      itemBuilder: (_, i) {
        final p = results[i];
        return ListTile(
          leading: CircleAvatar(backgroundImage: AssetImage(p.imagePath ?? 'assets/images/orquidea.png')),
          title: Text(p.name),
          subtitle: Text(p.category),
          onTap: () => close(context, p),
        );
      },
    );
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    final suggestions = query.isEmpty ? plants.take(6).toList() : plants.where((p) => p.name.toLowerCase().contains(query.toLowerCase())).toList();
    return ListView.builder(
      itemCount: suggestions.length,
      itemBuilder: (_, i) {
        final p = suggestions[i];
        return ListTile(
          leading: CircleAvatar(backgroundImage: AssetImage(p.imagePath ?? 'assets/images/orquidea.png')),
          title: Text(p.name),
          subtitle: Text(p.category),
          onTap: () => close(context, p),
        );
      },
    );
  }
}

/// Dialog Add / Edit que grava diretamente no repo
class AddEditPlantDialog extends StatefulWidget {
  final ImagePicker picker;
  final List<String> categories;
  final Plant? initial;

  const AddEditPlantDialog({super.key, required this.picker, required this.categories, this.initial});

  @override
  State<AddEditPlantDialog> createState() => _AddEditPlantDialogState();
}

class _AddEditPlantDialogState extends State<AddEditPlantDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  String? _category;
  XFile? _picked;
  bool _isPicking = false;
  final repo = PlantRepository.instance;

  // Novos campos para API
  List<PlantSearchResult> _apiResults = [];
  bool _isSearching = false;
  PlantSearchResult? _selectedApiPlant;
  PlantDetails? _plantDetails;
  bool _loadingDetails = false;

  @override
  void initState() {
    super.initState();
    if (widget.initial != null) {
      _nameCtrl.text = widget.initial!.name;
      _category = widget.initial!.category;
    } else {
      _category = widget.categories.isNotEmpty ? widget.categories.first : null;
    }

    // Listener para buscar na API enquanto digita
    _nameCtrl.addListener(_onNameChanged);
  }

  @override
  void dispose() {
    _nameCtrl.removeListener(_onNameChanged);
    _nameCtrl.dispose();
    super.dispose();
  }

  void _onNameChanged() {
    final query = _nameCtrl.text.trim();
    print('📝 Texto digitado: "$query" (length: ${query.length})'); // Debug

    if (query.length >= 3) {
      print('✅ Iniciando busca na API...'); // Debug
      _searchInAPI(query);
    } else {
      print('⏸️ Aguardando mais caracteres...'); // Debug
      setState(() {
        _apiResults = [];
        _selectedApiPlant = null;
        _plantDetails = null;
      });
    }
  }

  Future<void> _searchInAPI(String query) async {
    setState(() => _isSearching = true);
    try {
      final results = await PerenualApiService.searchPlants(query);
      if (mounted) {
        setState(() {
          _apiResults = results.take(5).toList();
          _isSearching = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSearching = false);
      }
    }
  }

  Future<void> _selectApiPlant(PlantSearchResult result) async {
    setState(() {
      _selectedApiPlant = result;
      _loadingDetails = true;
      _apiResults = [];
    });

    try {
      final details = await PerenualApiService.getPlantDetails(result.id);
      if (mounted) {
        setState(() {
          _plantDetails = details;
          _loadingDetails = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loadingDetails = false);
      }
    }
  }

  Future<void> _pickImage() async {
    setState(() => _isPicking = true);
    try {
      final XFile? f = await widget.picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
      if (f != null) setState(() => _picked = f);
    } catch (e) {
      debugPrint('Erro pick image: $e');
    } finally {
      setState(() => _isPicking = false);
    }
  }

  Widget _preview() {
    if (_picked != null) {
      if (kIsWeb) {
        return FutureBuilder<Uint8List>(
          future: _picked!.readAsBytes(),
          builder: (ctx, snap) {
            if (snap.connectionState == ConnectionState.done && snap.hasData) {
              return Image.memory(snap.data!, width: 56, height: 56, fit: BoxFit.cover);
            } else {
              return Container(width: 56, height: 56, color: Colors.grey.shade200);
            }
          },
        );
      } else {
        return Image.file(File(_picked!.path), width: 56, height: 56, fit: BoxFit.cover);
      }
    }

    if (widget.initial?.imagePath != null) {
      final p = widget.initial!.imagePath!;
      if (kIsWeb) {
        if (p.startsWith('http')) return Image.network(p, width: 56, height: 56, fit: BoxFit.cover);
        return Image.asset(p, width: 56, height: 56, fit: BoxFit.cover);
      } else {
        try {
          final f = File(p);
          if (f.existsSync()) return Image.file(f, width: 56, height: 56, fit: BoxFit.cover);
        } catch (_) {}
        return Image.asset(p, width: 56, height: 56, fit: BoxFit.cover);
      }
    }
    return Container(width: 56, height: 56, color: Colors.grey.shade200);
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final id = widget.initial?.id ?? const Uuid().v4();
    final imagePath = _picked?.path ?? widget.initial?.imagePath ?? _plantDetails?.imageUrl;

    // Criar planta com dados da API se disponível
    final plant = Plant(
      id: id,
      name: _nameCtrl.text.trim(),
      category: _category ?? 'Ornamental',
      imagePath: imagePath,
      createdAt: DateTime.now(),
      scientificName: _plantDetails?.scientificName.isNotEmpty == true ? _plantDetails!.scientificName.first : null,
      careDescription: _plantDetails?.getCareDescription(),
      watering: _plantDetails?.watering,
      sunlight: _plantDetails?.sunlight.isNotEmpty == true ? _plantDetails!.sunlight.join(', ') : null,
      apiId: _selectedApiPlant?.id,
    );

    final exists = repo.getById(id) != null;
    if (exists && widget.initial != null) {
      repo.removePlant(widget.initial!.id);
      repo.addPlant(plant);
    } else {
      repo.addPlant(plant);
    }

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 14),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const SizedBox(width: 24),
                Text(widget.initial == null ? 'Cadastrar Planta' : 'Editar Planta', style: const TextStyle(fontWeight: FontWeight.w700)),
                IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
              ]),
              const SizedBox(height: 8),
              TextFormField(
                controller: _nameCtrl,
                decoration: InputDecoration(
                  hintText: 'Nome da Planta',
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                  border: const OutlineInputBorder(),
                  suffixIcon: _isSearching ? const Padding(padding: EdgeInsets.all(12), child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))) : null,
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Preencha o nome' : null,
              ),
              const SizedBox(height: 8),
              // Resultados da API
              if (_apiResults.isNotEmpty) ...[
                Container(
                  constraints: const BoxConstraints(maxHeight: 200),
                  decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300), borderRadius: BorderRadius.circular(8)),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: _apiResults.length,
                    itemBuilder: (context, index) {
                      final result = _apiResults[index];
                      return ListTile(
                        dense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        leading: SizedBox(
                          width: 45,
                          height: 45,
                          child: result.imageUrl != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: Image.network(
                                  result.imageUrl!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) => Container(
                                    color: Colors.grey.shade200,
                                    child: const Icon(Icons.eco, color: Colors.green, size: 24),
                                  ),
                                  loadingBuilder: (context, child, loadingProgress) {
                                    if (loadingProgress == null) return child;
                                    return Container(
                                      color: Colors.grey.shade200,
                                      child: const Center(
                                        child: SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(strokeWidth: 2),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              )
                            : Container(
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade200,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Icon(Icons.eco, color: Colors.green, size: 24),
                              ),
                        ),
                        title: Text(
                          result.commonName,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          result.scientificName.isNotEmpty ? result.scientificName.first : '',
                          style: const TextStyle(fontSize: 11, fontStyle: FontStyle.italic),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onTap: () => _selectApiPlant(result),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),
              ],
              // Informações da planta selecionada
              if (_plantDetails != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.green.shade200)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.check_circle, color: Colors.green, size: 20),
                          const SizedBox(width: 8),
                          const Text('Planta encontrada!', style: TextStyle(fontWeight: FontWeight.bold)),
                          const Spacer(),
                          IconButton(icon: const Icon(Icons.close, size: 18), onPressed: () => setState(() { _selectedApiPlant = null; _plantDetails = null; }), padding: EdgeInsets.zero, constraints: const BoxConstraints()),
                        ],
                      ),
                      if (_plantDetails!.scientificName.isNotEmpty) Text('Nome científico: ${_plantDetails!.scientificName.first}', style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic)),
                      if (_plantDetails!.watering != null) Text('Rega: ${_plantDetails!.watering}', style: const TextStyle(fontSize: 12)),
                      if (_plantDetails!.sunlight.isNotEmpty) Text('Luz: ${_plantDetails!.sunlight.join(", ")}', style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
              if (_loadingDetails) const Padding(padding: EdgeInsets.all(8), child: Center(child: CircularProgressIndicator())),
              const SizedBox(height: 4),
              DropdownButtonFormField<String>(
                initialValue: _category,
                items: widget.categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                onChanged: (v) => setState(() => _category = v),
                decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12), border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              Row(children: [
                ElevatedButton.icon(
                  onPressed: _isPicking ? null : _pickImage,
                  icon: const Icon(Icons.image),
                  label: const Text('Selecionar Imagem'),
                  style: ElevatedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                ),
                const SizedBox(width: 12),
                ClipRRect(borderRadius: BorderRadius.circular(8), child: _preview()),
              ]),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _save,
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFDB94F), foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 14)),
                  child: Text(widget.initial == null ? 'Salvar Planta' : 'Salvar Alterações', style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
