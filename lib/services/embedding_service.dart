import 'dart:convert';
import 'dart:math';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_embedder/flutter_embedder.dart';
import '../models/color_entry.dart';

/// Manages EmbeddingGemma model + pre-embedded color library
class EmbeddingService {
  GemmaEmbedder? _embedder;
  List<ColorEntry> _colors = [];
  bool _isReady = false;
  String _status = 'No inicializado';
  double _downloadProgress = 0.0;

  bool get isReady => _isReady;
  String get status => _status;
  double get downloadProgress => _downloadProgress;
  List<ColorEntry> get colors => _colors;

  /// Initialize: download model + pre-compute color embeddings
  Future<void> initialize({
    required void Function(String status, double progress) onProgress,
  }) async {
    try {
      // 1. Load color library from bundled JSON
      _status = 'Cargando librería de colores...';
      onProgress(_status, 0.05);
      await _loadColorLibrary();

      // 2. Download/load GemmaEmbedder from HuggingFace
      _status = 'Descargando modelo EmbeddingGemma...';
      onProgress(_status, 0.1);

      final manager = await ModelManager.withDefaultCacheDir();
      final files = await manager.fromHuggingFace(
        modelId: 'onnx-community/embeddinggemma-300m-ONNX',
        onProgress: (file, received, total) {
          if (total > 0) {
            _downloadProgress = received / total;
            _status =
                'Descargando: ${(received / total * 100).toStringAsFixed(0)}%';
            onProgress(_status, 0.1 + _downloadProgress * 0.5);
          }
        },
        maxConnections: 4,
        resume: true,
      );

      _embedder = GemmaEmbedder.create(
        modelPath: files.modelPath,
        tokenizerPath: files.tokenizerPath,
      );

      // 3. Pre-compute embeddings for all colors
      _status = 'Generando embeddings de colores...';
      onProgress(_status, 0.65);
      await _precomputeColorEmbeddings(onProgress);

      _isReady = true;
      _status = 'Listo ✓';
      onProgress(_status, 1.0);
    } catch (e) {
      _status = 'Error: $e';
      onProgress(_status, 0.0);
      rethrow;
    }
  }

  Future<void> _loadColorLibrary() async {
    final jsonStr = await rootBundle.loadString('assets/color_library.json');
    final List<dynamic> data = json.decode(jsonStr);
    _colors = data
        .map((c) => ColorEntry.fromJson(c as Map<String, dynamic>))
        .toList();
  }

  Future<void> _precomputeColorEmbeddings(
    void Function(String status, double progress) onProgress,
  ) async {
    if (_embedder == null) return;

    // Format each color description for embedding
    final texts = _colors.map((c) {
      return GemmaEmbedder.formatDocument(text: '${c.name}, ${c.description}');
    }).toList();

    // Embed in batches of 10 to avoid memory issues on mobile
    const batchSize = 10;
    for (var i = 0; i < texts.length; i += batchSize) {
      final end = min(i + batchSize, texts.length);
      final batch = texts.sublist(i, end);
      final embeddings = _embedder!.embed(texts: batch);

      for (var j = 0; j < embeddings.length; j++) {
        _colors[i + j].embedding = embeddings[j];
      }

      final progress = 0.65 + (i / texts.length) * 0.30;
      _status = 'Embeddings: $end/${texts.length}';
      onProgress(_status, progress);
    }
  }

  /// Embed user text and find top K similar colors
  List<ScoredColor> findPalette(String text, {int topK = 5}) {
    if (!_isReady || _embedder == null) return [];

    final query = GemmaEmbedder.formatQuery(query: text);
    final queryEmbedding = _embedder!.embed(texts: [query]).first;

    // Calculate cosine similarity against all colors
    final scored = <ScoredColor>[];
    for (final color in _colors) {
      if (color.embedding == null) continue;
      final similarity = _cosineSimilarity(queryEmbedding, color.embedding!);
      scored.add(ScoredColor(color: color, score: similarity));
    }

    // Sort descending by score
    scored.sort((a, b) => b.score.compareTo(a.score));
    return scored.take(topK).toList();
  }

  double _cosineSimilarity(List<double> a, List<double> b) {
    if (a.length != b.length) return 0.0;
    var dot = 0.0, normA = 0.0, normB = 0.0;
    for (var i = 0; i < a.length; i++) {
      dot += a[i] * b[i];
      normA += a[i] * a[i];
      normB += b[i] * b[i];
    }
    final denom = sqrt(normA) * sqrt(normB);
    return denom > 0 ? dot / denom : 0.0;
  }
}

class ScoredColor {
  final ColorEntry color;
  final double score;
  ScoredColor({required this.color, required this.score});
}
