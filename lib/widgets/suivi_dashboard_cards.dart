import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:lioby/models/suivi_models.dart';
import 'package:lioby/data/suivi_store.dart';
import 'package:lioby/data/settings_store.dart';
import 'package:lioby/models/suivi_visuals.dart';

class DailyOverviewCard extends StatelessWidget {
  const DailyOverviewCard({super.key, this.selected});
  final SuiviType? selected;

  @override
  Widget build(BuildContext context) {
    return Consumer<SuiviStore>(builder: (context, store, _) {
      final settings = Provider.of<AppSettingsStore>(context);
      final now = DateTime.now();
      final current = DateRangeWindow.h24();
      final prevStart = now.subtract(const Duration(hours: 48));
      final prevEnd = now.subtract(const Duration(hours: 24));

      int countCouche(Iterable<SuiviEvent> list) => list.where((e) => e.type == SuiviType.couche).length;
      int sumMl(Iterable<SuiviEvent> list) => list.where((e) => e.type == SuiviType.biberon).fold(0, (s, e) => s + (e.ml ?? 0));
      double sumSleepH(Iterable<SuiviEvent> list) => list.where((e) => e.type == SuiviType.lit).fold<int>(0, (s, e) => s + (e.sleepDuration?.inMinutes ?? 0)) / 60.0;
      double sumNursingH(Iterable<SuiviEvent> list) => list.where((e) => e.type == SuiviType.allaitement).fold<int>(0, (s, e) {
        final l = e.nursingLeft?.inMinutes ?? 0;
        final r = e.nursingRight?.inMinutes ?? 0;
        final legacy = e.nursingDuration?.inMinutes ?? 0;
        return s + ((l + r) > 0 ? (l + r) : legacy);
      }) / 60.0;

      bool inRange(DateTime t, DateTime a, DateTime b) => !t.isBefore(a) && !t.isAfter(b);

      final events = store.events;
      final todayList = events.where((e) => current.contains(e.time));
      final yesterdayList = events.where((e) => inRange(e.time, prevStart, prevEnd));

      final couche = countCouche(todayList);
      final couchePrev = countCouche(yesterdayList);
      final ml = sumMl(todayList);
      final mlPrev = sumMl(yesterdayList);
      final sleep = sumSleepH(todayList);
      final sleepPrev = sumSleepH(yesterdayList);
      final nursing = sumNursingH(todayList);
      final nursingPrev = sumNursingH(yesterdayList);

      double trend(num cur, num prev) {
        if (prev == 0) return cur == 0 ? 0 : 100;
        final result = ((cur - prev) / prev) * 100;
        return result.isFinite ? result : 0;
      }

      final coucheTrend = trend(couche, couchePrev);
      final mlTrend = trend(ml, mlPrev);
      final sleepTrend = trend(sleep, sleepPrev);

      bool _categoryEnabled(SuiviType t) {
        switch (t) {
          case SuiviType.couche:
            return settings.notifCouche;
          case SuiviType.biberon:
            return settings.notifAlimentation;
          case SuiviType.allaitement:
            return settings.notifAlimentation;
          case SuiviType.lit:
            return settings.notifSommeil;
        }
      }

      bool _isAlert(double t) => t <= -settings.alertDropThresholdPercent;

      // If a selection is provided, show only the matching chart
      if (selected != null) {
        switch (selected!) {
          case SuiviType.couche:
            return SizedBox(
              height: 140,
              width: double.infinity,
              child: _FullWidthMetricChart(
                icon: Icons.baby_changing_station,
                emoji: SuiviVisuals.emojiFor(SuiviType.couche),
                color: Colors.blue,
                label: 'Couches',
                valueText: '$couche',
                trend: coucheTrend,
                series: _seriesToSpots(store.seriesFor(SuiviType.couche, current)),
                showAlert: settings.notificationsEnabled && _categoryEnabled(SuiviType.couche) && _isAlert(coucheTrend),
                alertText: 'Alerte ${coucheTrend.isNaN ? '' : '(${coucheTrend.toStringAsFixed(0)}%)'}',
              ),
            );
          case SuiviType.biberon:
            return SizedBox(
              height: 140,
              width: double.infinity,
              child: _FullWidthMetricChart(
                icon: Icons.local_drink,
                emoji: SuiviVisuals.emojiFor(SuiviType.biberon),
                color: Colors.green,
                label: 'Biberon',
                valueText: '${ml} ml',
                trend: mlTrend,
                series: _seriesToSpots(store.seriesFor(SuiviType.biberon, current)),
                showAlert: settings.notificationsEnabled && _categoryEnabled(SuiviType.biberon) && _isAlert(mlTrend),
                alertText: 'Alerte ${mlTrend.isNaN ? '' : '(${mlTrend.toStringAsFixed(0)}%)'}',
              ),
            );
          case SuiviType.allaitement:
            return SizedBox(
              height: 140,
              width: double.infinity,
              child: _FullWidthMetricChart(
                icon: Icons.favorite_border,
                emoji: SuiviVisuals.emojiFor(SuiviType.allaitement),
                color: Colors.pink,
                label: 'Allaitement',
                valueText: (() { final mins = (nursing * 60).round(); final h = mins ~/ 60; final m = (mins % 60).toString().padLeft(2, '0'); return h > 0 ? '${h}h$m' : '${m} min'; })(),
                trend: trend(nursing, nursingPrev),
                series: _seriesToSpots(store.seriesFor(SuiviType.allaitement, current)),
                showAlert: settings.notificationsEnabled && _categoryEnabled(SuiviType.allaitement) && _isAlert(trend(nursing, nursingPrev)),
                alertText: 'Alerte ${trend(nursing, nursingPrev).isNaN ? '' : '(${trend(nursing, nursingPrev).toStringAsFixed(0)}%)'}',
              ),
            );
          case SuiviType.lit:
            return SizedBox(
              height: 140,
              width: double.infinity,
              child: _FullWidthMetricChart(
                icon: Icons.bed,
                emoji: SuiviVisuals.emojiFor(SuiviType.lit),
                color: Colors.purple,
                label: 'Sommeil',
                valueText: (() { final mins = (sleep * 60).round(); final h = mins ~/ 60; final m = (mins % 60).toString().padLeft(2, '0'); return h > 0 ? '${h}h$m' : '${m} min'; })(),
                trend: sleepTrend,
                series: _seriesToSpots(store.seriesFor(SuiviType.lit, current)),
                showAlert: settings.notificationsEnabled && _categoryEnabled(SuiviType.lit) && _isAlert(sleepTrend),
                alertText: 'Alerte ${sleepTrend.isNaN ? '' : '(${sleepTrend.toStringAsFixed(0)}%)'}',
              ),
            );
        }
      }

      // Default: page-able view of all charts
      return SizedBox(
        height: 140,
        width: double.infinity,
        child: PageView(
          physics: const BouncingScrollPhysics(),
          children: [
            _FullWidthMetricChart(
              icon: Icons.baby_changing_station,
              emoji: SuiviVisuals.emojiFor(SuiviType.couche),
              color: Colors.blue,
              label: 'Couches',
              valueText: '$couche',
              trend: coucheTrend,
              series: _seriesToSpots(store.seriesFor(SuiviType.couche, current)),
              showAlert: settings.notificationsEnabled && _categoryEnabled(SuiviType.couche) && _isAlert(coucheTrend),
              alertText: 'Alerte ${coucheTrend.isNaN ? '' : '(${coucheTrend.toStringAsFixed(0)}%)'}',
            ),
            _FullWidthMetricChart(
              icon: Icons.local_drink,
              emoji: SuiviVisuals.emojiFor(SuiviType.biberon),
              color: Colors.green,
              label: 'Biberon',
              valueText: '${ml} ml',
              trend: mlTrend,
              series: _seriesToSpots(store.seriesFor(SuiviType.biberon, current)),
              showAlert: settings.notificationsEnabled && _categoryEnabled(SuiviType.biberon) && _isAlert(mlTrend),
              alertText: 'Alerte ${mlTrend.isNaN ? '' : '(${mlTrend.toStringAsFixed(0)}%)'}',
            ),
            _FullWidthMetricChart(
              icon: Icons.bed,
              emoji: SuiviVisuals.emojiFor(SuiviType.lit),
              color: Colors.purple,
              label: 'Sommeil',
              valueText: (() { final mins = (sleep * 60).round(); final h = mins ~/ 60; final m = (mins % 60).toString().padLeft(2, '0'); return h > 0 ? '${h}h$m' : '${m} min'; })(),
              trend: sleepTrend,
              series: _seriesToSpots(store.seriesFor(SuiviType.lit, current)),
              showAlert: settings.notificationsEnabled && _categoryEnabled(SuiviType.lit) && _isAlert(sleepTrend),
              alertText: 'Alerte ${sleepTrend.isNaN ? '' : '(${sleepTrend.toStringAsFixed(0)}%)'}',
            ),
          ],
        ),
      );
    });
  }

