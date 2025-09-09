import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:lioby/data/tips_store.dart';
import 'package:lioby/firestore/firestore_data_schema.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:lioby/data/premium_store.dart';
import 'package:lioby/widgets/premium_banner.dart';

class AstucePage extends StatefulWidget {
  const AstucePage({super.key});
  @override
  State<AstucePage> createState() => _AstucePageState();
}

class _AstucePageState extends State<AstucePage> {
  final Set<String> _readTipIds = <String>{};
  String? _selectedCategory; // null means "Tous"

  // Cache to avoid reshuffling on every rebuild
  String _cacheKey = '';
  List<TipData> _cachedVisibleTips = <TipData>[];

  // Celebration state
  bool _showCelebration = false;
  bool _hasCelebrated = false; // prevent duplicate celebrations in the same session

  @override
  void initState() {
    super.initState();
    // Ensure the tips stream is initialized when the page is first opened.
    final store = context.read<TipsStore>();
    if (store.tips.isEmpty && !store.isLoading) {
      WidgetsBinding.instance.addPostFrameCallback((_) => store.initializeFirebaseListeners());
    }
  }

  @override
  Widget build(BuildContext context) {
    final tipsStore = context.watch<TipsStore>();
    final allTips = tipsStore.tips;
    final categories = tipsStore.categories;

    // Build a stable fingerprint for caching (category + ordered ids)
    final key = '${_selectedCategory ?? 'all'}|${allTips.map((t) => t.id).join(',')}';
    if (key != _cacheKey) {
      final premium = context.read<PremiumStore>();
      List<TipData> base = _selectedCategory == null
          ? List<TipData>.from(allTips)
          : allTips.where((t) => t.category == _selectedCategory).toList();
      if (_selectedCategory == null) {
        base.shuffle(); // Shuffle only in "Tous"
      }
      if (!premium.isPremium && base.length > 5) {
        base = base.take(5).toList();
      }
      _cachedVisibleTips = base;
      _cacheKey = key;
    }

    final total = allTips.length;
    final readCount = _readTipIds.intersection(allTips.map((t) => t.id).toSet()).length;
    final isComplete = total > 0 && readCount >= total;

    // Trigger celebration on first time reaching completion
    if (isComplete && !_hasCelebrated && !_showCelebration) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        setState(() {
          _showCelebration = true;
          _hasCelebrated = true;
        });
      });
    }

    return Stack(
      children: [
        SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const _AstuceHeader(),
              const SizedBox(height: 16),
              _ProgressCard(total: total, readCount: readCount),
              const SizedBox(height: 12),
              _CategoryFilterBar(
                categories: categories,
                selected: _selectedCategory,
                onSelected: (cat) => setState(() {
                  _selectedCategory = cat;
                  _cacheKey = ''; // force recompute on category change
                }),
              ),
              const SizedBox(height: 12),
              Consumer<PremiumStore>(builder: (context, premium, _) {
                if (premium.isPremium) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: PremiumInlineBanner(message: 'Version gratuite: accès à 5 astuces. Passez à Premium pour tout débloquer.'),
                );
              }),
              if (_selectedCategory == null)
                _TipsGrid(
                  tips: _cachedVisibleTips,
                  readIds: _readTipIds,
                  onOpen: (tip) async {
                    await _openTipDialog(context, tip);
                    setState(() => _readTipIds.add(tip.id));
                  },
                )
              else
                _TipsList(
                  tips: _cachedVisibleTips,
                  readIds: _readTipIds,
                  onOpen: (tip) async {
                    await _openTipDialog(context, tip);
                    setState(() => _readTipIds.add(tip.id));
                  },
                ),
              const SizedBox(height: 24),
            ],
          ),
        ),
        if (_showCelebration)
          Positioned.fill(
            child: _FullScreenCelebration(
              onFinished: () {
                if (!mounted) return;
                setState(() => _showCelebration = false);
              },
            ),
          ),
      ],
    );
  }

  Future<void> _openTipDialog(BuildContext context, TipData tip) async {
    final icon = _categoryIcon(tip.category);
    final color = _categoryColor(context, tip.category);
    await showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) {
        return Dialog(
          insetPadding: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 520),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(16, 16, 8, 12),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      border: Border(bottom: BorderSide(color: Colors.black.withValues(alpha: 0.06))),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Icon(icon, color: Colors.black),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(tip.title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                              const SizedBox(height: 2),
                              Text(_categoryLabel(tip.category), style: Theme.of(context).textTheme.labelMedium?.copyWith(color: Colors.black.withValues(alpha: 0.6))),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          color: Colors.black,
                          onPressed: () => Navigator.of(ctx).pop(),
                        ),
                      ],
                    ),
                  ),
                  // Body (scrollable)
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Html(
                        data: tip.content,
                        style: {
                          'body': Style(margin: Margins.zero, padding: HtmlPaddings.zero, color: Colors.black),
                          'p': Style(fontSize: FontSize(16)),
                          'h1': Style(fontSize: FontSize(22), fontWeight: FontWeight.w600),
                          'h2': Style(fontSize: FontSize(20), fontWeight: FontWeight.w600),
                          'ul': Style(padding: HtmlPaddings.only(left: 16)),
                          'ol': Style(padding: HtmlPaddings.only(left: 16)),
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AstuceHeader extends StatelessWidget {
  const _AstuceHeader();
  @override
  Widget build(BuildContext context) {
    final titleStyle = Theme.of(context).textTheme.displaySmall?.copyWith(color: Colors.black, fontWeight: FontWeight.w200, letterSpacing: -0.3);
    final subtitleStyle = Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.black.withValues(alpha: 0.7));
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Center(child: Text('Astuces', style: titleStyle, textAlign: TextAlign.center)),
          const SizedBox(height: 6),
          Text('Découvrez des conseils et articles pour vous accompagner à chaque étape.', style: subtitleStyle, textAlign: TextAlign.center, softWrap: true),
        ],
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.total, required this.readCount});
  final int total;
  final int readCount;

  @override
  Widget build(BuildContext context) {
    final percent = total == 0 ? 0.0 : (readCount / total).clamp(0.0, 1.0);
    final label = '$readCount / $total lus';
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Progression des connaissances', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                LinearProgressIndicator(value: percent, minHeight: 8, backgroundColor: Colors.black.withValues(alpha: 0.08), valueColor: const AlwaysStoppedAnimation<Color>(Colors.black)),
                const SizedBox(height: 8),
                Text(label, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.black.withValues(alpha: 0.7))),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _TrophyBadge(isComplete: total > 0 && readCount >= total),
        ],
      ),
    );
  }
}

