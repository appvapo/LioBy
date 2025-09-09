import 'dart:math' as math;
import 'package:flutter/foundation.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lioby/widgets/section_containers.dart';

import 'package:lioby/data/suivi_store.dart';
import 'package:lioby/models/suivi_models.dart';
import 'package:lioby/models/suivi_visuals.dart';
import 'package:lioby/widgets/liquid_glass.dart';
import 'package:lioby/widgets/liquid_modals.dart';
import 'package:lioby/widgets/suivi_dashboard_cards.dart';
import 'package:lioby/data/settings_store.dart';
import 'package:lioby/widgets/liquid_segmented_toggle.dart';
import 'package:lioby/widgets/nursing_chronometer.dart';
import 'package:lioby/data/premium_store.dart';
import 'package:lioby/pages/premium_page.dart';

class SuiviPage extends StatefulWidget {
  const SuiviPage({super.key});

  @override
  State<SuiviPage> createState() => _SuiviPageState();
}

class _SuiviPageState extends State<SuiviPage> {
  SuiviType? _inlineType;
  SuiviType _selectedType = SuiviType.couche;

  void _toggleInlinePanel(SuiviType type) => setState(() => _inlineType = _inlineType == type ? null : type);

  void _openNotifSheet() {
    final premium = context.read<PremiumStore>();
    if (!premium.canUseNotifications) {
      PremiumPage.open(context);
      return;
    }
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => LiquidBottomSheetContainer(usePlainWhite: true, child: const _SuiviNotificationsSheet()),
    );
  }

  double _dragProgress = 0.0; // 0..1
  bool _isDragging = false;

  @override
  Widget build(BuildContext context) {
    final bool panelOpen = _inlineType != null || _isDragging;
    final double dimOpacity = panelOpen ? 0.25 : 1.0;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Dim header when panel open or dragging
            AbsorbPointer(absorbing: panelOpen, child: AnimatedOpacity(opacity: dimOpacity, duration: const Duration(milliseconds: 200), child: Column(children: [
              PageTitleContainer(
                title: 'Suivi',
                trailing: SizedBox(
                  width: 40,
                  height: 40,
                  child: Material(
                    elevation: 6,
                    shadowColor: Colors.black.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                    color: Colors.transparent,
                    child: LiquidGlassSurface(
                      borderRadius: BorderRadius.circular(12),
                      intensity: 18,
                      tintAlpha: 0.40,
                      strokeAlpha: 0.30,
                      shadow: true,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          final premium = context.read<PremiumStore>();
                          if (!premium.canUseNotifications) {
                            PremiumPage.open(context);
                            return;
                          }
                          _openNotifSheet();
                        },
                        child: const Center(child: Icon(Icons.notifications_none, color: Colors.black)),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 72),
            ]))),
            // Add-suivi: display three square buttons without outer container (always bright)
            Column(children: [
              _SuiviQuickActionsSquares(
                onPick: _toggleInlinePanel,
                onSelected: (t) => setState(() => _selectedType = t),
                onDragStart: (t) {
                  setState(() {
                    _isDragging = true;
                    _inlineType ??= t; // prepare the panel with current type
                    _dragProgress = 0.0;
                  });
                },
                onDragUpdate: (p) {
                  setState(() => _dragProgress = p.clamp(0.0, 1.0));
                },
                onDragEnd: (commit) {
                  setState(() {
                    _isDragging = false;
                    if (commit) {
                      _inlineType = _inlineType ?? _selectedType;
                      _dragProgress = 1.0;
                    } else {
                      _dragProgress = 0.0;
                      _inlineType = null;
                    }
                  });
                },
              ),
              // Drag-following inline panel reveal
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                switchInCurve: Curves.easeOut,
                switchOutCurve: Curves.easeIn,
                child: (_inlineType == null && !_isDragging)
                    ? const SizedBox.shrink()
                    : Padding(
                        key: ValueKey(_inlineType ?? _selectedType),
                        padding: const EdgeInsets.only(top: 12),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.black.withValues(alpha: 0.12)),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Theme(
                              data: Theme.of(context).copyWith(
                                colorScheme: Theme.of(context).colorScheme.copyWith(surface: Colors.white, onSurface: Colors.black),
                                textTheme: Theme.of(context).textTheme.apply(bodyColor: Colors.black, displayColor: Colors.black),
                                iconTheme: const IconThemeData(color: Colors.black),
                                inputDecorationTheme: const InputDecorationTheme(labelStyle: TextStyle(color: Colors.black), hintStyle: TextStyle(color: Colors.black54)),
                              ),
                              child: ClipRect(
                                child: Align(
                                  alignment: Alignment.topCenter,
                                  heightFactor: _isDragging ? (_dragProgress.clamp(0.001, 1.0)) : 1.0,
                                  child: SuiviEntryInline(
                                    type: (_inlineType ?? _selectedType),
                                    onClose: () => setState(() {
                                      _inlineType = null;
                                      _dragProgress = 0.0;
                                      _isDragging = false;
                                    }),
                                    onSaved: () => setState(() {
                                      _inlineType = null;
                                      _dragProgress = 0.0;
                                      _isDragging = false;
                                    }),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
              ),
            ]),
            const SizedBox(height: 56),
            // Dim rest of content when panel open
            AbsorbPointer(absorbing: panelOpen, child: AnimatedOpacity(opacity: dimOpacity, duration: const Duration(milliseconds: 200), child: Column(children: [
              DailyOverviewCard(selected: _selectedType),
              const SizedBox(height: 16),
              RoundedSection(padding: const EdgeInsets.all(12), child: _TreatmentChecklistSection()),
              const SizedBox(height: 16),
              RoundedSection(child: RecentActivitiesCard()),
            ]))),
          ],
        ),
      ),
    );
  }
}


