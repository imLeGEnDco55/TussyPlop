import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/embedding_service.dart';
import '../services/palette_storage.dart';
import '../widgets/color_swatch_card.dart';
import '../widgets/palette_strip.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  final _service = EmbeddingService();
  final _controller = TextEditingController();
  final _focusNode = FocusNode();

  List<ScoredColor> _results = [];
  List<SavedPalette> _saved = [];
  bool _isGenerating = false;
  String _initStatus = 'Iniciando...';
  double _initProgress = 0.0;
  int _tabIndex = 0; // 0=editor, 1=saved
  int _paletteSize = 5;

  late AnimationController _pulseController;

  static const _suggestions = [
    '🌅 atardecer tropical',
    '🌊 oceano profundo',
    '🌲 bosque lluvioso',
    '🌸 jardín japonés',
    '🔥 volcán en erupción',
    '❄️ invierno nórdico',
    '🌃 cyberpunk nocturno',
    '☕ café cozy',
    '🎪 festival de verano',
    '🌙 noche de luna llena',
    '🍓 helado de fresa',
    '🏖️ paraíso caribeño',
  ];

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);
    _loadSaved();
    _initModel();
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _loadSaved() async {
    final saved = await PaletteStorage.load();
    setState(() => _saved = saved);
  }

  Future<void> _initModel() async {
    try {
      await _service.initialize(
        onProgress: (status, progress) {
          if (mounted) {
            setState(() {
              _initStatus = status;
              _initProgress = progress;
            });
          }
        },
      );
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) {
        setState(() => _initStatus = 'Error: $e');
      }
    }
  }

  Future<void> _generate() async {
    final text = _controller.text.trim();
    if (text.isEmpty || !_service.isReady) return;

    setState(() => _isGenerating = true);
    _focusNode.unfocus();

    // Run in microtask to let UI update
    await Future.delayed(const Duration(milliseconds: 50));

    final results = _service.findPalette(text, topK: _paletteSize);

    setState(() {
      _results = results;
      _isGenerating = false;
    });
  }

  Future<void> _savePalette() async {
    if (_results.isEmpty) return;
    final palette = SavedPalette(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      query: _controller.text.trim(),
      hexColors: _results.map((r) => r.color.hex).toList(),
      colorNames: _results.map((r) => r.color.name).toList(),
      date: _formatDate(DateTime.now()),
    );
    final updated = [palette, ..._saved].take(20).toList();
    setState(() => _saved = updated);
    await PaletteStorage.save(updated);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Paleta guardada ✓'),
          backgroundColor: Theme.of(context).colorScheme.primary,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
  }

  Future<void> _deleteSaved(String id) async {
    final updated = _saved.where((p) => p.id != id).toList();
    setState(() => _saved = updated);
    await PaletteStorage.save(updated);
  }

  void _loadPalette(SavedPalette palette) {
    _controller.text = palette.query;
    setState(() => _tabIndex = 0);
    _generate();
  }

  String _formatDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: !_service.isReady ? _buildLoadingView() : _buildMainView(),
      ),
    );
  }

  Widget _buildLoadingView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FadeTransition(
              opacity: Tween(begin: 0.4, end: 1.0).animate(_pulseController),
              child: const Text('🎨', style: TextStyle(fontSize: 64)),
            ),
            const SizedBox(height: 24),
            const Text(
              'TussyPlop',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                letterSpacing: -1,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'AI Color Palette Generator',
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            ),
            const SizedBox(height: 32),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: _initProgress > 0 ? _initProgress : null,
                minHeight: 6,
                backgroundColor: const Color(0xFF2A2A2A),
                valueColor: AlwaysStoppedAnimation(
                  Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _initStatus,
              style: TextStyle(fontSize: 12, color: Colors.grey[500]),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMainView() {
    return Column(
      children: [
        _buildHeader(),
        Expanded(child: _tabIndex == 0 ? _buildEditorTab() : _buildSavedTab()),
      ],
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '🎨 TussyPlop',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                  ),
                ),
                Text(
                  'On-Device AI Color Palette',
                  style: TextStyle(fontSize: 12, color: Color(0xFF666666)),
                ),
              ],
            ),
          ),
          _buildTabButton('Editor', 0),
          const SizedBox(width: 6),
          _buildTabButton('Guardadas (${_saved.length})', 1),
        ],
      ),
    );
  }

  Widget _buildTabButton(String label, int index) {
    final selected = _tabIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _tabIndex = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? Theme.of(context).colorScheme.primary
              : const Color(0xFF1E1E1E),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFF2A2A2A)),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            color: selected ? const Color(0xFF111111) : const Color(0xFF888888),
          ),
        ),
      ),
    );
  }

  Widget _buildEditorTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Input area
        _buildInputCard(),
        const SizedBox(height: 12),
        // Suggestion chips
        _buildSuggestionChips(),
        const SizedBox(height: 16),
        // Results
        if (_isGenerating)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(40),
              child: CircularProgressIndicator(),
            ),
          )
        else if (_results.isNotEmpty) ...[
          // Palette strip
          PaletteStrip(colors: _results),
          const SizedBox(height: 16),
          // Palette size selector
          _buildSizeSelector(),
          const SizedBox(height: 16),
          // Individual color cards
          ..._results.map(
            (r) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ColorSwatchCard(
                scored: r,
                onCopy: (text) {
                  Clipboard.setData(ClipboardData(text: text));
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Copiado: $text'),
                      duration: const Duration(seconds: 1),
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildInputCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _controller,
              focusNode: _focusNode,
              decoration: InputDecoration(
                hintText: 'Describe un mood, escena o sentimiento...',
                hintStyle: TextStyle(color: Colors.grey[700], fontSize: 14),
                prefixIcon: const Icon(Icons.auto_awesome, size: 20),
                suffixIcon: _controller.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _controller.clear();
                          setState(() {});
                        },
                      )
                    : null,
              ),
              style: const TextStyle(fontSize: 14),
              onSubmitted: (_) => _generate(),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _controller.text.trim().isNotEmpty
                        ? _generate
                        : null,
                    icon: const Icon(Icons.palette, size: 18),
                    label: const Text('Generar Paleta'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                if (_results.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  FilledButton.tonal(
                    onPressed: _savePalette,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 16,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Guardar'),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestionChips() {
    return SizedBox(
      height: 34,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _suggestions.length,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (context, i) {
          return GestureDetector(
            onTap: () {
              _controller.text = _suggestions[i]
                  .replaceAll(RegExp(r'[^\w\sáéíóúñü]'), '')
                  .trim();
              setState(() {});
              _generate();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF1E1E1E),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFF333333)),
              ),
              child: Text(
                _suggestions[i],
                style: const TextStyle(fontSize: 12, color: Color(0xFF888888)),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSizeSelector() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Colores: ',
          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
        ),
        for (final size in [3, 5, 8])
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: GestureDetector(
              onTap: () {
                setState(() => _paletteSize = size);
                if (_controller.text.trim().isNotEmpty) _generate();
              },
              child: Container(
                width: 32,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _paletteSize == size
                      ? Theme.of(context).colorScheme.primary
                      : const Color(0xFF242424),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFF333333)),
                ),
                child: Text(
                  '$size',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: _paletteSize == size
                        ? FontWeight.w700
                        : FontWeight.w400,
                    color: _paletteSize == size
                        ? const Color(0xFF111111)
                        : const Color(0xFF888888),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildSavedTab() {
    if (_saved.isEmpty) {
      return Center(
        child: Text(
          'No hay paletas guardadas aún.',
          style: TextStyle(fontSize: 14, color: Colors.grey[700]),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _saved.length,
      itemBuilder: (context, i) {
        final p = _saved[i];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '"${p.query}"',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      p.date,
                      style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    height: 40,
                    child: Row(
                      children: p.hexColors.map((hex) {
                        return Expanded(
                          child: Container(
                            color: Color(
                              int.parse(
                                'FF${hex.replaceFirst('#', '')}',
                                radix: 16,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 6,
                        children: p.hexColors.map((hex) {
                          return Text(
                            hex.toUpperCase(),
                            style: TextStyle(
                              fontSize: 10,
                              fontFamily: 'Consolas',
                              color: Colors.grey[600],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => _loadPalette(p),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF242424),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xFF333333)),
                        ),
                        child: Text(
                          'Cargar',
                          style: TextStyle(
                            fontSize: 11,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    GestureDetector(
                      onTap: () => _deleteSaved(p.id),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF242424),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xFF333333)),
                        ),
                        child: const Text(
                          '✕',
                          style: TextStyle(
                            fontSize: 11,
                            color: Color(0xFFF87171),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
