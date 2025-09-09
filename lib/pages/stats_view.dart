import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import 'package:lioby/data/suivi_store.dart';
import 'package:lioby/models/suivi_models.dart';
import 'package:lioby/models/suivi_visuals.dart';
import 'package:lioby/data/settings_store.dart';
import 'package:lioby/data/premium_store.dart';
import 'package:lioby/widgets/premium_banner.dart';
import 'package:lioby/pages/premium_page.dart';

import 'package:lioby/widgets/liquid_glass.dart';
import 'package:lioby/widgets/liquid_segmented_toggle.dart';
import 'package:lioby/widgets/rounded_checkbox_tile.dart';
import 'package:lioby/widgets/treatment_add_helpers.dart';
import 'package:lioby/widgets/liquid_modals.dart';
import 'package:lioby/widgets/suivi_inputs.dart';
import 'package:lioby/widgets/quick_add_modal.dart';

enum StatsPeriod { daily, weekly }

enum StatsKind { diapers, feeding, sleep }

class StatsView extends StatefulWidget {
  const StatsView({super.key, required this.events, required this.treatments, required this.treatmentChecksById});
  final List<SuiviEvent> events;
  final List<Treatment> treatments;
  final Map<String, List<TreatmentCheck>> treatmentChecksById;

  @override
  State<StatsView> createState() => StatsViewState();
}

class StatsViewState extends State<StatsView> {
  StatsPeriod _period = StatsPeriod.daily;
  StatsKind _selected = StatsKind.diapers;

  SuiviType _typeOf(StatsKind k) {
    switch (k) {
      case StatsKind.diapers:
        return SuiviType.couche;
      case StatsKind.feeding:
        return SuiviType.biberon;
      case StatsKind.sleep:
        return SuiviType.lit;
    }
  }

  Color _accentFor(StatsKind k) => SuiviVisuals.colorFor(_typeOf(k));
  String _emojiFor(StatsKind k) => SuiviVisuals.emojiFor(_typeOf(k));

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final onSurface = Theme.of(context).colorScheme.onSurface;