  List<FlSpot> _seriesToSpots(Map<DateTime, num> series) {
    if (series.isEmpty) return [];
    final keys = series.keys.toList()..sort();
    final start = keys.first.millisecondsSinceEpoch.toDouble();
    // Build spots with strictly increasing x values
    final List<FlSpot> spots = [];
    double? lastX;
    for (final k in keys) {
      final rawX = (k.millisecondsSinceEpoch - start).toDouble();
      final x = rawX.isFinite ? rawX : 0.0;
      final y = (series[k] ?? 0).toDouble();
      final yy = y.isFinite ? y : 0.0;
      if (lastX == null || x > lastX) {
        spots.add(FlSpot(x, yy));
        lastX = x;
      } else if (x == lastX) {
        // If duplicate x occurs, slightly nudge to keep monotonic order
        lastX = lastX + 0.0001;
        spots.add(FlSpot(lastX, yy));
      } // if x < lastX, skip to preserve order
    }
    return spots;
  }
}

class _FullWidthMetricChart extends StatelessWidget {
  const _FullWidthMetricChart({
    required this.icon,
    this.emoji,
    required this.color,
    required this.label,
    required this.valueText,
    required this.trend,
    required this.series,
    this.showAlert = false,
    this.alertText,
  });
  final IconData icon;
  final String? emoji;
  final Color color;
  final String label;
  final String valueText;
  final double trend;
  final List<FlSpot> series;
  final bool showAlert;
  final String? alertText;

