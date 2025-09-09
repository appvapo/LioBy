import 'package:flutter/material.dart';

class AiChatFloatingBubble extends StatelessWidget {
  const AiChatFloatingBubble({super.key, required this.onTap, this.locked = false, this.size = 44});
  final VoidCallback onTap;
  final bool locked;
  final double size;

  @override
  Widget build(BuildContext context) {
    final double iconSize = size * 0.48;
    return SizedBox(
      width: size,
      height: size,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Stack(children: [
            DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: locked ? 0.5 : 0.6),
                border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 6, offset: const Offset(0, 2))],
              ),
              child: Center(child: Text('🤖', style: TextStyle(fontSize: iconSize))),
            ),
            if (locked)
              Positioned(
                right: 2,
                bottom: 2,
                child: Container(
                  width: size * 0.32,
                  height: size * 0.32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: Colors.black, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 1.5)),
                  child: const Icon(Icons.lock, color: Colors.white, size: 13),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

class AiChatDraggableBubble extends StatefulWidget {
  const AiChatDraggableBubble({super.key, required this.isPremium, required this.onTapPremium, required this.onTapLocked});
  final bool isPremium;
  final VoidCallback onTapPremium;
  final VoidCallback onTapLocked;

  @override
  State<AiChatDraggableBubble> createState() => _AiChatDraggableBubbleState();
}

class _AiChatDraggableBubbleState extends State<AiChatDraggableBubble> {
  Offset? _offset; // top-left within body Stack
  final double _size = 38; // more discreet bubble size

  @override
  Widget build(BuildContext context) {
    // Use LayoutBuilder to get the actual body Stack size, not full screen.
    return LayoutBuilder(builder: (context, constraints) {
      final double width = constraints.maxWidth;
      final double height = constraints.maxHeight;

      // Margins to keep away from edges a bit
      const double margin = 12;

      final double minX = margin;
      final double maxX = (width - _size - margin).clamp(0.0, double.infinity);
      final double minY = margin;
      final double maxY = (height - _size - margin).clamp(0.0, double.infinity);

      // Initialize default position at bottom-right within current bounds
      _offset ??= Offset(maxX, maxY);

      Offset clamp(Offset o) => Offset(o.dx.clamp(minX, maxX), o.dy.clamp(minY, maxY));

      // If layout changed (e.g., rotation), ensure the bubble stays in bounds
      _offset = clamp(_offset!);

      void onPanUpdate(DragUpdateDetails d) => setState(() => _offset = clamp(_offset! + d.delta));

      void onPanEnd(DragEndDetails d) {
        final double midX = width / 2;
        final bool snapRight = (_offset!.dx + _size / 2) >= midX;
        final double targetX = snapRight ? maxX : minX;
        setState(() => _offset = Offset(targetX, _offset!.dy));
      }

      void onTap() => widget.isPremium ? widget.onTapPremium() : widget.onTapLocked();

      return Positioned(
        left: _offset!.dx,
        top: _offset!.dy,
        child: GestureDetector(
          onPanUpdate: onPanUpdate,
          onPanEnd: onPanEnd,
          child: AiChatFloatingBubble(onTap: onTap, locked: !widget.isPremium, size: _size),
        ),
      );
    });
  }
}