    final totals = _computeTotals(widget.events);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 56,
            width: double.infinity,
            child: Stack(children: [
              Center(child: Text('Statistiques', style: Theme.of(context).textTheme.displaySmall?.copyWith(color: Colors.black, fontWeight: FontWeight.w200, letterSpacing: -0.3))),
              Positioned(left: 0, top: 8, bottom: 8, child: _GlassSquareIconButton(icon: Icons.priority_high, tooltip: 'Seuil d\'alerte', onPressed: _openAlertThresholdDialog)),
              Positioned(right: 0, top: 8, bottom: 8, child: _GlassSquareIconButton(icon: Icons.download, tooltip: 'Télécharger', onPressed: _openExportDialog))
            ]),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 50,
            width: double.infinity,
            child: Consumer<PremiumStore>(builder: (context, premium, _) {
              return LiquidSegmentedToggle(
                leftLabel: 'Journalier',
                rightLabel: 'Hebdomadaire',
                index: _period == StatsPeriod.daily ? 0 : 1,
                onChanged: (i) {
                  final next = i == 0 ? StatsPeriod.daily : StatsPeriod.weekly;
                  if (next == StatsPeriod.weekly && !premium.canUseWeeklyStats) {
                    PremiumPage.open(context);
                    return;
                  }
                  setState(() => _period = next);
                },
                height: 50,
                gap: 10,
              );
            }),
          ),
          const SizedBox(height: 16),
          Consumer<PremiumStore>(builder: (context, premium, _) {
            if (!premium.isPremium) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: PremiumInlineBanner(message: 'Débloquez la vue hebdomadaire et l\'historique étendu avec Lioby Premium.'),
              );
            }
            return const SizedBox.shrink();
          }),
          Column(children: [
            _StatCard(
              title: 'Couches',
              value: _formatValue(totals.current[StatsKind.diapers]!, StatsKind.diapers),
              trend: _computeTrend(totals, StatsKind.diapers),
              warning: _isSignificantDrop(totals, StatsKind.diapers, context.watch<AppSettingsStore>().alertDropThresholdPercent),
              selected: _selected == StatsKind.diapers,
              onTap: () => setState(() => _selected = StatsKind.diapers),
              onQuickAdd: () => _openQuickAdd(StatsKind.diapers),
              compareLabel: _period == StatsPeriod.daily ? 'vs hier' : 'vs semaine dernière',
              accentColor: _accentFor(StatsKind.diapers),
              emoji: _emojiFor(StatsKind.diapers),
            ),
            const SizedBox(height: 12),
            _StatCard(
              title: 'Alimentation',
              value: _formatValue(totals.current[StatsKind.feeding]!, StatsKind.feeding),
              trend: _computeTrend(totals, StatsKind.feeding),
              warning: _isSignificantDrop(totals, StatsKind.feeding, context.watch<AppSettingsStore>().alertDropThresholdPercent),
              selected: _selected == StatsKind.feeding,
              onTap: () => setState(() => _selected = StatsKind.feeding),
              onQuickAdd: () => _openQuickAdd(StatsKind.feeding),
              compareLabel: _period == StatsPeriod.daily ? 'vs hier' : 'vs semaine dernière',
              accentColor: _accentFor(StatsKind.feeding),
              emoji: _emojiFor(StatsKind.feeding),
            ),
            const SizedBox(height: 12),
            _StatCard(
              title: 'Sommeil',
              value: _formatValue(totals.current[StatsKind.sleep]!, StatsKind.sleep),
              trend: _computeTrend(totals, StatsKind.sleep),
              warning: _isSignificantDrop(totals, StatsKind.sleep, context.watch<AppSettingsStore>().alertDropThresholdPercent),
              selected: _selected == StatsKind.sleep,
              onTap: () => setState(() => _selected = StatsKind.sleep),
              onQuickAdd: () => _openQuickAdd(StatsKind.sleep),
              compareLabel: _period == StatsPeriod.daily ? 'vs hier' : 'vs semaine dernière',
              accentColor: _accentFor(StatsKind.sleep),
              emoji: _emojiFor(StatsKind.sleep),
            ),
          ]),
          const SizedBox(height: 16),
          _DetailedChartCardWithMode(
            period: _period,
            kind: _selected,
            events: widget.events,
            onBarTap: _openBucketDetailsDialog,
            accentColor: _accentFor(_selected),
            emoji: _emojiFor(_selected),
          ),
          const SizedBox(height: 16),
          Consumer<PremiumStore>(builder: (context, premium, _) {
            final limit = premium.freeMaxTreatmentsPerChild;
            final reached = !premium.isPremium && widget.treatments.length >= limit;
            return Column(children: [
              if (reached)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: PremiumInlineBanner(message: 'Limite atteinte: ${limit} traitement en gratuit. Débloquez les traitements illimités.'),
                ),
              _TreatmentsCombinedCard(
                treatments: widget.treatments,
                treatmentChecksById: widget.treatmentChecksById,
                onAdd: () {
                  final can = premium.canAddTreatment(widget.treatments.length);
                  if (!can) {
                    PremiumPage.open(context);
                    return;
                  }
                  _openAddTreatmentDialog();
                },
                accentColor: _accentFor(_selected),
              ),
            ]);
          }),
          const SizedBox(height: 8),
          Center(
            child: Material(
              color: Colors.white,
              elevation: 4,
              surfaceTintColor: Colors.white,
              shadowColor: Colors.black.withValues(alpha: 0.12),
              shape: const StadiumBorder(),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Text(
                  'Conseil: touchez une barre du graphique pour voir le détail.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall?.copyWith(color: onSurface.withValues(alpha: 0.7)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openQuickAdd(StatsKind kind) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => QuickAddModal(kind: kind),
    );
  }

  Future<void> openFullAddDialog(StatsKind kind) async {
    Widget content;
    String title;
    switch (kind) {
      case StatsKind.diapers:
        title = 'Ajouter — ${SuiviVisuals.emojiFor(SuiviType.couche)} Couches';
        content = const Center(child: SizedBox(height: 420, width: 340, child: DiaperEntryWidget()));
        break;
      case StatsKind.feeding:
        title = 'Ajouter — ${SuiviVisuals.emojiFor(SuiviType.biberon)} Alimentation';
        content = const Center(child: SizedBox(height: 420, width: 340, child: FeedingEntryWidget()));
        break;
      case StatsKind.sleep:
        title = 'Ajouter — ${SuiviVisuals.emojiFor(SuiviType.lit)} Sommeil';
        content = const Center(child: SizedBox(height: 420, width: 340, child: SleepEntryWidget()));
        break;
    }

    await showDialog(
      context: context,
      builder: (ctx) => LiquidAlertDialog(
        title: Center(child: Text(title, textAlign: TextAlign.center)),
        content: content,
        actionsAlignment: MainAxisAlignment.center,
        usePlainWhite: true,
        actions: [TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Fermer'))],
      ),
    );
  }

  String _formatMins(int m) {
    if (m < 60) return '${m} min';
    final h = (m ~/ 60);
    final mm = (m % 60).toString().padLeft(2, '0');
    return '${h}h$mm';
  }


  Future<void> _openAddTreatmentDialog() async {
    final premium = context.read<PremiumStore>();
    final currentCount = context.read<SuiviStore>().treatments.length;
    if (!premium.canAddTreatment(currentCount)) {
      PremiumPage.open(context);
      return;
    }
    final nameCtrl = TextEditingController();
    int dosesPerDay = 1;
    int durationDays = 7;
    Color selectedColor = Colors.blue;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setState) {
        return AlertDialog(
          title: const Center(child: Text('Nouveau traitement', textAlign: TextAlign.center)),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameCtrl, autofocus: true, decoration: const InputDecoration(labelText: 'Nom du traitement')),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: LabeledStepper(label: 'Prises/jour', value: dosesPerDay, min: 1, max: 12, onChanged: (v) => setState(() => dosesPerDay = v))),
                  const SizedBox(width: 12),
                  Expanded(child: LabeledStepper(label: 'Durée (jours)', value: durationDays, min: 1, max: 365, onChanged: (v) => setState(() => durationDays = v))),
                ]),
                const SizedBox(height: 12),
                Align(alignment: Alignment.centerLeft, child: Text('Couleur', style: Theme.of(context).textTheme.labelLarge)),
                const SizedBox(height: 8),
                ColorPickerGrid(
                  colors: const [
                    Colors.blue,
                    Colors.green,
                    Colors.red,
                    Colors.orange,
                    Colors.purple,
                    Colors.teal,
                    Colors.pink,
                    Colors.brown,
                    Colors.indigo,
                    Colors.cyan,
                  ],
                  selected: selectedColor,
                  onSelect: (c) => setState(() => selectedColor = c),
                ),
                const SizedBox(height: 16),
                Consumer<SuiviStore>(builder: (ctx2, store, _) {
                  final list = store.treatments;
                  if (list.isEmpty) return const SizedBox.shrink();
                  return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Divider(height: 24),
                    Align(alignment: Alignment.centerLeft, child: Text('Traitements existants', style: Theme.of(ctx2).textTheme.labelLarge)),
                    const SizedBox(height: 8),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 240),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: list.length,
                        separatorBuilder: (_, __) => const Divider(height: 8),
                        itemBuilder: (ctx3, i) {
                          final t = list[i];
                          final subtitle = [
                            if ((t.dosesPerDay ?? 0) > 0) 'Prises/jour: ${t.dosesPerDay}',
                            if ((t.durationDays ?? 0) > 0) 'Durée: ${t.durationDays} j',
                          ].join(' • ');
                          return ListTile(
                            dense: true,
                            leading: CircleAvatar(radius: 10, backgroundColor: (t.color ?? Colors.grey).withValues(alpha: 0.9)),
                            title: Text(t.name, style: Theme.of(ctx3).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                            subtitle: subtitle.isEmpty ? null : Text(subtitle, style: Theme.of(ctx3).textTheme.bodySmall),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () async {
                                final confirm = await showDialog<bool>(
                                  context: ctx3,
                                  builder: (c) => AlertDialog(
                                    title: const Text('Supprimer le traitement ?'),
                                    content: Text('"${t.name}" sera supprimé.'),
                                    actionsAlignment: MainAxisAlignment.spaceBetween,
                                    actions: [
                                      TextButton(onPressed: () => Navigator.of(c).pop(false), child: const Text('Annuler')),
                                      FilledButton(
                                        style: FilledButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                                        onPressed: () => Navigator.of(c).pop(true),
                                        child: const Text('Supprimer'),
                                      ),
                                    ],
                                  ),
                                );
                                if (confirm == true) {
                                  await ctx2.read<SuiviStore>().deleteTreatment(t.id);
                                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Traitement supprimé')));
                                }
                              },
                            ),
                          );
                        },
                      ),
                    ),
                  ]);
                })
              ],
            ),
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                minimumSize: const Size(130, 44),
                padding: const EdgeInsets.symmetric(horizontal: 16),
              ),
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                minimumSize: const Size(130, 44),
                padding: const EdgeInsets.symmetric(horizontal: 16),
              ),
              onPressed: () {
                final name = nameCtrl.text.trim();
                if (name.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Veuillez saisir un nom')));
                  return;
                }
                Navigator.of(ctx).pop(true);
              },
              child: const Text('Ajouter'),
            ),
          ],
        );
      }),
    );

    if (ok == true) {
      final name = nameCtrl.text.trim();
      await Provider.of<SuiviStore>(context, listen: false).addTreatment(name, dosesPerDay: dosesPerDay, durationDays: durationDays, color: selectedColor);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Traitement ajouté')));
    }
  }

  _TotalsBundle _computeTotals(List<SuiviEvent> events) {
    final now = DateTime.now();
    DateTime start;
    DateTime end = now;
    DateTime prevStart;
    DateTime prevEnd;

    if (_period == StatsPeriod.daily) {
      start = DateTime(now.year, now.month, now.day);
      prevEnd = start;
      prevStart = prevEnd.subtract(const Duration(days: 1));
    } else {
      // Week: last 7 days up to now
      start = now.subtract(const Duration(days: 7));
      prevEnd = start;
      prevStart = prevEnd.subtract(const Duration(days: 7));
    }

    num currentDiapers = 0, currentFeeding = 0, currentSleep = 0;
    num prevDiapers = 0, prevFeeding = 0, prevSleep = 0;

    bool inRange(DateTime t, DateTime a, DateTime b) => !t.isBefore(a) && !t.isAfter(b);

    for (final e in events) {
      final v = _valueFor(e);
      if (inRange(e.time, start, end)) {
        switch (e.type) {
          case SuiviType.couche:
            currentDiapers += v;
            break;
          case SuiviType.biberon:
            currentFeeding += v;
            break;
          case SuiviType.allaitement:
            // Ignored in current totals to keep units consistent
            break;
          case SuiviType.lit:
            currentSleep += v;
            break;
        }
      } else if (inRange(e.time, prevStart, prevEnd)) {
        switch (e.type) {
          case SuiviType.couche:
            prevDiapers += v;
            break;
          case SuiviType.biberon:
            prevFeeding += v;
            break;
          case SuiviType.allaitement:
            // Ignored in previous totals to keep units consistent
            break;
          case SuiviType.lit:
            prevSleep += v;
            break;
        }
      }
    }

    return _TotalsBundle(
      current: {
        StatsKind.diapers: currentDiapers,
        StatsKind.feeding: currentFeeding,
        StatsKind.sleep: currentSleep,
      },
      previous: {
        StatsKind.diapers: prevDiapers,
        StatsKind.feeding: prevFeeding,
        StatsKind.sleep: prevSleep,
      },
    );
  }

  String _formatValue(num v, StatsKind k) {
    switch (k) {
      case StatsKind.diapers:
        return '${v.toInt()} /jour';
      case StatsKind.feeding:
        return '${v.toInt()} ml';
      case StatsKind.sleep:
        final mins = (v * 60).round();
        return _formatMins(mins);
    }
  }

  _Trend _computeTrend(_TotalsBundle totals, StatsKind kind) {
    final cur = totals.current[kind] ?? 0;
    final prev = totals.previous[kind] ?? 0;
    if (prev == 0) {
      if (cur == 0) return const _Trend(direction: 0, percent: 0);
      return const _Trend(direction: 1, percent: 100);
    }
    final diff = cur - prev;
    final pct = (diff / prev) * 100;
    return _Trend(direction: diff == 0 ? 0 : (diff > 0 ? 1 : -1), percent: pct);
  }

  bool _isSignificantDrop(_TotalsBundle totals, StatsKind kind, double thresholdPercent) {
    final t = _computeTrend(totals, kind);
    return t.direction < 0 && t.percent.abs() >= thresholdPercent;
  }

  void _openExportDialog() {
    final premium = context.read<PremiumStore>();
    if (!premium.isPremium) {
      PremiumPage.open(context);
      return;
    }
    bool couches = true;
    bool alim = true;
    bool sommeil = true;
    String periode = _period == StatsPeriod.daily ? '24h' : '7j';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setState) {
        return AlertDialog(
          title: const Center(child: Text('Exporter les données', textAlign: TextAlign.center)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RoundedCheckboxTile(title: 'Couches', value: couches, onChanged: (v) => setState(() => couches = v ?? false)),
              RoundedCheckboxTile(title: 'Alimentation', value: alim, onChanged: (v) => setState(() => alim = v ?? false)),
              RoundedCheckboxTile(title: 'Sommeil', value: sommeil, onChanged: (v) => setState(() => sommeil = v ?? false)),
              const SizedBox(height: 8),
              Row(children: [
                const Text('Période:'),
                const SizedBox(width: 12),
                DropdownButton<String>(
                  value: periode,
                  items: const [
                    DropdownMenuItem(value: '24h', child: Text('24h')),
                    DropdownMenuItem(value: '7j', child: Text('7 jours')),
                    DropdownMenuItem(value: '30j', child: Text('30 jours')),
                  ],
                  onChanged: (v) => setState(() => periode = v ?? '24h'),
                ),
              ])
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Annuler')),
            FilledButton(
              style: FilledButton.styleFrom(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                minimumSize: const Size(0, 44),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
              onPressed: () {
                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Export démarré...')));
              },
              child: const Text('Télécharger'),
            )
          ],
        );
      }),
    );
  }

  Future<void> _openAlertThresholdDialog() async {
    final settings = context.read<AppSettingsStore>();
    double value = settings.alertDropThresholdPercent;
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setState) {
        final onSurface = Theme.of(context).colorScheme.onSurface;
        return AlertDialog(
          title: const Center(child: Text('Seuil d\'alerte', textAlign: TextAlign.center)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Afficher l\'icône d\'alerte quand la baisse atteint au moins ${value.toStringAsFixed(0)}%.'),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      spreadRadius: 1,
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Slider(
                  value: value,
                  min: 0,
                  max: 100,
                  divisions: 20,
                  label: '${value.toStringAsFixed(0)}%',
                  onChanged: (v) => setState(() => value = v),
                ),
              ),
              const SizedBox(height: 4),
              Text('Astuce: 20% est un bon point de départ.', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: onSurface.withValues(alpha: 0.8))),
              const SizedBox(height: 16),
              Row(children: [
                TextButton(onPressed: () { setState(() => value = 25); }, child: const Text('Réinitialiser')),
                const Spacer(),
                TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Annuler')),
              ]),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: () async {
                    await settings.setAlertDropThresholdPercent(value);
                    if (context.mounted) Navigator.of(ctx).pop();
                  },
                  child: const Text('Enregistrer'),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  void _openBucketDetailsDialog(StatsKind kind, String bucketLabel, List<SuiviEvent> events) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Center(child: Text('Détails $bucketLabel', textAlign: TextAlign.center)),
        content: SizedBox(
          width: 360,
          child: events.isEmpty
              ? const Text('Aucune activité')
              : ListView.separated(
                  shrinkWrap: true,
                  itemCount: events.length,
                  separatorBuilder: (_, __) => const Divider(height: 8),
                  itemBuilder: (ctx, i) {
                    final e = events[i];
                    final time = TimeOfDay.fromDateTime(e.time);
                    final hh = time.hour.toString().padLeft(2, '0');
                    final mm = time.minute.toString().padLeft(2, '0');
                    final emoji = SuiviVisuals.emojiFor(e.type);
                    switch (e.type) {
                      case SuiviType.couche:
                        return ListTile(leading: Text(emoji, style: const TextStyle(fontSize: 18)), title: Text('Couche • $hh:$mm'), subtitle: Text(e.coucheKind ?? ''));
                      case SuiviType.biberon:
                        return ListTile(leading: Text(emoji, style: const TextStyle(fontSize: 18)), title: Text('Biberon • $hh:$mm'), subtitle: Text('${e.ml ?? 0} ml'));
                      case SuiviType.allaitement:
                        final l = e.nursingLeft?.inMinutes ?? 0;
                        final r = e.nursingRight?.inMinutes ?? 0;
                        String fmt(int mins) => _formatMins(mins);
                        final subtitle = (l > 0 || r > 0)
                            ? [if (l > 0) 'G: ${fmt(l)}', if (r > 0) 'D: ${fmt(r)}'].join(' • ')
                            : (() { final minsN = (e.nursingDuration?.inMinutes ?? 0); final side = e.nursingSide != null ? ' — ${e.nursingSide}' : ''; return '${_formatMins(minsN)}$side'; })();
                        return ListTile(leading: Text(emoji, style: const TextStyle(fontSize: 18)), title: Text('Allaitement • $hh:$mm'), subtitle: Text(subtitle));
                      case SuiviType.lit:
                        final mins = (e.sleepDuration?.inMinutes ?? 0);
                        return ListTile(leading: Text(emoji, style: const TextStyle(fontSize: 18)), title: Text('Sommeil • $hh:$mm'), subtitle: Text(_formatMins(mins)));
                    }
                  },
                ),
        ),
        actions: [TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Fermer'))],
      ),
    );
  }

  num _valueFor(SuiviEvent e) {
    switch (e.type) {
      case SuiviType.couche:
        return 1;
      case SuiviType.biberon:
        return (e.ml ?? 0).toDouble();
      case SuiviType.allaitement:
        return 0; // excluded from current charts
      case SuiviType.lit:
        return (e.sleepDuration?.inMinutes ?? 0) / 60.0;
    }
  }
}