class _TreatmentChecklistSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final titleStyle = Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.black);
    return Consumer<SuiviStore>(
      builder: (context, store, _) {
        final items = store.treatments;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [Expanded(child: Text('Traitements', style: titleStyle))]),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 120),
              child: items.isEmpty
                  ? const _EmptyTreatmentsHint()
                  : GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 1.0,
                      ),
                      itemCount: items.length,
                      itemBuilder: (context, i) {
                        final t = items[i];
                        return _TreatmentSquareTile(treatmentId: t.id, name: t.name, color: t.color);
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _TreatmentSquareTile extends StatelessWidget {
  const _TreatmentSquareTile({required this.treatmentId, required this.name, this.color});
  final String treatmentId;
  final String name;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final store = Provider.of<SuiviStore>(context);
    final today = DateRangeWindow.h24();
    final todayCount = store.treatmentChecksCount(treatmentId, today);
    final treatment = store.getTreatmentById(treatmentId);
    final int? limit = treatment?.dosesPerDay;
    final bool hasLimit = limit != null && limit > 0;
    final bool atOrOverLimit = hasLimit && todayCount >= limit;

    final accent = color ?? Colors.blue;
    final borderColor = atOrOverLimit ? Colors.red : accent.withValues(alpha: 0.5);

    void onTap() {
      if (atOrOverLimit) {
        final msg = hasLimit ? 'Limite quotidienne atteinte (max $limit/jour)' : 'Limite quotidienne atteinte';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
        return;
      }
      Provider.of<SuiviStore>(context, listen: false).setTreatmentChecked(treatmentId, true);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Prise « $name » enregistrée')));
    }

    final content = Stack(children: [
      // Border and background
      Positioned.fill(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: atOrOverLimit ? Colors.red : Colors.black.withValues(alpha: 0.18)),
          ),
        ),
      ),
      // Top color dot
      Positioned(top: 6, left: 0, right: 0, child: Center(child: Container(width: 10, height: 10, decoration: BoxDecoration(shape: BoxShape.circle, color: accent, border: Border.all(color: borderColor.withValues(alpha: 0.0), width: 0))))),
      // Warning badge
      if (atOrOverLimit)
        Positioned(top: 6, right: 6, child: Icon(Icons.error, color: Colors.red, size: 18)),
      // Center content
      Center(
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  name,
                  textAlign: TextAlign.center,
                  softWrap: true,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 2,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.black, fontWeight: FontWeight.w600, fontSize: (Theme.of(context).textTheme.bodyMedium?.fontSize ?? 14) + 1.0),
                ),
              ),
              const SizedBox(height: 8),
              if (hasLimit)
                Text(
                  '${todayCount}/${limit}',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(color: Colors.black, fontWeight: FontWeight.w700),
                )
              else if (todayCount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(10)),
                  child: Text('x$todayCount', style: Theme.of(context).textTheme.labelMedium?.copyWith(color: Colors.black, fontWeight: FontWeight.w600)),
                ),
            ],
          ),
        ),
      ),
    ]);

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final List<BoxShadow> shadow = isDark
        ? [
            BoxShadow(color: Colors.black.withValues(alpha: 0.5), blurRadius: 18, offset: const Offset(0, 8)),
          ]
        : [
            BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 12, offset: const Offset(0, 6)),
            BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 2, offset: const Offset(0, 1)),
          ];

    final tile = ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          splashColor: Colors.black.withValues(alpha: 0.05),
          highlightColor: Colors.black.withValues(alpha: 0.02),
          child: AspectRatio(aspectRatio: 1, child: content),
        ),
      ),
    );

    final shadowed = DecoratedBox(decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), boxShadow: shadow), child: tile);

    return hasLimit ? Tooltip(message: atOrOverLimit ? 'Limite atteinte: $todayCount/${limit}' : 'Objectif: $todayCount/${limit}', child: shadowed) : shadowed;
  }
}

class _EmptyTreatmentsHint extends StatelessWidget {
  const _EmptyTreatmentsHint();
  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text('Aucun traitement. Ajoutez vos traitements depuis l’onglet Statistiques.', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: color)),
    );
  }
}


class _SuiviQuickActionsCompact extends StatefulWidget {
  const _SuiviQuickActionsCompact({required this.onAdd});
  final ValueChanged<SuiviType> onAdd;

  @override
  State<_SuiviQuickActionsCompact> createState() => _SuiviQuickActionsCompactState();
}

class _SuiviQuickActionsCompactState extends State<_SuiviQuickActionsCompact> {
  SuiviType _current = SuiviType.biberon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: SegmentedButton<SuiviType>(
            segments: const [
              ButtonSegment(value: SuiviType.couche, icon: Icon(Icons.baby_changing_station, color: Colors.black)),
              ButtonSegment(value: SuiviType.biberon, icon: Icon(Icons.local_drink, color: Colors.black)),
              ButtonSegment(value: SuiviType.lit, icon: Icon(Icons.bed, color: Colors.black)),
            ],
            selected: {_current},
            onSelectionChanged: (s) => setState(() => _current = s.first),
            showSelectedIcon: false,
          ),
        ),
        const SizedBox(width: 12),
        OutlinedButton.icon(
          onPressed: () => widget.onAdd(_current),
          icon: const Icon(Icons.add, color: Colors.black, size: 18),
          label: const Text('Ajouter', style: TextStyle(color: Colors.black)),
          style: OutlinedButton.styleFrom(side: BorderSide(color: Colors.black.withValues(alpha: 0.2))),
        ),
      ],
    );
  }
}

class _SuiviQuickActionsSquares extends StatefulWidget {
  const _SuiviQuickActionsSquares({required this.onPick, this.onSelected, this.onDragStart, this.onDragUpdate, this.onDragEnd});
  final ValueChanged<SuiviType> onPick;
  final ValueChanged<SuiviType>? onSelected;
  final ValueChanged<SuiviType>? onDragStart;
  final void Function(double progress)? onDragUpdate; // 0..1 upward progress
  final void Function(bool commit)? onDragEnd; // commit true to fully open

  @override
  State<_SuiviQuickActionsSquares> createState() => _SuiviQuickActionsSquaresState();
}