  @override
  Widget build(BuildContext context) {
    final onSurface = Theme.of(context).colorScheme.onSurface;
    final cs = Theme.of(context).colorScheme;
    final trendColor = trend >= 0 ? Colors.green : Colors.red;
    final trendPrefix = trend >= 0 ? '+' : '';
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(color: color.withValues(alpha: 0.15), shape: BoxShape.circle),
          child: Center(child: emoji != null ? Text(emoji!, style: const TextStyle(fontSize: 16)) : Icon(icon, color: color, size: 16)),
        ),
        const SizedBox(width: 8),
        Flexible(child: Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          Text(label, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: onSurface.withValues(alpha: 0.7)), softWrap: false, overflow: TextOverflow.ellipsis),
          Text(valueText, style: Theme.of(context).textTheme.titleMedium?.copyWith(color: onSurface)),
          Text('$trendPrefix${trend.isNaN ? '0' : trend.toStringAsFixed(0)}%', style: Theme.of(context).textTheme.labelMedium?.copyWith(color: trendColor)),
        ])),
      ]),
      const SizedBox(height: 0),
      Transform.translate(
        offset: const Offset(0, -12),
        child: Stack(children: [
          SizedBox(height: 90, width: double.infinity, child: _Sparkline(series: series, color: color)),
          if (showAlert)
            Positioned(
              right: 8,
              top: 8,
              child: _ChartAlertBadge(text: alertText ?? 'Alerte', color: cs.error, fg: cs.onError),
            ),
        ]),
      ),
    ]);
  }
}

