import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lioby/data/suivi_store.dart';
import 'package:lioby/widgets/liquid_modals.dart';
import 'package:lioby/pages/stats_view.dart';
import 'package:lioby/widgets/slider_pickers.dart';
import 'package:lioby/widgets/liquid_segmented_toggle.dart';
import 'package:lioby/widgets/nursing_chronometer.dart';

class QuickAddModal extends StatefulWidget {
  const QuickAddModal({super.key, required this.kind});
  final StatsKind kind;

  @override
  State<QuickAddModal> createState() => _QuickAddModalState();
}

class _QuickAddModalState extends State<QuickAddModal> {
  DateTime _selectedDateTime = DateTime.now();
  int _quickMl = 150;
  int _sleepMins = 60;
  // Feeding toggles
  int _feedTypeIndex = 0; // 0 = Biberon, 1 = Allaitement
  // Breastfeeding chronometer durations
  Duration _leftBf = Duration.zero;
  Duration _rightBf = Duration.zero;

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

  String _emojiFor(StatsKind k) {
    switch (k) {
      case StatsKind.diapers:
        return '🧷';
      case StatsKind.feeding:
        return '🍼';
      case StatsKind.sleep:
        return '🛏️';
    }
  }

  void _openFullAddDialog(StatsKind kind) {
    Navigator.pop(context);
    context.findAncestorStateOfType<StatsViewState>()?.openFullAddDialog(kind);
  }

  String _formatMins(int m) {
    if (m < 60) return '${m} min';
    final h = (m ~/ 60);
    final mm = (m % 60).toString().padLeft(2, '0');
    return '${h}h$mm';
  }