class _SuiviQuickActionsSquaresState extends State<_SuiviQuickActionsSquares> {
  late final PageController _controller;
  int _index = 0; // Start on the first item (Couche) by default
  bool _pulse = false;
  int _pulseIndex = -1;
  double _dragDy = 0.0;
  double _lastProgress = 0.0;

  final List<_QuickItem> _items = const [
    _QuickItem(type: SuiviType.couche, emoji: '🧷', label: 'Couche', tooltip: 'Suivi couche'),
    _QuickItem(type: SuiviType.biberon, emoji: '🍼', label: 'Alimentation', tooltip: 'Suivi alimentation'),
    _QuickItem(type: SuiviType.lit, emoji: '🛏️', label: 'Sommeil', tooltip: 'Suivi sommeil'),
  ];

  @override
  void initState() {
    super.initState();
    _controller = PageController(viewportFraction: 1.0, initialPage: _index);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _showArrows => false;

  void _go(int delta) {
    final next = (_index + delta).clamp(0, _items.length - 1);
    _controller.animateToPage(next, duration: const Duration(milliseconds: 280), curve: Curves.easeOut);
  }

  void _triggerPulseAt(int i) async {
    setState(() {
      _pulse = true;
      _pulseIndex = i;
    });
    await Future.delayed(const Duration(milliseconds: 140));
    if (!mounted) return;
    setState(() => _pulse = false);
  }

  @override
  Widget build(BuildContext context) {
    final borderColor = Colors.black.withValues(alpha: 0.12);
    final labelStyle = Theme.of(context).textTheme.labelMedium?.copyWith(color: Colors.black);
    final width = MediaQuery.of(context).size.width;
    final double side = math.min(180, width * 0.6);

    double _progressFromDrag(double dy) {
      // Negative dy (drag up) increases progress. 260 px drag => full open.
      final double kDistance = 260.0;
      final double p = (-dy) / kDistance;
      return p.clamp(0.0, 1.0);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: side,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) {
                    final List<Widget> ghosts = [];
                    final double page = (_controller.hasClients && _controller.position.haveDimensions)
                        ? (_controller.page ?? _index.toDouble())
                        : _index.toDouble();
                    for (int i = 0; i < _items.length; i++) {
                      final double diff = i - page;
                      if (diff.abs() > 0.001 && diff.abs() <= 1.5) {
                        final double scale = 0.94 - (diff.abs() * 0.04);
                        final double rotation = diff.sign * 0.08;
                        final double dx = diff * side * 0.14;
                        final double dy = 2 + (diff.abs() * 4);
                        final double opacity = (0.58 - (diff.abs() * 0.10)).clamp(0.0, 1.0);
                        ghosts.add(
                          IgnorePointer(
                            child: Center(
                              child: Opacity(
                                opacity: opacity,
                                child: Transform.translate(
                                  offset: Offset(dx, dy),
                                  child: Transform.rotate(
                                    angle: rotation,
                                    child: Transform.scale(
                                      scale: scale,
                                      child: Container(
                                        width: side,
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(12),
                                          boxShadow: [
                                            BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 10, offset: Offset(0, 4)),
                                          ],
                                        ),
                                        child: _SquareActionTile(
                                          emoji: _items[i].emoji,
                                          tooltip: _items[i].tooltip,
                                          onTap: () {},
                                          border: Border.all(color: Colors.black.withValues(alpha: 0.18)),
                                          radius: BorderRadius.circular(12),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }
                    }
                    return Stack(children: ghosts);
                  },
                ),
              ),
              PageView.builder(
                controller: _controller,
                onPageChanged: (i) {
                  setState(() => _index = i);
                  widget.onSelected?.call(_items[i].type);
                },
                itemCount: _items.length,
                itemBuilder: (context, i) {
                  final item = _items[i];
                  return Center(
                    child: AnimatedScale(
                      scale: (_pulse && _pulseIndex == i) ? 1.06 : 1.0,
                      duration: const Duration(milliseconds: 160),
                      curve: Curves.easeOut,
                      child: SizedBox(
                        width: side,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onVerticalDragStart: (_) {
                            _dragDy = 0.0;
                            _lastProgress = 0.0;
                            widget.onDragStart?.call(item.type);
                          },
                          onVerticalDragUpdate: (d) {
                            _dragDy += d.delta.dy; // accumulate
                            _lastProgress = _progressFromDrag(_dragDy);
                            widget.onDragUpdate?.call(_lastProgress);
                          },
                          onVerticalDragEnd: (d) {
                            final pv = d.primaryVelocity;
                            final bool fastUp = pv != null ? (-pv) > 900 : false; // px/s
                            final bool commit = fastUp || _lastProgress > 0.35;
                            widget.onDragEnd?.call(commit);
                          },
                          child: _SquareActionTile(
                            emoji: item.emoji,
                            tooltip: item.tooltip,
                            onTap: () {
                              _triggerPulseAt(i);
                              widget.onSelected?.call(item.type);
                              widget.onPick(item.type);
                            },
                            border: Border.all(color: borderColor),
                            radius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
              // Invisible left/right tap zones to change page by tapping empty space
              Positioned.fill(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final double gap = math.max(0, (constraints.maxWidth - side) / 2);
                    return Row(
                      children: [
                        SizedBox(
                          width: gap,
                          child: Material(
                            type: MaterialType.transparency,
                            child: InkWell(
                              onTap: _index > 0 ? () => _go(-1) : null,
                              splashColor: Colors.black.withValues(alpha: 0.03),
                              highlightColor: Colors.black.withValues(alpha: 0.02),
                            ),
                          ),
                        ),
                        SizedBox(width: side, child: const IgnorePointer(child: SizedBox.expand())),
                        SizedBox(
                          width: gap,
                          child: Material(
                            type: MaterialType.transparency,
                            child: InkWell(
                              onTap: _index < _items.length - 1 ? () => _go(1) : null,
                              splashColor: Colors.black.withValues(alpha: 0.03),
                              highlightColor: Colors.black.withValues(alpha: 0.02),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              if (_showArrows) ...[
                Positioned(
                  left: 0,
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.black),
                    onPressed: _index > 0 ? () => _go(-1) : null,
                  ),
                ),
                Positioned(
                  right: 0,
                  child: IconButton(
                    icon: const Icon(Icons.arrow_forward, color: Colors.black),
                    onPressed: _index < _items.length - 1 ? () => _go(1) : null,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: Material(
            elevation: 4,
            shadowColor: Colors.black.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(8),
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(_items[_index].label, style: labelStyle, softWrap: false, overflow: TextOverflow.ellipsis),
            ),
          ),
        ),
      ],
    );
  }
}

class _QuickItem {
  final SuiviType type;
  final String emoji;
  final String label;
  final String tooltip;
  const _QuickItem({required this.type, required this.emoji, required this.label, required this.tooltip});
}

class _EmojiGlyph extends StatelessWidget {
  const _EmojiGlyph({required this.emoji});
  final String emoji;

  @override
  Widget build(BuildContext context) {
    final TextStyle style = TextStyle(
      fontSize: 58,
      height: 1.0,
      fontFamily: defaultTargetPlatform == TargetPlatform.iOS ? 'Apple Color Emoji' : null,
      fontFamilyFallback: const ['Apple Color Emoji', 'Noto Color Emoji', 'Segoe UI Emoji'],
    );
    return Text(emoji, style: style, textAlign: TextAlign.center);
  }
}

class _SquareActionTile extends StatelessWidget {
  const _SquareActionTile({required this.emoji, required this.tooltip, required this.onTap, this.border, this.radius});
  final String emoji;
  final String tooltip;
  final VoidCallback onTap;
  final Border? border;
  final BorderRadius? radius;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: ClipRRect(
        borderRadius: radius ?? BorderRadius.zero,
        child: Stack(
          fit: StackFit.expand,
          children: [
            LiquidGlassSurface(borderRadius: radius ?? BorderRadius.zero, intensity: 16, tintAlpha: 0.25, strokeAlpha: 0.20, shadow: false, child: const SizedBox()),
            IgnorePointer(child: DecoratedBox(decoration: BoxDecoration(borderRadius: radius ?? BorderRadius.zero, border: border))),
            Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: onTap,
                splashColor: Colors.black.withValues(alpha: 0.05),
                highlightColor: Colors.black.withValues(alpha: 0.02),
                child: Center(
                  child: Tooltip(message: tooltip, child: _EmojiGlyph(emoji: emoji)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SuiviNotificationsSheet extends StatelessWidget {
  const _SuiviNotificationsSheet();
  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: Theme.of(context).colorScheme.copyWith(surface: Colors.white, onSurface: Colors.black),
        textTheme: Theme.of(context).textTheme.apply(bodyColor: Colors.black, displayColor: Colors.black),
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      child: Consumer<AppSettingsStore>(builder: (context, settings, _) {
        final cs = Theme.of(context).colorScheme;
        void openDialog(_NotifCategory cat) {
          showDialog(context: context, barrierDismissible: true, builder: (ctx) => _NotifIntervalDialog(category: cat));
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Icon(Icons.notifications, color: Colors.black),
              const SizedBox(width: 8),
              Expanded(child: Text('Notifications Suivi', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.black))),
              Switch(
                value: settings.notificationsEnabled,
                onChanged: (v) => settings.setNotificationsEnabled(v),
                thumbColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) {
                    return Colors.white;
                  }
                  return const Color(0xFFE0E0E0);
                }),
                trackColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) {
                    return const Color(0xFFE8DDF5);
                  }
                  return const Color(0xFFF5F5F5);
                }),
                trackOutlineColor: WidgetStateProperty.all(Colors.black.withValues(alpha: 0.08)),
              ),
            ]),
            Padding(
              padding: const EdgeInsets.only(top: 2, bottom: 8),
              child: Text('Rappels pour Couche, Alimentation et Sommeil', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.black.withValues(alpha: 0.6))),
            ),
            const SizedBox(height: 6),
            Text('Catégories', style: Theme.of(context).textTheme.labelLarge?.copyWith(color: Colors.black.withValues(alpha: 0.7))),
            const SizedBox(height: 10),
            GridView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: 2.6, mainAxisSpacing: 12, crossAxisSpacing: 12),
              children: [
                _NotifToggleTile(
                  active: settings.areAllCategoriesOn,
                  label: 'Tout',
                  icon: Icons.notifications_active_outlined,
                  onOpen: () => openDialog(_NotifCategory.all),
                  onToggle: () => settings.setAllCategories(!settings.areAllCategoriesOn),
                ),
                _NotifToggleTile(
                  active: settings.notifCouche,
                  label: 'Couche',
                  icon: Icons.baby_changing_station,
                  onOpen: () => openDialog(_NotifCategory.couche),
                  onToggle: () => settings.setNotifCouche(!settings.notifCouche),
                ),
                _NotifToggleTile(
                  active: settings.notifAlimentation,
                  label: 'Alimentation',
                  icon: Icons.local_drink,
                  onOpen: () => openDialog(_NotifCategory.alimentation),
                  onToggle: () => settings.setNotifAlimentation(!settings.notifAlimentation),
                ),
                _NotifToggleTile(
                  active: settings.notifSommeil,
                  label: 'Sommeil',
                  icon: Icons.bed,
                  onOpen: () => openDialog(_NotifCategory.sommeil),
                  onToggle: () => settings.setNotifSommeil(!settings.notifSommeil),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (!settings.notificationsEnabled)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: cs.error.withValues(alpha: 0.4)),
                ),
                child: Row(children: [
                  Icon(Icons.info_outline, color: cs.error),
                  const SizedBox(width: 8),
                  Expanded(child: Text('Les notifications sont désactivées globalement dans Réglages.', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.error))),
                ]),
              ),
          ],
        );
      }),
    );
  }
}

enum _NotifCategory { all, couche, alimentation, sommeil }

class _NotifToggleTile extends StatelessWidget {
  const _NotifToggleTile({required this.active, required this.label, required this.icon, required this.onOpen, required this.onToggle});
  final bool active;
  final String label;
  final IconData icon;
  final VoidCallback onOpen;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(14);
    final border = Border.all(color: active ? cs.primary.withValues(alpha: 0.50) : Colors.black.withValues(alpha: 0.18));
    final fg = active ? cs.primary : Colors.black;

    return ClipRRect(
      borderRadius: radius,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onOpen,
          splashColor: Colors.black.withValues(alpha: 0.05),
          highlightColor: Colors.black.withValues(alpha: 0.02),
          child: Stack(children: [
            IgnorePointer(child: DecoratedBox(decoration: BoxDecoration(borderRadius: radius, border: border))),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(children: [
                Icon(icon, color: fg),
                const SizedBox(width: 10),
                Expanded(child: Text(label, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: fg), softWrap: false, overflow: TextOverflow.ellipsis)),
                InkResponse(
                  onTap: onToggle,
                  radius: 20,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    child: active
                        ? Icon(Icons.toggle_on, key: const ValueKey('on'), color: cs.primary, size: 28)
                        : Icon(Icons.toggle_off_outlined, key: const ValueKey('off'), color: Colors.black.withValues(alpha: 0.5), size: 28),
                  ),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _NotifIntervalDialog extends StatefulWidget {
  const _NotifIntervalDialog({required this.category});
  final _NotifCategory category;
  @override
  State<_NotifIntervalDialog> createState() => _NotifIntervalDialogState();
}

class _NotifIntervalDialogState extends State<_NotifIntervalDialog> {
  late Duration _current;
  bool _customOpen = false;
  int _customMinutes = 60;

  @override
  void initState() {
    super.initState();
    final settings = Provider.of<AppSettingsStore>(context, listen: false);
    switch (widget.category) {
      case _NotifCategory.all:
        // For ALL, show the minimum of three as a hint
        _current = [
          settings.notifIntervalCouche,
          settings.notifIntervalAlimentation,
          settings.notifIntervalSommeil,
        ].reduce((a, b) => a.inMinutes <= b.inMinutes ? a : b);
        break;
      case _NotifCategory.couche:
        _current = settings.notifIntervalCouche;
        break;
      case _NotifCategory.alimentation:
        _current = settings.notifIntervalAlimentation;
        break;
      case _NotifCategory.sommeil:
        _current = settings.notifIntervalSommeil;
        break;
    }
    _customMinutes = _current.inMinutes;
  }

  Future<void> _apply(Duration d) async {
    final settings = Provider.of<AppSettingsStore>(context, listen: false);
    switch (widget.category) {
      case _NotifCategory.all:
        await settings.setAllNotifIntervals(d);
        break;
      case _NotifCategory.couche:
        await settings.setNotifIntervalCouche(d);
        break;
      case _NotifCategory.alimentation:
        await settings.setNotifIntervalAlimentation(d);
        break;
      case _NotifCategory.sommeil:
        await settings.setNotifIntervalSommeil(d);
        break;
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final title = () {
      switch (widget.category) {
        case _NotifCategory.all:
          return 'Fréquence — Toutes les catégories';
        case _NotifCategory.couche:
          return 'Fréquence — Couche';
        case _NotifCategory.alimentation:
          return 'Fréquence — Alimentation';
        case _NotifCategory.sommeil:
          return 'Fréquence — Sommeil';
      }
    }();

    Widget option(Duration d, String label, IconData icon) {
      final bool selected = _current.inMinutes == d.inMinutes && !_customOpen;
      return _RectOptionButton(
        label: label,
        icon: icon,
        selected: selected,
        onTap: () => _apply(d),
      );
    }

    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: Colors.black.withValues(alpha: 0.12))),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Icon(Icons.schedule, color: Colors.black),
              const SizedBox(width: 8),
              Expanded(child: Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.black))),
              IconButton(onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.close, color: Colors.black)),
            ]),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                option(const Duration(hours: 1), 'Toutes les 1 h', Icons.access_time),
                option(const Duration(hours: 2), 'Toutes les 2 h', Icons.timelapse),
                option(const Duration(hours: 4), 'Toutes les 4 h', Icons.av_timer),
                _RectOptionButton(
                  label: 'Personnaliser',
                  icon: Icons.tune,
                  selected: _customOpen,
                  onTap: () => setState(() => _customOpen = true),
                ),
              ],
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: _customOpen
                  ? Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: _CustomIntervalPicker(
                        initialMinutes: _customMinutes,
                        onChanged: (m) => setState(() => _customMinutes = m),
                        onApply: () => _apply(Duration(minutes: _customMinutes)),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            const SizedBox(height: 4),
            Text('Choisissez une fréquence prédéfinie ou personnalisez-la. Les changements sont enregistrés immédiatement.', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.black.withValues(alpha: 0.6))),
          ],
        ),
      ),
    );
  }
}