class _TotalsBundle {
  const _TotalsBundle({required this.current, required this.previous});
  final Map<StatsKind, num> current;
  final Map<StatsKind, num> previous;
}

class _Trend {
  const _Trend({required this.direction, required this.percent});
  final int direction; // -1, 0, 1
  final double percent;
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.title,
    required this.value,
    required this.trend,
    required this.warning,
    required this.selected,
    required this.onTap,
    required this.onQuickAdd,
    required this.compareLabel,
    required this.accentColor,
    required this.emoji,
  });

  final String title;
  final String value;
  final _Trend trend;
  final bool warning;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onQuickAdd;
  final String compareLabel;
  final Color accentColor;
  final String emoji;

  @override
  Widget build(BuildContext context) {
    final onSurface = Theme.of(context).colorScheme.onSurface;
    final trendColor = trend.direction > 0
        ? Colors.green
        : trend.direction < 0
            ? Colors.red
            : onSurface.withValues(alpha: 0.6);
    return Material(
      color: Colors.white,
      elevation: 6,
      surfaceTintColor: Colors.white,
      shadowColor: Colors.black.withValues(alpha: 0.12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: selected ? accentColor : onSurface.withValues(alpha: 0.15), width: selected ? 3 : 1)), 
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(shape: BoxShape.circle, color: accentColor.withValues(alpha: 0.15)),
                child: Center(child: Text(emoji, style: TextStyle(fontSize: 18, color: accentColor))),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: Theme.of(context).textTheme.labelLarge?.copyWith(color: Colors.black)),
                  const SizedBox(height: 6),
                  Text(value, style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.black)),
                  const SizedBox(height: 6),
                  Row(children: [
                    Icon(trend.direction > 0 ? Icons.trending_up : trend.direction < 0 ? Icons.trending_down : Icons.trending_flat, color: trendColor, size: 18),
                    const SizedBox(width: 6),
                    Text('${trend.percent.abs().toStringAsFixed(0)}% $compareLabel', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: trendColor)),
                    if (warning) ...[
                      const SizedBox(width: 8),
                      const Icon(Icons.warning, color: Colors.red, size: 18),
                    ]
                  ])
                ]),
              ),
              _GlassSquareIconButton(icon: Icons.add, tooltip: 'Ajouter', onPressed: onQuickAdd)
            ],
          ),
        ),
      ),
    );
  }
}