class _TrophyBadge extends StatefulWidget {
  const _TrophyBadge({required this.isComplete});
  final bool isComplete;
  @override
  State<_TrophyBadge> createState() => _TrophyBadgeState();
}

class _TrophyBadgeState extends State<_TrophyBadge> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    _scale = Tween<double>(begin: 0.8, end: 1.1).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void didUpdateWidget(covariant _TrophyBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isComplete && !oldWidget.isComplete) {
      _ctrl.repeat(reverse: true);
    } else if (!widget.isComplete && oldWidget.isComplete) {
      _ctrl.stop();
      _ctrl.reset();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isComplete) {
      return const Icon(Icons.emoji_events_outlined, color: Colors.black, size: 28);
    }
    return ScaleTransition(
      scale: _scale,
      child: const Icon(Icons.emoji_events, color: Colors.black, size: 32),
    );
  }
}

class _CategoryFilterBar extends StatelessWidget {
  const _CategoryFilterBar({required this.categories, required this.selected, required this.onSelected});
  final List<String> categories;
  final String? selected;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    final items = <String?>[null, ...categories];
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (ctx, i) {
          final cat = items[i];
          final isActive = cat == selected;
          final label = cat == null ? 'Tous' : _categoryLabel(cat);
          final color = _categoryColor(context, cat);
          if (isActive) {
            return FilledButton(
              onPressed: () => onSelected(cat),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.black,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
              ),
              child: Text(label),
            );
          }
          return OutlinedButton(
            onPressed: () => onSelected(cat),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              side: BorderSide(color: color, width: 1.2),
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
            ),
            child: Text(label),
          );
        },
      ),
    );
  }
}

class _TipsGrid extends StatelessWidget {
  const _TipsGrid({required this.tips, required this.readIds, required this.onOpen});
  final List<TipData> tips;
  final Set<String> readIds;
  final ValueChanged<TipData> onOpen;

  @override
  Widget build(BuildContext context) {
    if (tips.isEmpty) return const _EmptyState();
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 150, // more columns -> smaller cards
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 0.95,
      ),
      itemCount: tips.length,
      itemBuilder: (ctx, i) {
        final tip = tips[i];
        final isRead = readIds.contains(tip.id);
        return _TipCardGrid(tip: tip, isRead: isRead, onTap: () => onOpen(tip));
      },
    );
  }
}