class _RectOptionButton extends StatelessWidget {
  const _RectOptionButton({required this.label, required this.icon, required this.selected, required this.onTap});
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final border = Border.all(color: selected ? cs.primary.withValues(alpha: 0.6) : Colors.black.withValues(alpha: 0.18));
    final fg = selected ? cs.primary : Colors.black;
    return SizedBox(
      width: 200,
      height: 56,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Material(
          color: Colors.white,
          child: InkWell(
            onTap: onTap,
            splashColor: Colors.black.withValues(alpha: 0.05),
            highlightColor: Colors.black.withValues(alpha: 0.02),
            child: Stack(children: [
              IgnorePointer(child: DecoratedBox(decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: border))),
              Center(
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(icon, color: fg),
                  const SizedBox(width: 8),
                  Text(label, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: fg)),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _CustomIntervalPicker extends StatefulWidget {
  const _CustomIntervalPicker({required this.initialMinutes, required this.onChanged, required this.onApply});
  final int initialMinutes;
  final ValueChanged<int> onChanged;
  final VoidCallback onApply;
  @override
  State<_CustomIntervalPicker> createState() => _CustomIntervalPickerState();
}

class _CustomIntervalPickerState extends State<_CustomIntervalPicker> {
  late int _minutes;

  @override
  void initState() {
    super.initState();
    _minutes = widget.initialMinutes.clamp(5, 24 * 60);
  }

  void _add(int delta) {
    setState(() {
      _minutes = (_minutes + delta).clamp(5, 24 * 60);
      widget.onChanged(_minutes);
    });
  }

  @override
  Widget build(BuildContext context) {
    final textStyle = Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.black);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.black.withValues(alpha: 0.12))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Personnaliser la fréquence', style: textStyle),
        const SizedBox(height: 8),
        Row(children: [
          _MiniIconButton(icon: Icons.remove, onTap: () => _add(-15)),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.black.withValues(alpha: 0.12))),
              child: Text('${(_minutes / 60).floor()} h ${_minutes % 60} min', textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.black, fontFeatures: const [FontFeature.tabularFigures()])),
            ),
          ),
          const SizedBox(width: 8),
          _MiniIconButton(icon: Icons.add, onTap: () => _add(15)),
          const SizedBox(width: 12),
          FilledButton(
            onPressed: widget.onApply,
            style: FilledButton.styleFrom(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              minimumSize: const Size(132, 48),
            ),
            child: const Text('Appliquer'),
          ),
        ]),
        const SizedBox(height: 4),

      ]),
    );
  }
}