class _Buckets {
  _Buckets({required this.labels, required this.values, required this.eventsByBucket});
  final List<String> labels;
  final List<double> values;
  final List<List<SuiviEvent>> eventsByBucket;
}

class _GlassSquareIconButton extends StatelessWidget {
  const _GlassSquareIconButton({required this.icon, required this.onPressed, this.tooltip});
  final IconData icon;
  final VoidCallback onPressed;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final btn = SizedBox(
      width: 44,
      height: 44,
      child: Material(
        color: Colors.transparent,
        child: LiquidGlassSurface(
          borderRadius: BorderRadius.circular(10),
          intensity: 20,
          tintAlpha: 0.20,
          strokeAlpha: 0.20,
          shadow: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: onPressed,
            child: Center(child: Icon(icon, color: Colors.black, size: 22)),
          ),
        ),
      ),
    );
    return tooltip == null ? btn : Tooltip(message: tooltip!, child: btn);
  }
}

class _GlassRoundedButton extends StatelessWidget {
  const _GlassRoundedButton({required this.icon, required this.label, required this.onPressed});
  static const double _kHeight = 48;
  final IconData icon;
  final String label;
  final VoidCallback onPressed;


  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: LiquidGlassSurface(
        borderRadius: BorderRadius.circular(12),
        intensity: 18,
        tintAlpha: 0.40,
        strokeAlpha: 0.25,
        shadow: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onPressed,
          child: Container(
            height: _kHeight,
            constraints: const BoxConstraints(minWidth: 140),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, color: Colors.black, size: 22),
              const SizedBox(width: 8),
              Text(label, style: Theme.of(context).textTheme.labelLarge?.copyWith(color: Colors.black, fontWeight: FontWeight.w700, fontSize: 16)),
            ]),
          ),
        ),
      ),
    );
  }
}



