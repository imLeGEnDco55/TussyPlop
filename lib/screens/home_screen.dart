import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/embedding_service.dart';
import '../services/palette_storage.dart';
import '../widgets/card_hand.dart';
import '../widgets/tcg_card.dart';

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
  ColorFormat _colorFormat = ColorFormat.hex;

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
    _loadFormat();
    _initModel();
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _loadFormat() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('color_format') ?? 'hex';
    setState(() {
      _colorFormat = ColorFormat.values.firstWhere(
        (f) => f.name == saved,
        orElse: () => ColorFormat.hex,
      );
    });
  }

  Future<void> _setFormat(ColorFormat fmt) async {
    setState(() => _colorFormat = fmt);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('color_format', fmt.name);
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
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: Row(
        children: [
          // Logo + title
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '🎨 TussyPlop',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                  ),
                ),
                Text(
                  'AI Palette Deck',
                  style: TextStyle(
                    fontSize: 10,
                    color: Color(0xFF555555),
                    letterSpacing: 1.5,
                  ),
                ),
              ],
            ),
          ),
          // Format toggle
          _buildFormatToggle(),
          const SizedBox(width: 8),
          // Tabs
          _buildTabButton('⚡', 0),
          const SizedBox(width: 4),
          _buildTabButton('💾 ${_saved.length}', 1),
        ],
      ),
    );
  }

  Widget _buildFormatToggle() {
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: const Color(0xFF161616),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFF252525)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: ColorFormat.values.map((fmt) {
          final selected = _colorFormat == fmt;
          return GestureDetector(
            onTap: () => _setFormat(fmt),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: selected ? const Color(0xFF2A2A2A) : Colors.transparent,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: selected
                      ? const Color(0xFF383838)
                      : Colors.transparent,
                ),
              ),
              child: Text(
                fmt.name.toUpperCase(),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  color: selected
                      ? const Color(0xFFEEEEEE)
                      : const Color(0xFF555555),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildTabButton(String label, int index) {
    final selected = _tabIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _tabIndex = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
            fontSize: 11,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            color: selected ? const Color(0xFF111111) : const Color(0xFF888888),
          ),
        ),
      ),
    );
  }

  Widget _buildEditorTab() {
    return Column(
      children: [
        // Input area (compact)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: _buildInputRow(),
        ),
        const SizedBox(height: 8),
        // Suggestion chips
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _buildSuggestionChips(),
        ),

        // Card hand (takes remaining space)
        Expanded(
          child: _isGenerating
              ? const Center(child: CircularProgressIndicator())
              : _results.isNotEmpty
              ? Column(
                  children: [
                    const SizedBox(height: 8),
                    // Palette title + save + size selector
                    _buildPaletteHeader(),
                    // The hand of cards
                    Expanded(
                      child: Center(
                        child: CardHand(colors: _results, format: _colorFormat),
                      ),
                    ),
                    // Hint
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        'tap para copiar · long-press para expandir',
                        style: TextStyle(
                          fontSize: 9,
                          color: Colors.grey[700],
                          letterSpacing: 1.5,
                        ),
                      ),
                    ),
                  ],
                )
              : Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '🃏',
                        style: TextStyle(fontSize: 48, color: Colors.grey[800]),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Describe un mood para\ngenerar tu mano de colores',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: Colors.grey[700]),
                      ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildInputRow() {
    return Row(
      children: [
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF1A1A1A),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF2A2A2A)),
            ),
            child: TextField(
              controller: _controller,
              focusNode: _focusNode,
              decoration: InputDecoration(
                hintText: 'Mood, escena, sentimiento...',
                hintStyle: TextStyle(color: Colors.grey[700], fontSize: 13),
                prefixIcon: const Icon(Icons.auto_awesome, size: 18),
                suffixIcon: _controller.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 16),
                        onPressed: () {
                          _controller.clear();
                          setState(() {});
                        },
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 12,
                ),
              ),
              style: const TextStyle(fontSize: 13),
              onSubmitted: (_) => _generate(),
              onChanged: (_) => setState(() {}),
            ),
          ),
        ),
        const SizedBox(width: 8),
        // Generate button
        GestureDetector(
          onTap: _controller.text.trim().isNotEmpty ? _generate : null,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: _controller.text.trim().isNotEmpty
                  ? const LinearGradient(
                      colors: [Color(0xFF6EE7B7), Color(0xFF3A86FF)],
                    )
                  : null,
              color: _controller.text.trim().isEmpty
                  ? const Color(0xFF1E1E1E)
                  : null,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.auto_fix_high,
              size: 20,
              color: _controller.text.trim().isNotEmpty
                  ? const Color(0xFF111111)
                  : const Color(0xFF555555),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSuggestionChips() {
    return SizedBox(
      height: 30,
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
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFF1A1A1A),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF2A2A2A)),
              ),
              child: Text(
                _suggestions[i],
                style: const TextStyle(fontSize: 11, color: Color(0xFF777777)),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPaletteHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
      child: Row(
        children: [
          // Palette title
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _controller.text.trim(),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.3,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${_results.length} cartas',
                  style: TextStyle(fontSize: 10, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
          // Size selector
          _buildSizeSelector(),
          const SizedBox(width: 8),
          // Save button
          if (_results.isNotEmpty)
            GestureDetector(
              onTap: _savePalette,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E1E1E),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFF333333)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.save_alt,
                      size: 14,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Guardar',
                      style: TextStyle(
                        fontSize: 11,
                        color: Theme.of(context).colorScheme.primary,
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

  Widget _buildSizeSelector() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final size in [3, 5, 8])
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: GestureDetector(
              onTap: () {
                setState(() => _paletteSize = size);
                if (_controller.text.trim().isNotEmpty) _generate();
              },
              child: Container(
                width: 26,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _paletteSize == size
                      ? Theme.of(context).colorScheme.primary
                      : const Color(0xFF242424),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '$size',
                  style: TextStyle(
                    fontSize: 10,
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('💾', style: TextStyle(fontSize: 40, color: Colors.grey[800])),
            const SizedBox(height: 12),
            Text(
              'No hay paletas guardadas aún',
              style: TextStyle(fontSize: 14, color: Colors.grey[700]),
            ),
          ],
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
