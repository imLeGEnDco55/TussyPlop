import 'dart:ui';
import 'package:flutter/material.dart';
import '../models/color_entry.dart';

/// Color format for display
enum ColorFormat { hex, rgb, hsl }

/// Individual TCG-style color card
class TcgCard extends StatelessWidget {
  final ColorEntry color;
  final ColorFormat format;
  final bool isCopied;
  final double rotation;
  final double translateX;
  final double translateY;
  final double scale;
  final int zIndex;
  final VoidCallback onTap;

  const TcgCard({
    super.key,
    required this.color,
    required this.format,
    required this.rotation,
    required this.translateX,
    required this.translateY,
    required this.scale,
    required this.zIndex,
    required this.onTap,
    this.isCopied = false,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = Color(color.colorValue);
    final isDark = color.isDark;
    final fg = isDark
        ? Colors.white.withValues(alpha: 0.9)
        : Colors.black.withValues(alpha: 0.8);
    final fgDim = isDark
        ? Colors.white.withValues(alpha: 0.35)
        : Colors.black.withValues(alpha: 0.25);
    final fgMid = isDark
        ? Colors.white.withValues(alpha: 0.6)
        : Colors.black.withValues(alpha: 0.5);

    // Gradient: lighter top → color → darker bottom
    final hsl = HSLColor.fromColor(bgColor);
    final shine = hsl
        .withLightness((hsl.lightness + 0.2).clamp(0.0, 1.0))
        .toColor();
    final shadow = hsl
        .withLightness((hsl.lightness - 0.15).clamp(0.0, 1.0))
        .toColor();

    final code = _getCode();

    return Transform(
      alignment: Alignment.bottomCenter,
      transform: Matrix4.identity()
        ..translate(translateX, translateY, 0.0)
        ..rotateZ(rotation * 3.14159265 / 180)
        ..scale(scale, scale, 1.0),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 130,
          height: 195,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: LinearGradient(
              begin: const Alignment(-0.5, -1),
              end: const Alignment(0.5, 1),
              colors: [shine, bgColor, shadow],
              stops: const [0.0, 0.4, 1.0],
            ),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.12)
                  : Colors.black.withValues(alpha: 0.1),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.5),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
              BoxShadow(
                color: bgColor.withValues(alpha: 0.3),
                blurRadius: 20,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Stack(
              children: [
                // Holographic shine overlay
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: const Alignment(-1, -1),
                        end: const Alignment(1, 1),
                        colors: [
                          Colors.white.withValues(alpha: 0.0),
                          Colors.white.withValues(alpha: isDark ? 0.06 : 0.15),
                          Colors.white.withValues(alpha: 0.0),
                        ],
                        stops: const [0.2, 0.5, 0.8],
                      ),
                    ),
                  ),
                ),
                // Card content
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Top: hex mini badge + dot
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? Colors.black.withValues(alpha: 0.25)
                                  : Colors.white.withValues(alpha: 0.35),
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Text(
                              color.hex.toUpperCase(),
                              style: TextStyle(
                                fontSize: 8,
                                fontFamily: 'Consolas',
                                color: fgMid,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.2)
                                  : Colors.black.withValues(alpha: 0.15),
                            ),
                          ),
                        ],
                      ),

                      // Center: code or checkmark
                      if (isCopied)
                        Text(
                          '✓',
                          style: TextStyle(
                            fontSize: 28,
                            color: fg,
                            fontWeight: FontWeight.w800,
                          ),
                        )
                      else
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              code,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: format == ColorFormat.hex ? 18 : 11,
                                fontWeight: FontWeight.w800,
                                color: fg,
                                fontFamily: 'Consolas',
                                letterSpacing: format == ColorFormat.hex
                                    ? 0.5
                                    : -0.2,
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              format.name.toUpperCase(),
                              style: TextStyle(
                                fontSize: 8,
                                color: fgDim,
                                letterSpacing: 1.5,
                              ),
                            ),
                          ],
                        ),

                      // Bottom: name plate with blur
                      ClipRRect(
                        borderRadius: BorderRadius.circular(7),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? Colors.black.withValues(alpha: 0.3)
                                  : Colors.white.withValues(alpha: 0.4),
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  color.name,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: fg,
                                    letterSpacing: 0.2,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 3),
                                // Luminance bar
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(99),
                                  child: SizedBox(
                                    height: 2.5,
                                    child: LinearProgressIndicator(
                                      value: _luminance(),
                                      backgroundColor: isDark
                                          ? Colors.white.withValues(alpha: 0.15)
                                          : Colors.black.withValues(alpha: 0.1),
                                      valueColor: AlwaysStoppedAnimation(
                                        isDark
                                            ? Colors.white.withValues(
                                                alpha: 0.5,
                                              )
                                            : Colors.black.withValues(
                                                alpha: 0.35,
                                              ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _getCode() {
    final hex = color.hex.replaceFirst('#', '');
    final r = int.parse(hex.substring(0, 2), radix: 16);
    final g = int.parse(hex.substring(2, 4), radix: 16);
    final b = int.parse(hex.substring(4, 6), radix: 16);

    switch (format) {
      case ColorFormat.hex:
        return color.hex.toUpperCase();
      case ColorFormat.rgb:
        return 'rgb($r, $g, $b)';
      case ColorFormat.hsl:
        final hsl = HSLColor.fromColor(Color(color.colorValue));
        return 'hsl(${hsl.hue.round()}, ${(hsl.saturation * 100).round()}%, ${(hsl.lightness * 100).round()}%)';
    }
  }

  double _luminance() {
    final hex = color.hex.replaceFirst('#', '');
    final r = int.parse(hex.substring(0, 2), radix: 16);
    final g = int.parse(hex.substring(2, 4), radix: 16);
    final b = int.parse(hex.substring(4, 6), radix: 16);
    return 0.2126 * (r / 255) + 0.7152 * (g / 255) + 0.0722 * (b / 255);
  }
}
