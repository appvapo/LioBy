import 'package:flutter/material.dart';

class LabeledStepper extends StatelessWidget {
  const LabeledStepper({super.key, required this.label, required this.value, required this.min, required this.max, required this.onChanged});
  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final onSurface = Theme.of(context).colorScheme.onSurface;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: Theme.of(context).textTheme.labelLarge),
      const SizedBox(height: 8),
      Container(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), border: Border.all(color: onSurface.withValues(alpha: 0.15))),
        child: Row(children: [
          IconButton(icon: const Icon(Icons.remove), color: Colors.black, onPressed: value > min ? () => onChanged(value - 1) : null),
          Expanded(child: Center(child: Text(value.toString(), style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.black)))),
          IconButton(icon: const Icon(Icons.add), color: Colors.black, onPressed: value < max ? () => onChanged(value + 1) : null),
        ]),
      )
    ]);
  }
}

class ColorPickerGrid extends StatelessWidget {
  const ColorPickerGrid({super.key, required this.colors, required this.selected, required this.onSelect});
  final List<Color> colors;
  final Color selected;
  final ValueChanged<Color> onSelect;

  @override
  Widget build(BuildContext context) {
    return Wrap(spacing: 10, runSpacing: 10, children: [
      for (final c in colors)
        GestureDetector(
          onTap: () => onSelect(c),
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: c,
              border: Border.all(color: c == selected ? Colors.black : Colors.black.withValues(alpha: 0.2), width: c == selected ? 2 : 1),
              boxShadow: c == selected ? [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 6, offset: const Offset(0, 2))] : null,
            ),
          ),
        )
    ]);
  }
}