class _TreatmentsCombinedCard extends StatelessWidget {
  const _TreatmentsCombinedCard({required this.treatments, required this.treatmentChecksById, required this.onAdd, required this.accentColor});
  final List<Treatment> treatments;
  final Map<String, List<TreatmentCheck>> treatmentChecksById;
  final VoidCallback onAdd;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 6,
      surfaceTintColor: Colors.white,
      shadowColor: Colors.black.withValues(alpha: 0.12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Traitements', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            Center(child: _GlassRoundedButton(icon: Icons.add, label: 'Ajouter', onPressed: onAdd)),
          ]),
          const SizedBox(height: 8),
          if (treatments.isEmpty)
            const Text('Aucun traitement')
          else
            ...treatments.map((t) {
              final checks = treatmentChecksById[t.id] ?? const <TreatmentCheck>[];
              return ExpansionTile(
                backgroundColor: Colors.white,
                collapsedBackgroundColor: Colors.white,
                title: Text(t.name),
                subtitle: Text(checks.isEmpty ? 'Aucune prise' : '${checks.length} prises'),
                children: [
                  if (checks.isEmpty)
                    const ListTile(title: Text('Aucun historique'))
                  else
                    SizedBox(
                      height: 200,
                      child: ListView.separated(
                        itemCount: checks.length,
                        separatorBuilder: (_, __) => const Divider(height: 8),
                        itemBuilder: (ctx, i) {
                          final c = checks[i];
                          final dt = c.time;
                          final dd = '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
                          final hh = dt.hour.toString().padLeft(2, '0');
                          final mm = dt.minute.toString().padLeft(2, '0');
                          return ListTile(leading: const Icon(Icons.medication), title: Text(dd), subtitle: Text('$hh:$mm'));
                        },
                      ),
                    )
                ],
              );
            })
        ]),
      ),
    );
  }
}

