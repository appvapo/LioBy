import 'dart:ui';
import 'package:flutter/material.dart';

/// A subtle Apple-style liquid glass surface: white-tinted blur, soft highlight,
/// thin stroke and a faint shadow to lift from the background.
class LiquidGlassSurface extends StatelessWidget {
  const LiquidGlassSurface({super.key, required this.child, this.borderRadius = const BorderRadius.all(Radius.circular(12)), this.intensity = 16, this.tintAlpha = 0.72, this.strokeAlpha = 0.22, this.shadow = true});

  final Widget child;
  final BorderRadius borderRadius;
  final double intensity; // blur sigma
  final double tintAlpha; // 0..1 intensity for white tint
  final double strokeAlpha; // 0..1 for border stroke
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final Color fill = Colors.white.withValues(alpha: tintAlpha.clamp(0, 1));
    final Color fill2 = Colors.white.withValues(alpha: (tintAlpha * 0.9).clamp(0, 1));
    final Color stroke = Colors.white.withValues(alpha: strokeAlpha.clamp(0, 1));

    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: intensity, sigmaY: intensity),
        child: Container(
          decoration: BoxDecoration(
            color: fill,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [fill, fill2],
            ),
            borderRadius: borderRadius,
            border: Border.all(color: stroke),
            boxShadow: shadow
                ? [
                    BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 20, spreadRadius: 0, offset: const Offset(0, 8)),
                    BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 6, spreadRadius: 0, offset: const Offset(0, 2)),
                  ]
                : null,
          ),
          foregroundDecoration: BoxDecoration(
            borderRadius: borderRadius,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: 0.35),
                Colors.white.withValues(alpha: 0.12),
                Colors.transparent,
              ],
              stops: const [0.0, 0.35, 1.0],
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}
