import 'package:flutter/material.dart';
import 'package:lioby/widgets/liquid_glass.dart';

// Apple-style liquid glass alert dialog wrapper
class LiquidAlertDialog extends StatelessWidget {
  const LiquidAlertDialog({super.key, this.title, this.content, this.actions, this.borderRadius = 16, this.padding = const EdgeInsets.all(16), this.usePlainWhite = false, this.actionsAlignment});

  final Widget? title;
  final Widget? content;
  final List<Widget>? actions;
  final double borderRadius;
  final EdgeInsets padding;
  final bool usePlainWhite;
  final MainAxisAlignment? actionsAlignment;

  @override
  Widget build(BuildContext context) {
    final BorderRadius br = BorderRadius.circular(borderRadius);
    final Widget contentColumn = Padding(
      padding: padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: DefaultTextStyle.merge(style: const TextStyle(color: Colors.black), child: title!)),
          if (content != null)
            Flexible(
              child: SingleChildScrollView(
                child: DefaultTextStyle.merge(style: const TextStyle(color: Colors.black), child: content!),
              ),
            ),
          if ((actions ?? const <Widget>[]).isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(mainAxisAlignment: actionsAlignment ?? MainAxisAlignment.end, children: actions!),
          ]
        ],
      ),
    );

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(16),
      child: usePlainWhite
          ? ClipRRect(borderRadius: br, child: Material(color: Colors.white, child: contentColumn))
          : LiquidGlassSurface(borderRadius: br, intensity: 22, tintAlpha: 0.28, strokeAlpha: 0.22, shadow: true, child: contentColumn),
    );
  }
}

// A liquid glass container for modal bottom sheets content
class LiquidBottomSheetContainer extends StatelessWidget {
  const LiquidBottomSheetContainer({super.key, required this.child, this.borderRadius = 22, this.padding = const EdgeInsets.all(16), this.usePlainWhite = false});
  final Widget child;
  final double borderRadius;
  final EdgeInsets padding;
  final bool usePlainWhite;

  @override
  Widget build(BuildContext context) {
    final BorderRadius br = BorderRadius.vertical(top: Radius.circular(borderRadius));
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: usePlainWhite
            ? ClipRRect(
                borderRadius: br,
                child: Material(color: Colors.white, child: Padding(padding: padding, child: child)),
              )
            : LiquidGlassSurface(
                borderRadius: br,
                intensity: 22,
                tintAlpha: 0.28,
                strokeAlpha: 0.22,
                shadow: true,
                child: Padding(padding: padding, child: child),
              ),
      ),
    );
  }
}
