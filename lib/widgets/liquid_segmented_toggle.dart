import 'package:flutter/material.dart';
import 'package:lioby/widgets/liquid_glass.dart';

/// A full-width, two-option segmented toggle with a sliding glass thumb.
/// - Uses LiquidGlassSurface for both the track and the thumb.
/// - Provides a small gap between the two segments (not glued).
/// - Supports tap and horizontal drag to switch dynamically.
class LiquidSegmentedToggle extends StatefulWidget {
  const LiquidSegmentedToggle({super.key, required this.leftLabel, required this.rightLabel, required this.index, required this.onChanged, this.height = 48, this.gap = 10});

  final String leftLabel;
  final String rightLabel;
  final int index; // 0 for left, 1 for right
  final ValueChanged<int> onChanged;
  final double height;
  final double gap;

  @override
  State<LiquidSegmentedToggle> createState() => _LiquidSegmentedToggleState();
}

class _LiquidSegmentedToggleState extends State<LiquidSegmentedToggle> with SingleTickerProviderStateMixin {
  late int _index = widget.index;

  void _setIndex(int i) {
    if (_index == i) return;
    setState(() => _index = i);
    widget.onChanged(i);
  }

  @override
  void didUpdateWidget(covariant LiquidSegmentedToggle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) {
      _index = widget.index;
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: LayoutBuilder(builder: (context, constraints) {
        final w = constraints.maxWidth;
        final pad = 6.0; // inner padding around the track
        final gap = widget.gap; // visual gap between segments
        final thumbWidth = (w - pad * 2 - gap) / 2;
        final thumbHeight = widget.height - pad * 2;
        final leftX = pad;
        final rightX = pad + thumbWidth + gap;

        return GestureDetector(
          onHorizontalDragUpdate: (details) {
            final local = (context.findRenderObject() as RenderBox?)?.globalToLocal(details.globalPosition);
            if (local == null) return;
            final isRight = local.dx > w / 2;
            _setIndex(isRight ? 1 : 0);
          },
          onTapUp: (d) {},
          child: LiquidGlassSurface(
            // Track is subtle and lighter
            tintAlpha: 0.35,
            intensity: 12,
            strokeAlpha: 0.16,
            shadow: false,
            borderRadius: BorderRadius.circular(14),
            child: Stack(children: [
              // Sliding thumb
              AnimatedPositioned(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                left: _index == 0 ? leftX : rightX,
                top: pad,
                width: thumbWidth,
                height: thumbHeight,
                child: LiquidGlassSurface(
                  borderRadius: BorderRadius.circular(12),
                  intensity: 18,
                  tintAlpha: 0.82,
                  strokeAlpha: 0.22,
                  shadow: false,
                  child: const SizedBox.expand(),
                ),
              ),
              // Labels + hit targets
              Row(children: [
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(pad, 0, gap / 2, 0),
                    child: _SegmentButton(
                      label: widget.leftLabel,
                      selected: _index == 0,
                      onTap: () => _setIndex(0),
                      textStyle: textTheme.labelLarge?.copyWith(color: Colors.black),
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(gap / 2, 0, pad, 0),
                    child: _SegmentButton(
                      label: widget.rightLabel,
                      selected: _index == 1,
                      onTap: () => _setIndex(1),
                      textStyle: textTheme.labelLarge?.copyWith(color: Colors.black),
                    ),
                  ),
                ),
              ]),
            ]),
          ),
        );
      }),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({required this.label, required this.selected, required this.onTap, required this.textStyle});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Center(
          child: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 180),
            style: (textStyle ?? const TextStyle()).copyWith(
              color: Colors.black,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(label, softWrap: true, overflow: TextOverflow.ellipsis),
            ),
          ),
        ),
      ),
    );
  }
}
