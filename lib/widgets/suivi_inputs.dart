import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lioby/data/suivi_store.dart';
import 'package:lioby/widgets/slider_pickers.dart';
import 'package:lioby/widgets/liquid_segmented_toggle.dart';

// Diaper (Couches) input widget
class DiaperEntryWidget extends StatefulWidget {
  const DiaperEntryWidget({super.key});

  @override
  State<DiaperEntryWidget> createState() => _DiaperEntryWidgetState();
}

class _DiaperEntryWidgetState extends State<DiaperEntryWidget> {
  String? _selectedDiaperType; // 'Pipi' | 'Caca' | 'Mixte'
  final TextEditingController _notesCtrl = TextEditingController();
  DateTime _selectedDateTime = DateTime.now();

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  void _select(String kind) => setState(() => _selectedDiaperType = kind);

  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDateTime,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
    );
    if (date == null) return;
    if (!mounted) return;
    final init = DateTime(date.year, date.month, date.day, _selectedDateTime.hour, _selectedDateTime.minute);
    final dt = await showTimeSliderBottomSheet(context: context, initial: init);
    if (dt == null) return;
    setState(() => _selectedDateTime = dt);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.all(12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Date/time selector
            InkWell(
              onTap: _pickDateTime,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: cs.outline.withValues(alpha: 0.5)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.calendar_today, size: 20, color: cs.primary),
                    const SizedBox(width: 12),
                    Text(
                      '${_selectedDateTime.day.toString().padLeft(2, '0')}/${_selectedDateTime.month.toString().padLeft(2, '0')}/${_selectedDateTime.year} à ${_selectedDateTime.hour.toString().padLeft(2, '0')}:${_selectedDateTime.minute.toString().padLeft(2, '0')}',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                    ),
                    const Spacer(),
                    Icon(Icons.keyboard_arrow_down, color: cs.outline),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: _DiaperTypeButton(label: '💧', active: _selectedDiaperType == 'Pipi', onPressed: () => _select('Pipi'))),
                const SizedBox(width: 12),
                Expanded(child: _DiaperTypeButton(label: '💩', active: _selectedDiaperType == 'Caca', onPressed: () => _select('Caca'))),
                const SizedBox(width: 12),
                Expanded(child: _DiaperTypeButton(label: '💧💩', active: _selectedDiaperType == 'Mixte', onPressed: () => _select('Mixte'))),
              ],
            ),
            if (_selectedDiaperType != null) ...[
              const SizedBox(height: 16),
              TextField(
                controller: _notesCtrl,
                minLines: 1,
                maxLines: 1,
                textAlignVertical: TextAlignVertical.center,
                style: const TextStyle(color: Colors.black, fontSize: 16),
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  hintText: _selectedDiaperType == 'Caca' ? 'ex: rougeurs, odeur, texture…' : (_selectedDiaperType == 'Pipi' ? 'ex: couleur, odeur, fuite…' : 'ex: observations particulières'),
                  hintStyle: TextStyle(color: Colors.black.withValues(alpha: 0.45)),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Theme.of(context).colorScheme.primary)),
                ),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.center,
                child: SizedBox(
                  height: 50,
                  width: 200,
                  child: FilledButton(
                    onPressed: () {
                      final kind = _selectedDiaperType;
                      if (kind == null) return;
                      context.read<SuiviStore>().addCouche(time: _selectedDateTime, kind: kind);
                      final note = _notesCtrl.text.trim();
                      if (note.isNotEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Couche $kind enregistrée (note: $note)')));
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Couche $kind enregistrée')));
                      }
                      setState(() {
                        _selectedDiaperType = null;
                        _notesCtrl.clear();
                      });
                    },
                    style: FilledButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), backgroundColor: cs.primary, foregroundColor: cs.onPrimary, elevation: 4, shadowColor: Colors.black.withValues(alpha: 0.18)),
                    child: const Text('Enregistrer', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DiaperTypeButton extends StatelessWidget {
  const _DiaperTypeButton({required this.label, required this.active, required this.onPressed});
  final String label;
  final bool active;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
    final ButtonStyle baseStyle = ElevatedButton.styleFrom(
      shape: shape,
      minimumSize: const Size.fromHeight(64),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      elevation: 3,
      shadowColor: Colors.black.withValues(alpha: 0.14),
    );
    final ButtonStyle activeStyle = baseStyle.merge(ElevatedButton.styleFrom(
      backgroundColor: cs.primaryContainer,
      foregroundColor: cs.onPrimaryContainer,
      elevation: 4,
      shadowColor: Colors.black.withValues(alpha: 0.16),
    ));
    final ButtonStyle inactiveStyle = baseStyle.merge(ElevatedButton.styleFrom(
      backgroundColor: Colors.white,
      foregroundColor: Colors.black,
    ));

    return SizedBox(
      height: 64,
      child: ElevatedButton(
        onPressed: onPressed,
        style: active ? activeStyle : inactiveStyle,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            maxLines: 1,
            softWrap: false,
            textAlign: TextAlign.center,
            overflow: TextOverflow.visible,
            style: TextStyle(
              fontSize: label.length > 1 ? 24 : 32,
              letterSpacing: label.length > 1 ? -1 : 0,
            ),
          ),
        ),
      ),
    );
  }
}

