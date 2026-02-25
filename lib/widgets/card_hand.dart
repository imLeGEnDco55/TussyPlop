import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/embedding_service.dart';
import 'tcg_card.dart';

/// Fan-layout hand of TCG color cards
class CardHand extends StatefulWidget {
  final List<ScoredColor> colors;
  final ColorFormat format;

  const CardHand({super.key, required this.colors, required this.format});

  @override
  State<CardHand> createState() => _CardHandState();
}

class _CardHandState extends State<CardHand> {
  int? _tappedIndex;
  int? _expandedIndex;

  void _onTap(int index) {
    final color = widget.colors[index].color;
    final code = _getCode(color.hex);
    Clipboard.setData(ClipboardData(text: code));

    setState(() => _tappedIndex = index);
    HapticFeedback.lightImpact();

    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) setState(() => _tappedIndex = null);
    });

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Copiado: $code'),
        duration: const Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _onLongPress(int index) {
    setState(() {
      _expandedIndex = _expandedIndex == index ? null : index;
    });
    HapticFeedback.mediumImpact();
  }

  String _getCode(String hex) {
    final h = hex.replaceFirst('#', '');
    final r = int.parse(h.substring(0, 2), radix: 16);
    final g = int.parse(h.substring(2, 4), radix: 16);
    final b = int.parse(h.substring(4, 6), radix: 16);

    switch (widget.format) {
      case ColorFormat.hex:
        return hex.toUpperCase();
      case ColorFormat.rgb:
        return 'rgb($r, $g, $b)';
      case ColorFormat.hsl:
        final color = Color(int.parse('FF$h', radix: 16));
        final hsl = HSLColor.fromColor(color);
        return 'hsl(${hsl.hue.round()}, ${(hsl.saturation * 100).round()}%, ${(hsl.lightness * 100).round()}%)';
    }
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.colors.length;
    if (n == 0) return const SizedBox.shrink();

    final transforms = _getHandTransforms(n, _expandedIndex);

    return SizedBox(
      height: 280,
      child: Stack(
        alignment: Alignment.bottomCenter,
        clipBehavior: Clip.none,
        children: [
          // Subtle radial glow at bottom
          Positioned(
            bottom: -20,
            child: Container(
              width: 300,
              height: 80,
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [
                    Colors.white.withValues(alpha: 0.03),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          // Cards — build from edges to center so center is on top
          for (final entry in _sortedByZ(transforms))
            Positioned(
              bottom: 20,
              child: GestureDetector(
                onLongPress: () => _onLongPress(entry.index),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOutBack,
                  child: TcgCard(
                    color: widget.colors[entry.index].color,
                    format: widget.format,
                    isCopied: _tappedIndex == entry.index,
                    rotation: entry.rotation,
                    translateX: entry.translateX,
                    translateY: entry.translateY,
                    scale: entry.scale,
                    zIndex: entry.zIndex,
                    onTap: () => _onTap(entry.index),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<_CardTransform> _sortedByZ(List<_CardTransform> transforms) {
    final sorted = List<_CardTransform>.from(transforms);
    sorted.sort((a, b) => a.zIndex.compareTo(b.zIndex));
    return sorted;
  }

  List<_CardTransform> _getHandTransforms(int n, int? expanded) {
    final spread = min(22.0, 110.0 / n);
    final totalArc = spread * (n - 1);
    final yArcDepth = min(18.0, n * 3.0);

    return List.generate(n, (i) {
      final t = n == 1 ? 0.0 : (i / (n - 1)) * 2 - 1; // -1 to 1
      final rot = t * (totalArc / 2);
      final tx = t * (n * 24.0);
      final ty = (t * t) * yArcDepth; // parabolic lift at edges
      final isExpanded = expanded == i;
      final scale = isExpanded ? 1.15 : 1.0;
      final liftY = isExpanded ? -55.0 : 0.0;
      final zIndex = isExpanded ? 100 : i;

      return _CardTransform(
        index: i,
        rotation: rot,
        translateX: tx,
        translateY: ty + liftY,
        scale: scale,
        zIndex: zIndex,
      );
    });
  }
}

class _CardTransform {
  final int index;
  final double rotation;
  final double translateX;
  final double translateY;
  final double scale;
  final int zIndex;

  _CardTransform({
    required this.index,
    required this.rotation,
    required this.translateX,
    required this.translateY,
    required this.scale,
    required this.zIndex,
  });
}
