import 'package:flutter/material.dart';

class TimeOfDaySliderResult {
  final int hour;
  final int minute;
  const TimeOfDaySliderResult({required this.hour, required this.minute});
}

class TimeSliderPicker extends StatefulWidget {
  const TimeSliderPicker({super.key, required this.initial, this.showDate = false});
  final DateTime initial;
  final bool showDate; // reserved, currently we only slide time of day

  @override
  State<TimeSliderPicker> createState() => _TimeSliderPickerState();
}

class _TimeSliderPickerState extends State<TimeSliderPicker> {
  late int _hour;
  late int _minute; // stepped by 5

  @override
  void initState() {
    super.initState();
    _hour = widget.initial.hour;
    _minute = (widget.initial.minute ~/ 5) * 5;
  }

  String _format() {
    final h = _hour.toString().padLeft(2, '0');
    final m = _minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(child: Text('Sélection de l\'heure', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: cs.outline.withValues(alpha: 0.3))),
          child: Row(children: [
            Icon(Icons.access_time, color: cs.primary),
            const SizedBox(width: 12),
            Text(_format(), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          ]),
        ),
        const SizedBox(height: 16),
        Text('Heures', style: Theme.of(context).textTheme.labelLarge),
        Slider(
          value: _hour.toDouble(),
          min: 0,
          max: 23,
          divisions: 23,
          label: '$_hour h',
          onChanged: (v) => setState(() => _hour = v.round()),
        ),
        const SizedBox(height: 8),
        Text('Minutes', style: Theme.of(context).textTheme.labelLarge),
        Slider(
          value: (_minute / 5).toDouble(),
          min: 0,
          max: 11, // 0..55 by 5
          divisions: 11,
          label: '${_minute.toString().padLeft(2, '0')}',
          onChanged: (v) => setState(() => _minute = (v.round() * 5)),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 48,
          child: FilledButton(
            onPressed: () => Navigator.pop<TimeOfDaySliderResult>(context, TimeOfDaySliderResult(hour: _hour, minute: _minute)),
            child: const Text('Valider'),
          ),
        ),
      ],
    );
  }
}

Future<DateTime?> showTimeSliderBottomSheet({required BuildContext context, required DateTime initial}) async {
  final res = await showModalBottomSheet<TimeOfDaySliderResult>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (context) {
      return Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: TimeSliderPicker(initial: initial),
        ),
      );
    },
  );
  if (res == null) return null;
  return DateTime(initial.year, initial.month, initial.day, res.hour, res.minute);
}

class QuantitySliderSheet extends StatefulWidget {
  const QuantitySliderSheet({super.key, required this.initial, this.min = 30, this.max = 300, this.step = 10, this.unit = 'ml'});
  final int initial;
  final int min;
  final int max;
  final int step;
  final String unit;

  @override
  State<QuantitySliderSheet> createState() => _QuantitySliderSheetState();
}

class _QuantitySliderSheetState extends State<QuantitySliderSheet> {
  late int _value;

  @override
  void initState() {
    super.initState();
    _value = widget.initial.clamp(widget.min, widget.max);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final divisions = ((widget.max - widget.min) / widget.step).round();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(child: Text('Quantité', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: cs.outline.withValues(alpha: 0.3))),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text('$_value ${widget.unit}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          ]),
        ),
        const SizedBox(height: 16),
        Slider(
          value: ((_value - widget.min) / widget.step).toDouble(),
          min: 0,
          max: divisions.toDouble(),
          divisions: divisions,
          label: '$_value ${widget.unit}',
          onChanged: (v) => setState(() => _value = widget.min + (v.round() * widget.step)),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 48,
          child: FilledButton(onPressed: () => Navigator.pop<int>(context, _value), child: const Text('Valider')),
        ),
      ],
    );
  }
}

Future<int?> showQuantitySliderBottomSheet({required BuildContext context, required int initial, int min = 30, int max = 300, int step = 10, String unit = 'ml'}) async {
  return showModalBottomSheet<int>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (context) {
      return Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: QuantitySliderSheet(initial: initial, min: min, max: max, step: step, unit: unit),
        ),
      );
    },
  );
}