  @override
  Widget build(BuildContext context) {
    final store = context.read<SuiviStore>();
    final cs = Theme.of(context).colorScheme;
    final title = switch (widget.kind) { StatsKind.diapers => 'Couches', StatsKind.feeding => 'Alimentation', StatsKind.sleep => 'Sommeil' };
    final emoji = _emojiFor(widget.kind);

    return LiquidBottomSheetContainer(usePlainWhite: true,
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [Text('Ajout rapide — $title', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)), const Spacer(), Text(emoji, style: const TextStyle(fontSize: 22))]),
        const SizedBox(height: 16),
        // Date/time selector (tap to slide-select time)
        InkWell(
          onTap: _pickDateTime,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: cs.outline.withValues(alpha: 0.5)),
            ),
            child: Row(children: [
              Icon(Icons.calendar_today, size: 20, color: cs.primary),
              const SizedBox(width: 12),
              Text('${_selectedDateTime.day.toString().padLeft(2, '0')}/${_selectedDateTime.month.toString().padLeft(2, '0')}/${_selectedDateTime.year} à ${_selectedDateTime.hour.toString().padLeft(2, '0')}:${_selectedDateTime.minute.toString().padLeft(2, '0')}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
              const Spacer(),
              Icon(Icons.swipe, color: cs.outline),
            ]),
          ),
        ),
        const SizedBox(height: 16),
        if (widget.kind == StatsKind.diapers) ...[
          Row(children: [
            Expanded(child: QuickActionButton(label: '💧 Pipi', onPressed: () { Navigator.pop(context); store.addCouche(time: _selectedDateTime, kind: 'Pipi'); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Couche Pipi enregistrée'))); })),
            const SizedBox(width: 10),
            Expanded(child: QuickActionButton(label: '💩 Caca', onPressed: () { Navigator.pop(context); store.addCouche(time: _selectedDateTime, kind: 'Caca'); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Couche Caca enregistrée'))); })),
            const SizedBox(width: 10),
            Expanded(child: QuickActionButton(label: '💧💩 Mixte', onPressed: () { Navigator.pop(context); store.addCouche(time: _selectedDateTime, kind: 'Mixte'); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Couche Mixte enregistrée'))); })),
          ]),
        ] else if (widget.kind == StatsKind.feeding) ...[
          // Sliding toggle between Biberon and Allaitement
          LiquidSegmentedToggle(
            leftLabel: '🍼 Biberon',
            rightLabel: '🤱 Allaitement',
            index: _feedTypeIndex,
            onChanged: (i) => setState(() => _feedTypeIndex = i),
            height: 48,
          ),
          const SizedBox(height: 12),
          if (_feedTypeIndex == 0) ...[
            // Biberon: inline slider quantity + save
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: cs.outline.withValues(alpha: 0.3))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  Icon(Icons.local_drink, color: cs.primary),
                  const SizedBox(width: 10),
                  Text('Quantité', style: Theme.of(context).textTheme.labelLarge),
                  const Spacer(),
                  Text('$_quickMl ml', style: const TextStyle(fontWeight: FontWeight.w700)),
                ]),
                Slider(
                  value: (_quickMl - 30).toDouble(),
                  min: 0,
                  max: 270,
                  divisions: 27,
                  label: '$_quickMl ml',
                  onChanged: (v) => setState(() => _quickMl = 30 + v.round()),
                ),
                SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      store.addBiberon(time: _selectedDateTime, ml: _quickMl);
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Biberon $_quickMl ml enregistré')));
                    },
                    style: ElevatedButton.styleFrom(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black,
                      elevation: 3,
                      shadowColor: Colors.black.withValues(alpha: 0.12),
                    ),
                    child: const Text('Enregistrer'),
                  ),
                ),
              ]),
            ),
          ] else ...[
            // Allaitement: dual-side chronometer and save
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: cs.outline.withValues(alpha: 0.3))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  const Text('🤱', style: TextStyle(fontSize: 20)),
                  const SizedBox(width: 10),
                  Text('Allaitement', style: Theme.of(context).textTheme.labelLarge),
                ]),
                const SizedBox(height: 12),
                DualBreastChronometer(
                  onChanged: (l, r) => setState(() {
                    _leftBf = l;
                    _rightBf = r;
                  }),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () {
                      final total = _leftBf + _rightBf;
                      if (total.inSeconds <= 0) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lancez un chronomètre avant d\'enregistrer')));
                        return;
                      }
                      Navigator.pop(context);
                      final end = _selectedDateTime;
                      final start = end.subtract(total);
                      store.addAllaitementChrono(start: start, left: _leftBf, right: _rightBf);
                      final mins = total.inMinutes;
                      final h = mins ~/ 60;
                      final m = (mins % 60).toString().padLeft(2, '0');
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Allaitement ${h > 0 ? '${h}h$m' : '$m min'} enregistré')));
                    },
                    style: ElevatedButton.styleFrom(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black,
                      elevation: 3,
                      shadowColor: Colors.black.withValues(alpha: 0.12),
                    ),
                    child: const Text('Enregistrer'),
                  ),
                ),
              ]),
            ),
          ],
        ] else if (widget.kind == StatsKind.sleep) ...[ 
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: cs.outline.withValues(alpha: 0.3))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Icon(Icons.bedtime, color: cs.primary),
                const SizedBox(width: 10),
                Text('Durée', style: Theme.of(context).textTheme.labelLarge),
                const Spacer(),
                Text(_formatMins(_sleepMins), style: const TextStyle(fontWeight: FontWeight.w700)),
              ]),
              Slider(
                value: (_sleepMins / 5).toDouble(),
                min: 1, // 5 minutes
                max: 144, // 720 minutes (12h)
                divisions: 143,
                label: _formatMins(_sleepMins),
                onChanged: (v) => setState(() => _sleepMins = (v.round() * 5).clamp(5, 720)),
              ),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    final end = _selectedDateTime;
                    final start = end.subtract(Duration(minutes: _sleepMins));
                    store.addSleep(start: start, end: end);
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Sommeil ${_formatMins(_sleepMins)} enregistré')));
                  },
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black,
                    elevation: 3,
                    shadowColor: Colors.black.withValues(alpha: 0.12),
                  ),
                  child: const Text('Enregistrer'),
                ),
              ),
            ]),
          ),
        ],
        const SizedBox(height: 14),
        Align(
          alignment: Alignment.center,
          child: TextButton.icon(
            onPressed: () => _openFullAddDialog(widget.kind),
            icon: const Icon(Icons.tune),
            label: const Text("Plus d'options"),
          ),
        ),
      ]),
    );
  }
}

class QuickActionButton extends StatelessWidget {
  const QuickActionButton({super.key, required this.label, required this.onPressed});
  final String label;
  final VoidCallback onPressed;
  
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 64,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          elevation: 3,
          shadowColor: Colors.black.withValues(alpha: 0.16),
          padding: const EdgeInsets.symmetric(horizontal: 14)
        ),
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
      ),
    );
  }
}

class QuickActionChip extends StatelessWidget {
  const QuickActionChip({super.key, required this.label, required this.onPressed});
  final String label;
  final VoidCallback onPressed;
  
  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 3,
        shadowColor: Colors.black.withValues(alpha: 0.12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
    );
  }
}