class _MiniIconButton extends StatelessWidget {
  const _MiniIconButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      height: 44,
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: BorderSide(color: Colors.black.withValues(alpha: 0.12))),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          splashColor: Colors.black.withValues(alpha: 0.05),
          highlightColor: Colors.black.withValues(alpha: 0.02),
          child: Center(child: Icon(icon, color: Colors.black)),
        ),
      ),
    );
  }
}

class SuiviEntrySheet extends StatefulWidget {
  const SuiviEntrySheet({super.key, required this.type});
  final SuiviType type;

  @override
  State<SuiviEntrySheet> createState() => _SuiviEntrySheetState();
}

class _SuiviEntrySheetState extends State<SuiviEntrySheet> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _noteCtrl = TextEditingController();
  final TextEditingController _mlCtrl = TextEditingController();
  // Biberon slider value (ml)
  int _biberonMl = 150;
  TimeOfDay? _time;
  TimeOfDay? _sleepStart;
  TimeOfDay? _sleepEnd;
  String _coucheType = 'Pipi';
  // Legacy fields (kept for compatibility in save until migration completes)
  String _bfSide = 'Gauche';
  int _bfMinutes = 10;

  @override
  void dispose() {
    _noteCtrl.dispose();
    _mlCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickTime({required bool isStart}) async {
    final now = TimeOfDay.now();
    final picked = await showTimePicker(
      context: context,
      initialTime: now,
      builder: (ctx, child) {
        final mq = MediaQuery.of(ctx);
        return MediaQuery(
          data: mq.copyWith(alwaysUse24HourFormat: true),
          child: Localizations.override(
            context: ctx,
            locale: const Locale('fr', 'FR'),
            child: child,
          ),
        );
      },
    );
    if (picked != null) {
      setState(() {
        if (widget.type == SuiviType.lit) {
          if (isStart) {
            _sleepStart = picked;
          } else {
            _sleepEnd = picked;
          }
        } else {
          _time = picked;
        }
      });
    }
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final store = Provider.of<SuiviStore>(context, listen: false);

    DateTime _dateFrom(TimeOfDay tod) {
      final now = DateTime.now();
      var dt = DateTime(now.year, now.month, now.day, tod.hour, tod.minute);
      if (dt.isAfter(now)) {
        dt = dt.subtract(const Duration(days: 1));
      }
      return dt;
    }

    switch (widget.type) {
      case SuiviType.couche:
        final t = _time;
        if (t == null) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Veuillez choisir une heure')));
          return;
        }
        store.addCouche(time: _dateFrom(t), kind: _coucheType);
        break;
      case SuiviType.biberon:
        final t = _time;
        if (t == null) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Veuillez choisir une heure')));
          return;
        }
        final ml = int.tryParse(_mlCtrl.text.trim()) ?? 0;
        store.addBiberon(time: _dateFrom(t), ml: ml);
        break;
      case SuiviType.allaitement:
        final t = _time;
        if (t == null) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Veuillez choisir l\'heure de début')));
          return;
        }
        if (_bfMinutes <= 0) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Veuillez choisir une durée')));
          return;
        }
        final start = _dateFrom(t);
        store.addAllaitement(start: start, duration: Duration(minutes: _bfMinutes), side: _bfSide);
        break;
      case SuiviType.lit:
        final s = _sleepStart;
        final e = _sleepEnd;
        if (s == null || e == null) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sélectionnez début et fin')));
          return;
        }
        var start = _dateFrom(s);
        var end = _dateFrom(e);
        if (!end.isAfter(start)) {
          end = end.add(const Duration(days: 1));
        }
        store.addSleep(start: start, end: end);
        break;
    }

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Entrée enregistrée')));
  }

  @override
  Widget build(BuildContext context) {
    final insets = MediaQuery.of(context).viewInsets.bottom;
    return Material(
      color: Colors.white,
      child: Padding(
        padding: EdgeInsets.only(bottom: insets),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Theme(
            data: Theme.of(context).copyWith(
              colorScheme: Theme.of(context).colorScheme.copyWith(surface: Colors.white, onSurface: Colors.black),
              textTheme: Theme.of(context).textTheme.apply(bodyColor: Colors.black, displayColor: Colors.black),
              iconTheme: const IconThemeData(color: Colors.black),
              inputDecorationTheme: const InputDecorationTheme(labelStyle: TextStyle(color: Colors.black), hintStyle: TextStyle(color: Colors.black54)),
            ),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(SuiviVisuals.emojiFor(widget.type), style: const TextStyle(fontSize: 20)),
                      const SizedBox(width: 8),
                      Text(_titleForType(widget.type), style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.black)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (widget.type == SuiviType.couche) ...[
                    _CoucheTypeSelector(value: _coucheType, onChanged: (v) => setState(() => _coucheType = v)),
                    const SizedBox(height: 12),
                    _TimePickerTile(label: 'Heure', time: _time, onTap: () => _pickTime(isStart: true)),
                  ] else if (widget.type == SuiviType.biberon) ...[
                    Builder(builder: (context) {
                      final divisions = ((300 - 30) / 10).round();
                      final curMl = _biberonMl.clamp(30, 300);
                      if (_mlCtrl.text.trim().isEmpty) _mlCtrl.text = '$curMl';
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
                            onChanged: (v) => setState(() { _biberonMl = 30 + (v.round() * 10); _mlCtrl.text = '$_biberonMl'; }),
                          ),
                          const SizedBox(height: 12),
                          _TimePickerTile(label: 'Heure', time: _time, onTap: () => _pickTime(isStart: true)),
                        ],
                      );
                    }),
                  ] else if (widget.type == SuiviType.lit) ...[
                    _TimePickerTile(label: 'Début', time: _sleepStart, onTap: () => _pickTime(isStart: true)),
                    const SizedBox(height: 12),
                    _TimePickerTile(label: 'Fin', time: _sleepEnd, onTap: () => _pickTime(isStart: false)),
                  ],
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _noteCtrl,
                    style: const TextStyle(color: Colors.black),
                    decoration: InputDecoration(
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      labelText: 'Notes',
                      hintText: widget.type == SuiviType.couche
                          ? (_coucheType == 'Caca'
                              ? 'ex: rougeurs, odeur, texture…'
                              : (_coucheType == 'Pipi'
                                  ? 'ex: couleur, odeur, fuite…'
                                  : 'ex: observations particulières'))
                          : (widget.type == SuiviType.biberon
                              ? 'ex: lait tiré, marque, température…'
                              : 'ex: réveils, pleurs, position…'),
                      hintStyle: TextStyle(color: Colors.black.withValues(alpha: 0.45)),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Theme.of(context).colorScheme.primary)),
                    ),
                    minLines: 2,
                    maxLines: 2,
                  ),
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.center,
                    child: SizedBox(
                      width: 180,
                      height: 44,
                      child: FilledButton(
                        onPressed: _save,
                        style: FilledButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                        child: const Text('Enregistrer'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _titleForType(SuiviType type) => 'Suivi ${labelForSuivi(type).toLowerCase()}';
}

class SuiviEntryInline extends StatefulWidget {
  const SuiviEntryInline({super.key, required this.type, required this.onClose, required this.onSaved});
  final SuiviType type;
  final VoidCallback onClose;
  final VoidCallback onSaved;

  @override
  State<SuiviEntryInline> createState() => _SuiviEntryInlineState();
}

class _SuiviEntryInlineState extends State<SuiviEntryInline> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _noteCtrl = TextEditingController();
  final TextEditingController _mlCtrl = TextEditingController();
  TimeOfDay? _time;
  TimeOfDay? _sleepStart;
  TimeOfDay? _sleepEnd;
  String _coucheType = 'Pipi';
  // Alimentation sub-mode: 0 = Biberon, 1 = Allaitement
  int _feedIndex = 0;
  // Biberon slider value (ml)
  int _biberonMl = 150;
  // Allaitement chronomètre


  // Legacy fields (kept for compatibility in save until migration completes)
  String _bfSide = 'Gauche';
  int _bfMinutes = 10;

  @override
  void initState() {
    super.initState();
    if (widget.type == SuiviType.allaitement) _feedIndex = 1;
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    _mlCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickTime({required bool isStart}) async {
    final now = TimeOfDay.now();
    final picked = await showTimePicker(
      context: context,
      initialTime: now,
      builder: (ctx, child) {
        final mq = MediaQuery.of(ctx);
        return MediaQuery(
          data: mq.copyWith(alwaysUse24HourFormat: true),
          child: Localizations.override(context: ctx, locale: const Locale('fr', 'FR'), child: child),
        );
      },
    );
    if (picked != null) {
      setState(() {
        if (widget.type == SuiviType.lit) {
          if (isStart) {
            _sleepStart = picked;
          } else {
            _sleepEnd = picked;
          }
        } else {
          _time = picked;
        }
      });
    }
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final store = Provider.of<SuiviStore>(context, listen: false);

    final bool isFeeding = widget.type == SuiviType.biberon || widget.type == SuiviType.allaitement;
    final SuiviType currentType = isFeeding ? (_feedIndex == 0 ? SuiviType.biberon : SuiviType.allaitement) : widget.type;

    DateTime _dateFrom(TimeOfDay tod) {
      final now = DateTime.now();
      var dt = DateTime(now.year, now.month, now.day, tod.hour, tod.minute);
      if (dt.isAfter(now)) {
        dt = dt.subtract(const Duration(days: 1));
      }
      return dt;
    }

    switch (currentType) {
      case SuiviType.couche:
        final t = _time;
        if (t == null) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Veuillez choisir une heure')));
          return;
        }
        store.addCouche(time: _dateFrom(t), kind: _coucheType);
        break;
      case SuiviType.biberon:
        final t = _time;
        if (t == null) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Veuillez choisir une heure')));
          return;
        }
        final ml = int.tryParse(_mlCtrl.text.trim()) ?? 0;
        store.addBiberon(time: _dateFrom(t), ml: ml);
        break;
      case SuiviType.allaitement:
        final t = _time;
        if (t == null) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Veuillez choisir l\'heure de début')));
          return;
        }
        if (_bfMinutes <= 0) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Veuillez choisir une durée')));
          return;
        }
        final start = _dateFrom(t);
        store.addAllaitement(start: start, duration: Duration(minutes: _bfMinutes), side: _bfSide);
        break;
      case SuiviType.lit:
        final s = _sleepStart;
        final e = _sleepEnd;
        if (s == null || e == null) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sélectionnez début et fin')));
          return;
        }
        var start = _dateFrom(s);
        var end = _dateFrom(e);
        if (!end.isAfter(start)) {
          end = end.add(const Duration(days: 1));
        }
        store.addSleep(start: start, end: end);
        break;
    }

    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Entrée enregistrée')));
    widget.onSaved();
  }

  @override
  Widget build(BuildContext context) {
    final bool isFeeding = widget.type == SuiviType.biberon || widget.type == SuiviType.allaitement;
    final SuiviType currentType = isFeeding ? (_feedIndex == 0 ? SuiviType.biberon : SuiviType.allaitement) : widget.type;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(SuiviVisuals.emojiFor(currentType), style: const TextStyle(fontSize: 18)),
              const SizedBox(width: 8),
              Expanded(child: Text(_titleForType(currentType), style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.black))),
              IconButton(onPressed: widget.onClose, icon: const Icon(Icons.close, color: Colors.black))
            ],
          ),
          const SizedBox(height: 8),
          if (isFeeding) ...[
            LiquidSegmentedToggle(
              leftLabel: '🍼 Biberon',
              rightLabel: '🤱 Allaitement',
              index: _feedIndex,
              onChanged: (i) => setState(() => _feedIndex = i),
              height: 44,
            ),
            const SizedBox(height: 8),
          ],
          if (currentType == SuiviType.couche) ...[
            _CoucheTypeSelector(value: _coucheType, onChanged: (v) => setState(() => _coucheType = v)),
            const SizedBox(height: 8),
            _TimePickerTile(label: 'Heure', time: _time, onTap: () => _pickTime(isStart: true)),
          ] else if (currentType == SuiviType.biberon) ...[
            Builder(builder: (context) {
              final divisions = ((300 - 30) / 10).round();
              final curMl = _biberonMl.clamp(30, 300);
              if (_mlCtrl.text.trim().isEmpty) _mlCtrl.text = '$curMl';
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
                    onChanged: (v) => setState(() { _biberonMl = 30 + (v.round() * 10); _mlCtrl.text = '$_biberonMl'; }),
                  ),
                  const SizedBox(height: 8),
                  _TimePickerTile(label: 'Heure', time: _time, onTap: () => _pickTime(isStart: true)),
                ],
              );
            }),
          ] else if (currentType == SuiviType.allaitement) ...[
            _TimePickerTile(label: 'Début', time: _time, onTap: () => _pickTime(isStart: true)),
            const SizedBox(height: 8),
            DualBreastChronometer(onChanged: (_, __) {}),
          ] else if (currentType == SuiviType.lit) ...[
            _TimePickerTile(label: 'Début', time: _sleepStart, onTap: () => _pickTime(isStart: true)),
            const SizedBox(height: 8),
            _TimePickerTile(label: 'Fin', time: _sleepEnd, onTap: () => _pickTime(isStart: false)),
          ],
          const SizedBox(height: 8),
          TextFormField(
            controller: _noteCtrl,
            style: const TextStyle(color: Colors.black),
            decoration: InputDecoration(
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              labelText: 'Notes',
              hintText: currentType == SuiviType.couche
                  ? (_coucheType == 'Caca'
                      ? 'ex: rougeurs, odeur, texture…'
                      : (_coucheType == 'Pipi'
                          ? 'ex: couleur, odeur, fuite…'
                          : 'ex: observations particulières'))
                  : (currentType == SuiviType.biberon
                      ? 'ex: lait tiré, marque, température…'
                      : 'ex: réveils, pleurs, position…'),
              hintStyle: TextStyle(color: Colors.black.withValues(alpha: 0.45)),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Theme.of(context).colorScheme.primary)),
            ),
            minLines: 2,
            maxLines: 2,
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.center,
            child: SizedBox(
              width: 180,
              height: 44,
              child: FilledButton(
                onPressed: _save,
                style: FilledButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                child: const Text('Enregistrer'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _titleForType(SuiviType type) => 'Suivi ${labelForSuivi(type).toLowerCase()}';
}

class _TimePickerTile extends StatelessWidget {
  const _TimePickerTile({required this.label, required this.time, required this.onTap});
  final String label;
  final TimeOfDay? time;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final t = time;
    final subtitle = t != null
        ? '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}'
        : 'Sélectionner';
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.access_time),
      onTap: onTap,
      titleTextStyle: textTheme.titleMedium,
      subtitleTextStyle: textTheme.bodyMedium,
    );
  }
}

