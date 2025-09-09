import 'dart:async';
import 'package:flutter/material.dart';

class DualBreastChronometer extends StatefulWidget {
  const DualBreastChronometer({super.key, this.initialLeft = Duration.zero, this.initialRight = Duration.zero, required this.onChanged});
  final Duration initialLeft;
  final Duration initialRight;
  final void Function(Duration left, Duration right) onChanged;

  @override
  State<DualBreastChronometer> createState() => _DualBreastChronometerState();
}

class _DualBreastChronometerState extends State<DualBreastChronometer> {
  late Duration _left;
  late Duration _right;
  Timer? _timer;
  bool _leftRunning = false;
  bool _rightRunning = false;

  @override
  void initState() {
    super.initState();
    _left = widget.initialLeft;
    _right = widget.initialRight;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _tick() {
    if (_leftRunning) {
      setState(() => _left += const Duration(seconds: 1));
    } else if (_rightRunning) {
      setState(() => _right += const Duration(seconds: 1));
    }
    widget.onChanged(_left, _right);
  }

  void _startLeft() {
    setState(() {
      _leftRunning = true;
      _rightRunning = false;
    });
    _timer ??= Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _pauseLeft() {
    setState(() => _leftRunning = false);
    _maybeStopTimer();
  }

  void _resetLeft() {
    setState(() => _left = Duration.zero);
    widget.onChanged(_left, _right);
  }

  void _startRight() {
    setState(() {
      _rightRunning = true;
      _leftRunning = false;
    });
    _timer ??= Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _pauseRight() {
    setState(() => _rightRunning = false);
    _maybeStopTimer();
  }

  void _resetRight() {
    setState(() => _right = Duration.zero);
    widget.onChanged(_left, _right);
  }

  void _maybeStopTimer() {
    if (!_leftRunning && !_rightRunning) {
      _timer?.cancel();
      _timer = null;
    }
  }

  String _fmt(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    final mm = m.toString().padLeft(2, '0');
    final ss = s.toString().padLeft(2, '0');
    return '$mm:$ss';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Icon(Icons.timer, color: cs.primary),
        const SizedBox(width: 8),
        Text('Chronomètre', style: Theme.of(context).textTheme.labelLarge),
        const Spacer(),
        if (_leftRunning || _rightRunning)
          Text('En cours…', style: Theme.of(context).textTheme.labelSmall?.copyWith(color: Colors.green))
      ]),
      const SizedBox(height: 8),
      _SideRow(
        label: 'Sein Gauche',
        timeText: _fmt(_left),
        running: _leftRunning,
        onStart: _startLeft,
        onPause: _pauseLeft,
        onReset: _resetLeft,
      ),
      const SizedBox(height: 8),
      _SideRow(
        label: 'Sein Droit',
        timeText: _fmt(_right),
        running: _rightRunning,
        onStart: _startRight,
        onPause: _pauseRight,
        onReset: _resetRight,
      ),
    ]);
  }
}

class _SideRow extends StatelessWidget {
  const _SideRow({required this.label, required this.timeText, required this.running, required this.onStart, required this.onPause, required this.onReset});
  final String label;
  final String timeText;
  final bool running;
  final VoidCallback onStart;
  final VoidCallback onPause;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final onSurface = Theme.of(context).colorScheme.onSurface;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: onSurface.withValues(alpha: 0.15))),
      child: Row(children: [
        Expanded(child: Text(label, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.black))),
        Text(timeText, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
        const SizedBox(width: 8),
        if (!running)
          IconButton(onPressed: onStart, icon: const Icon(Icons.play_arrow, color: Colors.green))
        else
          IconButton(onPressed: onPause, icon: const Icon(Icons.pause, color: Colors.red)),
        TextButton(onPressed: onReset, child: const Text('Réinitialiser')),
      ]),
    );
  }
}