class _ChartAlertBadge extends StatelessWidget {
  const _ChartAlertBadge({required this.text, required this.color, required this.fg});
  final String text;
  final Color color;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10), border: Border.all(color: color.withValues(alpha: 0.7))),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.error_outline, size: 16, color: color),
          const SizedBox(width: 6),
          Text(text, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: Colors.black), softWrap: false, overflow: TextOverflow.ellipsis),
        ]),
      ),
    );
  }
}

class _Sparkline extends StatelessWidget {
  const _Sparkline({required this.series, required this.color});
  final List<FlSpot> series;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (series.isEmpty || series.length < 2) {
      return Container(decoration: BoxDecoration(color: color.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(6)));
    }
    final validSeries = series.where((spot) => spot.y.isFinite && !spot.y.isNaN && spot.x.isFinite && !spot.x.isNaN).toList()..sort((a, b) => a.x.compareTo(b.x));
    if (validSeries.length < 2) {
      return Container(decoration: BoxDecoration(color: color.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(6)));
    }
    final maxY = validSeries.map((e) => e.y).fold<double>(0, (p, c) => c > p ? c : p);
    final minY = validSeries.map((e) => e.y).fold<double>(double.infinity, (p, c) => c < p ? c : p);
    double range = maxY - (minY.isFinite ? minY : 0);
    if (range <= 0 || !range.isFinite) range = 1.0;
    final normalized = <FlSpot>[];
    double? lastX;
    for (final s in validSeries) {
      double normalizedY = (s.y - (minY.isFinite ? minY : 0)) / range;
      if (!normalizedY.isFinite) normalizedY = 0.5;
      var nx = s.x;
      if (lastX != null && nx <= lastX) nx = lastX + 0.0001;
      normalized.add(FlSpot(nx, normalizedY.clamp(0.0, 1.0)));
      lastX = nx;
    }
    if (normalized.length < 2) {
      return Container(decoration: BoxDecoration(color: color.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(6)));
    }
    final values = normalized.map((e) => e.y.clamp(0.0, 1.0)).toList();
    final strokeWidth = values.length <= 8 ? 10.0 : (values.length <= 16 ? 8.0 : 6.0);
    // Add small horizontal margins to avoid cutting the round stroke caps at the edges
    final double xFirst = normalized.first.x;
    final double xLast = normalized.last.x;
    final double xPad = ((xLast - xFirst).abs() * 0.02) + 0.0005;
    return Container(
      decoration: BoxDecoration(color: color.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(6)),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: LineChart(
        LineChartData(
          gridData: const FlGridData(show: false),
          titlesData: const FlTitlesData(show: false),
          borderData: FlBorderData(show: false),
          lineTouchData: const LineTouchData(enabled: false),
          clipData: const FlClipData.none(),
          minX: xFirst - xPad,
          maxX: xLast + xPad,
          minY: 0,
          maxY: 1,
          lineBarsData: [
            LineChartBarData(spots: normalized, isCurved: true, color: Colors.black.withValues(alpha: 0.12), barWidth: strokeWidth + 2, isStrokeCapRound: true, dotData: const FlDotData(show: false)),
            LineChartBarData(spots: normalized, isCurved: true, color: color, barWidth: strokeWidth, isStrokeCapRound: true, dotData: const FlDotData(show: false), belowBarData: BarAreaData(show: true, gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [color.withValues(alpha: 0.18), color.withValues(alpha: 0.00)]))),
          ],
        ),
      ),
    );
  }
}

class RecentActivitiesCard extends StatelessWidget {
  const RecentActivitiesCard({super.key});

  @override
  Widget build(BuildContext context) {
    final onSurface = Theme.of(context).colorScheme.onSurface;
    return Consumer<SuiviStore>(builder: (context, store, _) {
      final items = [...store.events]..sort((a, b) => b.time.compareTo(a.time));
      final last4 = items.take(4).toList();
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Activité récente', style: Theme.of(context).textTheme.titleMedium?.copyWith(color: onSurface)),
        const SizedBox(height: 4),
        Text('Voir un historique des suivis enregistrés', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: onSurface.withValues(alpha: 0.6))),
        const SizedBox(height: 12),
        if (last4.isEmpty)
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 160),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Theme.of(context).scaffoldBackgroundColor, borderRadius: BorderRadius.circular(12)),
              child: Text('Aucune activité récente', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: onSurface.withValues(alpha: 0.7))),
            ),
          )
        else
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 220),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ...last4.map((e) => Padding(padding: const EdgeInsets.only(bottom: 8), child: _RecentActivityTile(event: e))),
              ],
            ),
          ),
      ]);
    });
  }
}