// Feeding (Alimentation) input widget
class FeedingEntryWidget extends StatefulWidget {
  const FeedingEntryWidget({super.key, this.onBreastfeedingSaved});
  final void Function({required String side, required DateTime start, required Duration duration})? onBreastfeedingSaved;

  @override
  State<FeedingEntryWidget> createState() => _FeedingEntryWidgetState();
}

class _FeedingEntryWidgetState extends State<FeedingEntryWidget> with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;

  // Biberon
  int? _selectedMl;
  final TextEditingController _biberonNotesCtrl = TextEditingController();
  DateTime _selectedDateTime = DateTime.now();

  // Allaitement
  String? _activeSide; // 'Gauche' | 'Droit'
  DateTime? _startTime;
  Timer? _timer;
  Duration _elapsed = Duration.zero;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _selectedMl = 150; // Default selection so the slider value is ready
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _biberonNotesCtrl.dispose();
    _timer?.cancel();
    super.dispose();
  }

  void _startBreast(String side) {
    _timer?.cancel();
    setState(() {
      _activeSide = side;
      _startTime = DateTime.now();
      _elapsed = Duration.zero;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() => _elapsed = DateTime.now().difference(_startTime!)));
  }

  void _stopBreast({bool save = true}) {
    _timer?.cancel();
    final side = _activeSide;
    final start = _startTime;
    final duration = _elapsed;
    setState(() {
      _activeSide = null;
      _startTime = null;
      _elapsed = Duration.zero;
    });
    if (save && side != null && start != null && duration > Duration.zero) {
      // Expose via callback; also show a confirmation
      widget.onBreastfeedingSaved?.call(side: side, start: start, duration: duration);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Allaitement $side enregistré (${_formatDuration(duration)})')));
    }
  }

  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDateTime,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
    );
    if (date == null) return;
    if (!mounted) return;
    final init = DateTime(date.year, date.month, date.day, _selectedDateTime.hour, _selectedDateTime.minute);
    final dt = await showTimeSliderBottomSheet(context: context, initial: init);
    if (dt == null) return;
    setState(() => _selectedDateTime = dt);
  }

  String _formatDuration(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    final h = two(d.inHours);
    final m = two(d.inMinutes.remainder(60));
    final s = two(d.inSeconds.remainder(60));
    return '$h:$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.all(12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LiquidSegmentedToggle(
              leftLabel: '🍼 Biberon',
              rightLabel: '🤱 Allaitement',
              index: _tabCtrl.index,
              onChanged: (i) => setState(() => _tabCtrl.index = i),
            ),
            const SizedBox(height: 12),
            // Date/time selector
            InkWell(
              onTap: _pickDateTime,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: cs.outline.withValues(alpha: 0.5)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.calendar_today, size: 20, color: cs.primary),
                    const SizedBox(width: 12),
                    Text(
                      '${_selectedDateTime.day.toString().padLeft(2, '0')}/${_selectedDateTime.month.toString().padLeft(2, '0')}/${_selectedDateTime.year} à ${_selectedDateTime.hour.toString().padLeft(2, '0')}:${_selectedDateTime.minute.toString().padLeft(2, '0')}',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                    ),
                    const Spacer(),
                    Icon(Icons.keyboard_arrow_down, color: cs.outline),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 300,
              child: TabBarView(
                controller: _tabCtrl,
                children: [
                  // Biberon tab
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Quantity slider only
                      Builder(builder: (context) {
                        final curMl = _selectedMl ?? 150;
                        final divisions = ((300 - 30) / 10).round();
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                              Text('Quantité (ml)', style: Theme.of(context).textTheme.labelLarge),
                              Text('$curMl ml', style: Theme.of(context).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
                            ]),
                            Slider(
                              value: ((curMl - 30) / 10).toDouble(),
                              min: 0,
                              max: divisions.toDouble(),
                              divisions: divisions,
                              label: '$curMl ml',
                              onChanged: (v) => setState(() => _selectedMl = 30 + (v.round() * 10)),
                            ),
                          ],
                        );
                      }),
                      const SizedBox(height: 12),
                      // Optional notes
                      TextField(
                        controller: _biberonNotesCtrl,
                        minLines: 1,
                        maxLines: 1,
                        textAlignVertical: TextAlignVertical.center,
                        style: const TextStyle(color: Colors.black, fontSize: 16),
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          hintText: 'ex: lait tiré, marque, température…',
                          hintStyle: TextStyle(color: Colors.black.withValues(alpha: 0.45)),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Theme.of(context).colorScheme.primary)),
                        ),
                      ),
                      const Spacer(),
                      Align(
                        alignment: Alignment.center,
                        child: SizedBox(
                          height: 50,
                          width: 240,
                          child: FilledButton(
                            onPressed: () {
                              final ml = _selectedMl ?? 150;
                              context.read<SuiviStore>().addBiberon(time: _selectedDateTime, ml: ml);
                              final note = _biberonNotesCtrl.text.trim();
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Biberon $ml ml enregistré${note.isNotEmpty ? ' (note: $note)' : ''}')));
                              setState(() {
                                _biberonNotesCtrl.clear();
                              });
                            },
                            style: FilledButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), backgroundColor: cs.primary, foregroundColor: cs.onPrimary, elevation: 4, shadowColor: Colors.black.withValues(alpha: 0.18)),
                            child: const Text('Enregistrer Biberon', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ),
                    ],
                  ),

                  // Allaitement tab
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 50,
                              child: ElevatedButton(
                                onPressed: () {
                                  if (_activeSide == 'Gauche') {
                                    _stopBreast(save: true);
                                  } else if (_activeSide == 'Droit') {
                                    _stopBreast(save: true);
                                    _startBreast('Gauche');
                                  } else {
                                    _startBreast('Gauche');
                                  }
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _activeSide == 'Gauche' ? cs.tertiaryContainer : Colors.white,
                                  foregroundColor: _activeSide == 'Gauche' ? cs.onTertiaryContainer : Colors.black,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  elevation: 2,
                                  shadowColor: Colors.black.withValues(alpha: 0.12),
                                ),
                                child: const Text('Sein Gauche'),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: SizedBox(
                              height: 50,
                              child: ElevatedButton(
                                onPressed: () {
                                  if (_activeSide == 'Droit') {
                                    _stopBreast(save: true);
                                  } else if (_activeSide == 'Gauche') {
                                    _stopBreast(save: true);
                                    _startBreast('Droit');
                                  } else {
                                    _startBreast('Droit');
                                  }
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _activeSide == 'Droit' ? cs.tertiaryContainer : Colors.white,
                                  foregroundColor: _activeSide == 'Droit' ? cs.onTertiaryContainer : Colors.black,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  elevation: 2,
                                  shadowColor: Colors.black.withValues(alpha: 0.12),
                                ),
                                child: const Text('Sein Droit'),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_activeSide != null) ...[
                        const SizedBox(height: 12),
                        Text('Temps: ${_formatDuration(_elapsed)}', textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 50,
                          child: ElevatedButton(
                            onPressed: () => _stopBreast(save: true),
                            style: ElevatedButton.styleFrom(backgroundColor: cs.primary, foregroundColor: cs.onPrimary, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 3, shadowColor: Colors.black.withValues(alpha: 0.18)),
                            child: const Text('Arrêter et enregistrer'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Sleep (Sommeil) input widget
class SleepEntryWidget extends StatefulWidget {
  const SleepEntryWidget({super.key});

  @override
  State<SleepEntryWidget> createState() => _SleepEntryWidgetState();
}

class _SleepEntryWidgetState extends State<SleepEntryWidget> with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;

  // Chronometer
  bool _running = false;
  DateTime? _start;
  Duration _elapsed = Duration.zero;
  Timer? _timer;

  // Manual
  DateTime _selectedDate = DateTime.now();
  TimeOfDay? _startTod;
  TimeOfDay? _endTod;
  final TextEditingController _notesCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _timer?.cancel();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _toggleChrono() {
    if (_running) {
      _timer?.cancel();
      final start = _start;
      final end = DateTime.now();
      setState(() {
        _running = false;
        _start = null;
        _elapsed = Duration.zero;
      });
      if (start != null) {
        context.read<SuiviStore>().addSleep(start: start, end: end);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sommeil enregistré')));
      }
    } else {
      setState(() {
        _running = true;
        _start = DateTime.now();
        _elapsed = Duration.zero;
      });
      _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() => _elapsed = DateTime.now().difference(_start!)));
    }
  }

  String _format(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    final h = two(d.inHours);
    final m = two(d.inMinutes.remainder(60));
    final s = two(d.inSeconds.remainder(60));
    return '$h:$m:$s';
  }

  Future<void> _pickStart() async {
    final initial = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day, _startTod?.hour ?? TimeOfDay.now().hour, _startTod?.minute ?? TimeOfDay.now().minute);
    final dt = await showTimeSliderBottomSheet(context: context, initial: initial);
    if (!mounted) return;
    if (dt != null) setState(() => _startTod = TimeOfDay(hour: dt.hour, minute: dt.minute));
  }

  Future<void> _pickEnd() async {
    final initial = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day, _endTod?.hour ?? TimeOfDay.now().hour, _endTod?.minute ?? TimeOfDay.now().minute);
    final dt = await showTimeSliderBottomSheet(context: context, initial: initial);
    if (!mounted) return;
    if (dt != null) setState(() => _endTod = TimeOfDay(hour: dt.hour, minute: dt.minute));
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
    );
    if (date != null) {
      setState(() {
        _selectedDate = date;
      });
    }
  }

  DateTime _toDateTime(TimeOfDay tod) {
    return DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day, tod.hour, tod.minute);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.all(12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TabBar(controller: _tabCtrl, tabs: const [Tab(icon: Icon(Icons.timer), text: 'Chronomètre'), Tab(icon: Icon(Icons.edit), text: 'Manuel')]),
            const SizedBox(height: 12),
            // Date selector (for manual entry)
            InkWell(
              onTap: _pickDate,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: cs.outline.withValues(alpha: 0.5)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.calendar_today, size: 20, color: cs.primary),
                    const SizedBox(width: 12),
                    Text(
                      '${_selectedDate.day.toString().padLeft(2, '0')}/${_selectedDate.month.toString().padLeft(2, '0')}/${_selectedDate.year}',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                    ),
                    const Spacer(),
                    Icon(Icons.keyboard_arrow_down, color: cs.outline),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 240,
              child: TabBarView(
                controller: _tabCtrl,
                children: [
                  // Chrono tab
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _toggleChrono,
                          style: ElevatedButton.styleFrom(backgroundColor: cs.primary, foregroundColor: cs.onPrimary, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 3, shadowColor: Colors.black.withValues(alpha: 0.18)),
                          child: Text(_running ? 'Arrêter le suivi' : 'Commencer le suivi'),
                        ),
                      ),
                      if (_running) ...[
                        const SizedBox(height: 12),
                        Text(_format(_elapsed), textAlign: TextAlign.center, style: Theme.of(context).textTheme.displaySmall),
                      ],
                    ],
                  ),

                  // Manual tab
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: _pickStart,
                              child: InputDecorator(
                                decoration: const InputDecoration(labelText: 'Début', border: OutlineInputBorder()),
                                child: Text(_startTod == null ? 'Sélectionner' : _startTod!.format(context)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: InkWell(
                              onTap: _pickEnd,
                              child: InputDecorator(
                                decoration: const InputDecoration(labelText: 'Fin', border: OutlineInputBorder()),
                                child: Text(_endTod == null ? 'Sélectionner' : _endTod!.format(context)),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _notesCtrl,
                        minLines: 1,
                        maxLines: 1,
                        textAlignVertical: TextAlignVertical.center,
                        style: const TextStyle(color: Colors.black, fontSize: 16),
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          hintText: 'ex: réveils, pleurs, position…',
                          hintStyle: TextStyle(color: Colors.black.withValues(alpha: 0.45)),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Theme.of(context).colorScheme.primary)),
                        ),
                      ),
                      const Spacer(),
                      Align(
                        alignment: Alignment.center,
                        child: SizedBox(
                          height: 50,
                          width: 240,
                          child: FilledButton(
                            onPressed: () {
                              final st = _startTod;
                              final et = _endTod;
                              if (st == null || et == null) return;
                              final start = _toDateTime(st);
                              var end = _toDateTime(et);
                              if (end.isBefore(start)) end = end.add(const Duration(days: 1));
                              context.read<SuiviStore>().addSleep(start: start, end: end);
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sommeil enregistré')));
                              setState(() {
                                _startTod = null;
                                _endTod = null;
                                _notesCtrl.clear();
                              });
                            },
                            style: FilledButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), backgroundColor: cs.primary, foregroundColor: cs.onPrimary, elevation: 4, shadowColor: Colors.black.withValues(alpha: 0.18)),
                            child: const Text('Enregistrer le sommeil', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