class _CoucheTypeSelector extends StatelessWidget {
  const _CoucheTypeSelector({required this.value, required this.onChanged});
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: _DiaperRectSelectButton(label: '💧', active: value == 'Pipi', onPressed: () => onChanged('Pipi'))),
        const SizedBox(width: 12),
        Expanded(child: _DiaperRectSelectButton(label: '💩', active: value == 'Caca', onPressed: () => onChanged('Caca'))),
        const SizedBox(width: 12),
        Expanded(child: _DiaperRectSelectButton(label: '💧+💩', active: value == 'Mixte', onPressed: () => onChanged('Mixte'))),
      ],
    );
  }
}

class _DiaperRectSelectButton extends StatelessWidget {
  const _DiaperRectSelectButton({required this.label, required this.active, required this.onPressed});
  final String label;
  final bool active;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
    final ButtonStyle activeStyle = ElevatedButton.styleFrom(backgroundColor: cs.primaryContainer, foregroundColor: cs.onPrimaryContainer, shape: shape, minimumSize: const Size.fromHeight(48), padding: const EdgeInsets.symmetric(horizontal: 12));
    final ButtonStyle inactiveStyle = OutlinedButton.styleFrom(foregroundColor: cs.primary, shape: shape, minimumSize: const Size.fromHeight(48), padding: const EdgeInsets.symmetric(horizontal: 12));

    return SizedBox(
      height: 48,
      child: active
          ? ElevatedButton(onPressed: onPressed, style: activeStyle, child: Text(label, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis))
          : OutlinedButton(onPressed: onPressed, style: inactiveStyle, child: Text(label, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis)),
    );
  }
}
