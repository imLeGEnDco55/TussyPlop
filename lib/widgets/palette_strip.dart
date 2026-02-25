import 'package:flutter/material.dart';
import '../services/embedding_service.dart';

class PaletteStrip extends StatelessWidget {
  final List<ScoredColor> colors;

  const PaletteStrip({super.key, required this.colors});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: 48,
        child: Row(
          children: colors.map((sc) {
            final color = Color(sc.color.colorValue);
            final textColor = sc.color.isDark ? Colors.white70 : Colors.black54;
            return Expanded(
              child: Container(
                color: color,
                alignment: Alignment.center,
                child: Text(
                  sc.color.hex.toUpperCase(),
                  style: TextStyle(
                    fontSize: 9,
                    fontFamily: 'Consolas',
                    color: textColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}
