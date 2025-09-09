import 'package:flutter/material.dart';
import 'package:lioby/widgets/liquid_glass.dart';

class PageTitleContainer extends StatelessWidget {
  const PageTitleContainer({super.key, required this.title, this.trailing, this.leading});
  final String title;
  final Widget? trailing;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).textTheme.displaySmall;
    final style = base?.copyWith(color: Colors.black, fontWeight: FontWeight.w200, letterSpacing: -0.3, height: 1.05);

    if (trailing != null || leading != null) {
      return SizedBox(
        height: 56,
        width: double.infinity,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Centered title with safe horizontal insets so it never overlaps the actions
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 56),
              child: Text(title, style: style, softWrap: false, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center),
            ),
            // Leading action pinned to the left
            if (leading != null)
              Align(alignment: Alignment.centerLeft, child: leading!),
            // Trailing action pinned to the right
            if (trailing != null)
              Align(alignment: Alignment.centerRight, child: trailing!),
          ],
        ),
      );
    }

    return SizedBox(
      height: 56,
      width: double.infinity,
      child: Center(child: Text(title, style: style, softWrap: false, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center)),
    );
  }
}

class RoundedSection extends StatelessWidget {
  const RoundedSection({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.glass = false, this.tintAlpha = 0.08, this.strokeAlpha = 0.12, this.intensity = 16, this.shadow = false, this.radius = 16});
  final Widget child;
  final EdgeInsets padding;
  final bool glass;
  final double tintAlpha;
  final double strokeAlpha;
  final double intensity;
  final bool shadow;
  final double radius;

  @override
  Widget build(BuildContext context) {
    if (glass) {
      return SizedBox(
        width: double.infinity,
        child: LiquidGlassSurface(
          borderRadius: BorderRadius.circular(radius),
          intensity: intensity,
          tintAlpha: tintAlpha,
          strokeAlpha: strokeAlpha,
          shadow: shadow,
          child: Padding(padding: padding, child: child),
        ),
      );
    }
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            offset: const Offset(0, 2),
            blurRadius: 8,
            spreadRadius: 0,
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            offset: const Offset(0, 1),
            blurRadius: 4,
            spreadRadius: 0,
          ),
        ],
      ),
      child: child,
    );
  }
}