class _TipCardGrid extends StatelessWidget {
  const _TipCardGrid({required this.tip, required this.isRead, required this.onTap});
  final TipData tip;
  final bool isRead;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = _categoryColor(context, tip.category);
    final icon = _categoryIcon(tip.category);
    final age = _extractAgeRange(tip);

    final bg = color.withValues(alpha: 0.12);
    final border = color.withValues(alpha: 0.6);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: isRead ? 0.75 : 1.0,
        child: Container(
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12), border: Border.all(color: border, width: 1)),
          padding: const EdgeInsets.all(8),
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, color: Colors.black, size: 20),
                  const Spacer(),
                  Text(
                    tip.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  if (age != null) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                      decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10)),
                      child: Text(age, style: Theme.of(context).textTheme.labelSmall),
                    ),
                  ],
                ],
              ),
              if (isRead)
                const Positioned(right: 4, top: 4, child: Icon(Icons.visibility, size: 16, color: Colors.black)),
            ],
          ),
        ),
      ),
    );
  }
}

class _TipsList extends StatelessWidget {
  const _TipsList({required this.tips, required this.readIds, required this.onOpen});
  final List<TipData> tips;
  final Set<String> readIds;
  final ValueChanged<TipData> onOpen;

  @override
  Widget build(BuildContext context) {
    if (tips.isEmpty) return const _EmptyState();
    return Column(
      children: [
        for (final tip in tips)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _TipCardList(tip: tip, isRead: readIds.contains(tip.id), onTap: () => onOpen(tip)),
          ),
      ],
    );
  }
}

class _TipCardList extends StatelessWidget {
  const _TipCardList({required this.tip, required this.isRead, required this.onTap});
  final TipData tip;
  final bool isRead;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = _categoryColor(context, tip.category);
    final icon = _categoryIcon(tip.category);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: color.withValues(alpha: 0.5))),
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: Colors.black),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tip.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(_categoryLabel(tip.category), style: Theme.of(context).textTheme.labelMedium?.copyWith(color: Colors.black.withValues(alpha: 0.7))),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (isRead) const Icon(Icons.visibility, size: 18, color: Colors.black),
            const Icon(Icons.chevron_right, color: Colors.black),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();
  @override
  Widget build(BuildContext context) {
    final onSurface = Theme.of(context).colorScheme.onSurface;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          Icon(Icons.tips_and_updates, color: onSurface.withValues(alpha: 0.6)),
          const SizedBox(height: 8),
          Text('Aucune astuce trouvée', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 4),
          Text('Revenez plus tard pour découvrir de nouveaux conseils.', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: onSurface.withValues(alpha: 0.7))),
        ],
      ),
    );
  }
}

class _FullScreenCelebration extends StatefulWidget {
  const _FullScreenCelebration({required this.onFinished});
  final VoidCallback onFinished;
  @override
  State<_FullScreenCelebration> createState() => _FullScreenCelebrationState();
}