class _RecentActivityTile extends StatelessWidget {
  const _RecentActivityTile({required this.event});
  final SuiviEvent event;

  String _titleFor(SuiviEvent e) {
    switch (e.type) {
      case SuiviType.couche:
        return 'Couche';
      case SuiviType.biberon:
        return 'Biberon';
      case SuiviType.allaitement:
        return 'Allaitement';
      case SuiviType.lit:
        return 'Sommeil';
    }
  }

  String _detailFor(SuiviEvent e) {
    switch (e.type) {
      case SuiviType.couche:
        return e.coucheKind ?? '';
      case SuiviType.biberon:
        return e.ml != null ? '${e.ml} ml' : '';
      case SuiviType.allaitement:
        final l = e.nursingLeft?.inMinutes ?? 0;
        final r = e.nursingRight?.inMinutes ?? 0;
        if (l > 0 || r > 0) {
          String fmt(int mins) {
            final h = mins ~/ 60;
            final m = (mins % 60).toString().padLeft(2, '0');
            return h > 0 ? '${h}h$m' : '$m min';
          }
          final parts = <String>[];
          if (l > 0) parts.add('G: ${fmt(l)}');
          if (r > 0) parts.add('D: ${fmt(r)}');
          return parts.join(' • ');
        }
        // Legacy fallback
        final d = e.nursingDuration;
        if (d == null) return e.nursingSide ?? '';
        final h = d.inHours;
        final m = d.inMinutes % 60;
        final dur = h > 0 ? '${h}h${m.toString().padLeft(2, '0')}' : '${m} min';
        final side = e.nursingSide != null ? ' — ${e.nursingSide}' : '';
        return '$dur$side';
      case SuiviType.lit:
        final d = e.sleepDuration;
        if (d == null) return '';
        final h = d.inHours;
        final m = d.inMinutes % 60;
        if (h > 0 && m > 0) return '${h}h${m.toString().padLeft(2, '0')}';
        if (h > 0) return '${h}h';
        return '${m} min';
    }
  }

  String _formatWhen(DateTime dt) {
    final now = DateTime.now();
    final isToday = dt.year == now.year && dt.month == now.month && dt.day == now.day;
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    if (isToday) return '$hh:$mm';
    final dd = dt.day.toString().padLeft(2, '0');
    final mo = dt.month.toString().padLeft(2, '0');
    return '$dd/$mo $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final onSurface = Theme.of(context).colorScheme.onSurface;
    final emoji = SuiviVisuals.emojiFor(event.type);
    return Container(
      decoration: BoxDecoration(color: Theme.of(context).scaffoldBackgroundColor, borderRadius: BorderRadius.circular(12), border: Border.all(color: onSurface.withValues(alpha: 0.2))),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          Container(width: 36, height: 36, decoration: BoxDecoration(color: onSurface.withValues(alpha: 0.06), shape: BoxShape.circle), child: Center(child: Text(emoji, style: const TextStyle(fontSize: 18)))),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_titleFor(event), style: Theme.of(context).textTheme.titleSmall?.copyWith(color: onSurface)),
            const SizedBox(height: 2),
            Text(_detailFor(event), style: Theme.of(context).textTheme.bodySmall?.copyWith(color: onSurface.withValues(alpha: 0.7)), softWrap: true, overflow: TextOverflow.ellipsis),
          ])),
          const SizedBox(width: 12),
          Text(_formatWhen(event.time), style: Theme.of(context).textTheme.bodySmall?.copyWith(color: onSurface.withValues(alpha: 0.6))),
        ]),
      ),
    );
  }
}