// New: Detailed chart with mode switch (Colonnes / Ligne) for 24h
class _DetailedChartCardWithMode extends StatefulWidget {
  const _DetailedChartCardWithMode({required this.period, required this.kind, required this.events, required this.onBarTap, required this.accentColor, required this.emoji});
  final StatsPeriod period;
  final StatsKind kind;
  final List<SuiviEvent> events;
  final void Function(StatsKind kind, String bucketLabel, List<SuiviEvent> bucketEvents) onBarTap;
  final Color accentColor;
  final String emoji;

  @override
  State<_DetailedChartCardWithMode> createState() => _DetailedChartCardWithModeState();
}

enum _ChartMode { bars, line }

class _DetailedChartCardWithModeState extends State<_DetailedChartCardWithMode> {
  _ChartMode _mode = _ChartMode.bars;

  @override
  Widget build(BuildContext context) {
    final title = widget.period == StatsPeriod.daily ? 'Détails sur 24 heures' : 'Détails sur 7 jours';
    final buckets = _buildBuckets(widget.period, widget.kind, widget.events);

    return Card(
      color: Colors.white,
      elevation: 6,
      surfaceTintColor: Colors.white,
      shadowColor: Colors.black.withValues(alpha: 0.12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: widget.accentColor, width: 3)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
            Text(widget.emoji, style: const TextStyle(fontSize: 18))
          ]),
          const SizedBox(height: 12),
          if (widget.period == StatsPeriod.daily) ...[
            SizedBox(
              height: 44,
              width: double.infinity,
              child: LiquidSegmentedToggle(
                leftLabel: 'Colonnes',
                rightLabel: 'Ligne',
                index: _mode == _ChartMode.bars ? 0 : 1,
                onChanged: (i) => setState(() => _mode = i == 0 ? _ChartMode.bars : _ChartMode.line),
                height: 44,
                gap: 10,
              ),
            ),
            const SizedBox(height: 12),
          ],
          SizedBox(
            height: 220,
            child: widget.period == StatsPeriod.weekly || _mode == _ChartMode.bars
                ? _buildBarChart(context, buckets)
                : _buildLineChart(context, buckets),
          )
        ]),
      ),
    );
  }

  Widget _buildBarChart(BuildContext context, _Buckets buckets) {
    final groups = <BarChartGroupData>[];
    for (var i = 0; i < buckets.labels.length; i++) {
      final total = buckets.values[i];
      groups.add(BarChartGroupData(x: i, barRods: [BarChartRodData(toY: total, color: widget.accentColor, width: 18, borderRadius: const BorderRadius.vertical(top: Radius.circular(6)))]));
    }
    return BarChart(
      BarChartData(
        barGroups: groups,
        gridData: FlGridData(show: true, getDrawingHorizontalLine: (v) => FlLine(color: Colors.black.withValues(alpha: 0.08), strokeWidth: 1)),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, getTitlesWidget: (value, meta) {
            final i = value.toInt();
            final label = (i >= 0 && i < buckets.labels.length) ? buckets.labels[i] : '';
            return SideTitleWidget(space: 6, axisSide: meta.axisSide, child: Text(label, style: Theme.of(context).textTheme.bodySmall));
          })),
          leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 30, getTitlesWidget: (value, meta) {
            return SideTitleWidget(axisSide: meta.axisSide, child: Text(value.toInt().toString(), style: Theme.of(context).textTheme.bodySmall));
          })),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        barTouchData: BarTouchData(enabled: true, touchCallback: (event, response) {
          if (response == null || response.spot == null || !event.isInterestedForInteractions) return;
          final i = response.spot!.touchedBarGroupIndex;
          final label = buckets.labels[i];
          final bucketEvents = buckets.eventsByBucket[i];
          widget.onBarTap(widget.kind, label, bucketEvents);
        }),
      ),
    );
  }

  Widget _buildLineChart(BuildContext context, _Buckets buckets) {
    final spots = <FlSpot>[];
    for (var i = 0; i < buckets.values.length; i++) {
      spots.add(FlSpot(i.toDouble(), buckets.values[i]));
    }
    final maxY = (buckets.values.isEmpty ? 0 : buckets.values.reduce((a, b) => a > b ? a : b)) * 1.2;
    return LineChart(LineChartData(
      minX: 0,
      maxX: (buckets.labels.length - 1).toDouble(),
      minY: 0,
      maxY: maxY == 0 ? 1 : maxY,
      gridData: FlGridData(show: true, getDrawingHorizontalLine: (v) => FlLine(color: Colors.black.withValues(alpha: 0.08), strokeWidth: 1)),
      titlesData: FlTitlesData(
        bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, getTitlesWidget: (value, meta) {
          final i = value.round();
          final label = (i >= 0 && i < buckets.labels.length) ? buckets.labels[i] : '';
          return SideTitleWidget(space: 6, axisSide: meta.axisSide, child: Text(label, style: Theme.of(context).textTheme.bodySmall));
        })),
        leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 30, getTitlesWidget: (value, meta) {
          return SideTitleWidget(axisSide: meta.axisSide, child: Text(value.toInt().toString(), style: Theme.of(context).textTheme.bodySmall));
        })),
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      ),
      borderData: FlBorderData(show: false),
      lineBarsData: [
        LineChartBarData(
          spots: spots,
          isCurved: true,
          barWidth: 3,
          color: widget.accentColor,
          belowBarData: BarAreaData(show: true, color: widget.accentColor.withValues(alpha: 0.15)),
          dotData: const FlDotData(show: true),
        )
      ],
      lineTouchData: LineTouchData(
        handleBuiltInTouches: true,
        touchCallback: (event, response) {
          final spots = response?.lineBarSpots;
          if (spots == null || spots.isEmpty || !event.isInterestedForInteractions) return;
          final i = spots.first.x.round();
          if (i < 0 || i >= buckets.labels.length) return;
          final label = buckets.labels[i];
          final bucketEvents = buckets.eventsByBucket[i];
          widget.onBarTap(widget.kind, label, bucketEvents);
        },
      ),
    ));
  }

  _Buckets _buildBuckets(StatsPeriod period, StatsKind kind, List<SuiviEvent> events) {
    if (period == StatsPeriod.daily) {
      final labels = <String>[];
      final values = <double>[];
      final eventsByBucket = <List<SuiviEvent>>[];
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);
      for (int i = 0; i < 8; i++) {
        final start = startOfDay.add(Duration(hours: i * 3));
        final end = start.add(const Duration(hours: 3)).subtract(const Duration(milliseconds: 1));
        labels.add('${start.hour}h');
        final bucketEvents = events.where((e) => e.type == _mapKind(kind) && !e.time.isBefore(start) && !e.time.isAfter(end)).toList();
        final total = bucketEvents.fold<double>(0, (sum, e) => sum + _valueFor(e));
        values.add(total);
        eventsByBucket.add(bucketEvents);
      }
      return _Buckets(labels: labels, values: values, eventsByBucket: eventsByBucket);
    } else {
      final labels = <String>['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];
      final values = <double>[0, 0, 0, 0, 0, 0, 0];
      final eventsByBucket = List<List<SuiviEvent>>.generate(7, (_) => []);
      DateTime mondayOfThisWeek(DateTime d) {
        final weekday = d.weekday;
        return DateTime(d.year, d.month, d.day).subtract(Duration(days: weekday - 1));
      }
      final start = mondayOfThisWeek(DateTime.now());
      for (final e in events) {
        if (e.type != _mapKind(kind)) continue;
        final dayStart = DateTime(e.time.year, e.time.month, e.time.day);
        if (dayStart.isBefore(start) || dayStart.isAfter(start.add(const Duration(days: 6)))) continue;
        final idx = e.time.weekday - 1; // 0..6
        values[idx] += _valueFor(e);
        eventsByBucket[idx].add(e);
      }
      return _Buckets(labels: labels, values: values, eventsByBucket: eventsByBucket);
    }
  }

  SuiviType _mapKind(StatsKind k) {
    switch (k) {
      case StatsKind.diapers:
        return SuiviType.couche;
      case StatsKind.feeding:
        return SuiviType.biberon;
      case StatsKind.sleep:
        return SuiviType.lit;
    }
  }

  double _valueFor(SuiviEvent e) {
    switch (e.type) {
      case SuiviType.couche:
        return 1;
      case SuiviType.biberon:
        return (e.ml ?? 0).toDouble();
      case SuiviType.allaitement:
        return 0; // excluded from current charts
      case SuiviType.lit:
        return (e.sleepDuration?.inMinutes ?? 0) / 60.0;
    }
  }
}