class _FullScreenCelebrationState extends State<_FullScreenCelebration> with SingleTickerProviderStateMixin {
  static const Duration _duration = Duration(milliseconds: 3400);
  late final AnimationController _ctrl;
  late final List<_ConfettiParticle> _particles;
  late final int _particleCount;
  bool _fading = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: _duration)..addListener(() => setState(() {}));
    _particleCount = 220; // denser
    _particles = List<_ConfettiParticle>.generate(_particleCount, (i) => _ConfettiParticle.random(i));
    _ctrl.forward();
    Future.delayed(_duration, () {
      if (!mounted) return;
      setState(() => _fading = true);
      Future.delayed(const Duration(milliseconds: 350), () {
        if (mounted) widget.onFinished();
      });
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 300),
      opacity: _fading ? 0.0 : 1.0,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (!mounted) return;
          setState(() => _fading = true);
          Future.delayed(const Duration(milliseconds: 200), () => widget.onFinished());
        },
        child: Container(
          color: Colors.black.withValues(alpha: 0.08),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final seconds = (_ctrl.value * _duration.inMilliseconds) / 1000.0;
              return Stack(
                children: [
                  // Glow and effects + confetti painter
                  CustomPaint(
                    size: Size(constraints.maxWidth, constraints.maxHeight),
                    painter: _ConfettiPainter(
                      particles: _particles,
                      timeInSeconds: seconds,
                      width: constraints.maxWidth,
                      height: constraints.maxHeight,
                    ),
                  ),
                  // Center message
                  Center(
                    child: Opacity(
                      opacity: 0.98,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: Colors.black.withValues(alpha: 0.1)),
                          boxShadow: [
                            BoxShadow(color: Colors.amber.withValues(alpha: 0.25), blurRadius: 24, spreadRadius: 2),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Icon(Icons.emoji_events, color: Colors.black, size: 22),
                            SizedBox(width: 8),
                            _CelebrationTextLabel(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _CelebrationTextLabel extends StatelessWidget {
  const _CelebrationTextLabel();
  @override
  Widget build(BuildContext context) => Text('Bravo !', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700));
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter({required this.particles, required this.timeInSeconds, required this.width, required this.height});
  final List<_ConfettiParticle> particles;
  final double timeInSeconds;
  final double width;
  final double height;

  @override
  void paint(Canvas canvas, Size size) {
    // Immersive background glow
    _paintGlow(canvas);

    // Firework rings
    _paintRings(canvas);

    // Twinkles
    _paintTwinkles(canvas);

    // Confetti (multi-emitter)
    final origins = <Offset>[
      Offset(width / 2, height * 0.28),
      Offset(width * 0.18, height * 0.35),
      Offset(width * 0.82, height * 0.35),
      Offset(width * 0.30, height * 0.15),
      Offset(width * 0.70, height * 0.15),
    ];

    for (final p in particles) {
      final origin = origins[p.seed % origins.length];
      final pos = p.position(origin, timeInSeconds);
      final opacity = p.opacity(timeInSeconds);
      if (opacity <= 0) continue;
      final paint = Paint()..color = p.color.withValues(alpha: opacity);
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(p.rotation(timeInSeconds));
      final rect = Rect.fromCenter(center: Offset.zero, width: p.w, height: p.h);
      final r = RRect.fromRectAndRadius(rect, Radius.circular(p.borderRadius));
      canvas.drawRRect(r, paint);
      canvas.restore();
    }
  }

  void _paintGlow(Canvas canvas) {
    final t = timeInSeconds;
    final pulse = 0.5 + 0.5 * math.sin(t * 2.6);

    void circleGlow(Offset c, double baseRadius, List<Color> colors) {
      final r = baseRadius * (0.9 + 0.2 * pulse);
      final shader = RadialGradient(
        colors: colors,
        stops: const [0.0, 0.6, 1.0],
      ).createShader(Rect.fromCircle(center: c, radius: r));
      final paint = Paint()..shader = shader;
      canvas.drawCircle(c, r, paint);
    }

    circleGlow(Offset(width * 0.5, height * 0.28), width * 0.52, [
      Colors.amber.withValues(alpha: 0.20),
      Colors.amber.withValues(alpha: 0.06),
      Colors.transparent,
    ]);
    circleGlow(Offset(width * 0.15, height * 0.42), width * 0.42, [
      Colors.pink.withValues(alpha: 0.16),
      Colors.pink.withValues(alpha: 0.05),
      Colors.transparent,
    ]);
    circleGlow(Offset(width * 0.85, height * 0.42), width * 0.42, [
      Colors.blue.withValues(alpha: 0.16),
      Colors.blue.withValues(alpha: 0.05),
      Colors.transparent,
    ]);
  }

  void _paintRings(Canvas canvas) {
    final baseCenters = <Offset>[
      Offset(width * 0.5, height * 0.28),
      Offset(width * 0.18, height * 0.35),
      Offset(width * 0.82, height * 0.35),
      Offset(width * 0.30, height * 0.15),
      Offset(width * 0.70, height * 0.15),
    ];
    for (int i = 0; i < 7; i++) {
      final delay = i * 0.15;
      final life = timeInSeconds - delay;
      if (life < 0) continue;
      final k = (life / 1.2).clamp(0.0, 1.0);
      final center = baseCenters[i % baseCenters.length];
      final radius = (60 + i * 4) * k + 40 * (1 - (k - 0.3).abs());
      final stroke = (4.0 * (1.0 - k)).clamp(0.8, 4.0);
      final ringPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = [Colors.amber, Colors.pink, Colors.blue, Colors.purple, Colors.teal][i % 5].withValues(alpha: (1.0 - k) * 0.6);
      canvas.drawCircle(center, radius, ringPaint);
    }
  }

  void _paintTwinkles(Canvas canvas) {
    final rnd = math.Random(1337);
    for (int i = 0; i < 60; i++) {
      final x = rnd.nextDouble() * width;
      final y = rnd.nextDouble() * height * 0.9;
      final phase = rnd.nextDouble() * math.pi * 2;
      final flicker = 0.3 + 0.7 * (0.5 + 0.5 * math.sin(timeInSeconds * (2.0 + rnd.nextDouble() * 3.0) + phase));
      final size = 1.0 + rnd.nextDouble() * 2.0;
      final p = Paint()..color = Colors.white.withValues(alpha: 0.7 * flicker);
      canvas.drawCircle(Offset(x, y), size, p);
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) => true;
}

class _ConfettiParticle {
  _ConfettiParticle({required this.seed, required this.speed, required this.direction, required this.color, required this.spin, required this.w, required this.h, required this.borderRadius});
  final int seed;
  final double speed; // px/s
  final double direction; // radians
  final Color color;
  final double spin; // rad/s
  final double w; // width
  final double h; // height
  final double borderRadius;

  static final List<Color> _palette = <Color>[Colors.orange, Colors.blue, Colors.green, Colors.pink, Colors.purple, Colors.red, Colors.teal, Colors.amber, Colors.indigo];

  factory _ConfettiParticle.random(int seed) {
    final rnd = math.Random(seed * 9973);
    final dir = (rnd.nextDouble() * math.pi * 1.2) - (math.pi * 0.6); // spread left/right
    final speed = 120 + rnd.nextDouble() * 260; // px/s
    final spin = (rnd.nextDouble() * 4 - 2); // -2..2 rad/s
    final w = 6 + rnd.nextDouble() * 9;
    final h = 6 + rnd.nextDouble() * 14;
    final br = rnd.nextDouble() * 3;
    final color = _palette[rnd.nextInt(_palette.length)];
    return _ConfettiParticle(seed: seed, speed: speed, direction: dir, color: color, spin: spin, w: w, h: h, borderRadius: br);
  }

  Offset position(Offset origin, double t) {
    // basic kinematics with gentle gravity and slight outward offset
    final rnd = math.Random(seed);
    final angleJitter = (rnd.nextDouble() - 0.5) * 0.6; // +/- ~34°
    final dir = direction + angleJitter;
    final vx = math.cos(dir) * speed;
    final vy = math.sin(dir) * speed;
    final gravity = 380.0; // px/s^2
    final x = origin.dx + vx * t + (rnd.nextDouble() - 0.5) * 40.0; // slight x spread
    final y = origin.dy + vy * t + 0.5 * gravity * t * t;
    return Offset(x, y);
  }

  double rotation(double t) => spin * t;

  double opacity(double t) {
    // fade out towards the end of animation
    final life = 1.0 - (t / 3.4).clamp(0.0, 1.0);
    return life;
  }
}

// Helpers
String _categoryLabel(String? category) {
  switch ((category ?? '').toLowerCase()) {
    case 'alimentation':
      return 'Alimentation';
    case 'sommeil':
      return 'Sommeil';
    case 'santé':
    case 'sante':
      return 'Santé';
    case 'développement':
    case 'developpement':
      return 'Développement';
    case 'activités':
    case 'activites':
      return 'Activités';
    default:
      return category ?? 'Tous';
  }
}

Color _categoryColor(BuildContext context, String? category) {
  final cs = Theme.of(context).colorScheme;
  switch ((category ?? '').toLowerCase()) {
    case 'alimentation':
      return Colors.orange;
    case 'sommeil':
      return Colors.blue;
    case 'santé':
    case 'sante':
      return Colors.green;
    case 'développement':
    case 'developpement':
      return Colors.purple;
    case 'activités':
    case 'activites':
      return Colors.pink;
    default:
      return cs.primary;
  }
}

IconData _categoryIcon(String category) {
  switch (category.toLowerCase()) {
    case 'alimentation':
      return Icons.restaurant;
    case 'sommeil':
      return Icons.nightlight;
    case 'santé':
    case 'sante':
      return Icons.health_and_safety;
    case 'développement':
    case 'developpement':
      return Icons.psychology;
    case 'activités':
    case 'activites':
      return Icons.sports_esports;
    default:
      return Icons.tips_and_updates;
  }
}

String? _extractAgeRange(TipData tip) {
  // Try to derive an age badge from tags (e.g., '0-3 mois', '3-6m', '6-12 mois')
  for (final tag in tip.tags) {
    final t = tag.trim().toLowerCase();
    if (t.contains('mois') || t.contains('m') || t.contains('ans')) {
      return tag;
    }
  }
  return null;
}
