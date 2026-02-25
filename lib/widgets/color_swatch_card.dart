import 'package:flutter/material.dart';
import '../services/embedding_service.dart';

class ColorSwatchCard extends StatelessWidget {
  final ScoredColor scored;
  final void Function(String text) onCopy;

  const ColorSwatchCard({
    super.key,
    required this.scored,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    final c = scored.color;
    final bgColor = Color(c.colorValue);
    final fgColor = c.isDark ? Colors.white : Colors.black;
    final rgb = _hexToRgb(c.hex);
    final hsl = HSLColor.fromColor(bgColor);

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF2A2A2A)),
      ),
      child: Column(
        children: [
          // Color preview
          Container(
            height: 80,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(15),
              ),
            ),
            child: Stack(
              children: [
                Center(
                  child: Text(
                    c.name,
                    style: TextStyle(
                      color: fgColor.withValues(alpha: 0.9),
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                Positioned(
                  right: 12,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: fgColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${(scored.score * 100).toStringAsFixed(0)}%',
                      style: TextStyle(
                        color: fgColor.withValues(alpha: 0.8),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Values
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                _ValueChip(
                  label: 'HEX',
                  value: c.hex.toUpperCase(),
                  onTap: () => onCopy(c.hex.toUpperCase()),
                ),
                const SizedBox(width: 6),
                _ValueChip(
                  label: 'RGB',
                  value: '${rgb[0]}, ${rgb[1]}, ${rgb[2]}',
                  onTap: () => onCopy('${rgb[0]}, ${rgb[1]}, ${rgb[2]}'),
                ),
                const SizedBox(width: 6),
                _ValueChip(
                  label: 'HSL',
                  value:
                      '${hsl.hue.round()}° ${(hsl.saturation * 100).round()}% ${(hsl.lightness * 100).round()}%',
                  onTap: () => onCopy(
                    '${hsl.hue.round()}° ${(hsl.saturation * 100).round()}% ${(hsl.lightness * 100).round()}%',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<int> _hexToRgb(String hex) {
    hex = hex.replaceFirst('#', '');
    return [
      int.parse(hex.substring(0, 2), radix: 16),
      int.parse(hex.substring(2, 4), radix: 16),
      int.parse(hex.substring(4, 6), radix: 16),
    ];
  }
}

class _ValueChip extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;

  const _ValueChip({
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFF242424),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFF333333)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 9, color: Color(0xFF666666)),
              ),
              const SizedBox(height: 1),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 10,
                  fontFamily: 'Consolas',
                  color: Color(0xFFDDDDDD),
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
