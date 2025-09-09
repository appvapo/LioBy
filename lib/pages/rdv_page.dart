import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lioby/widgets/section_containers.dart';
import 'package:lioby/widgets/liquid_glass.dart';
import 'package:lioby/data/appointments_store.dart';
import 'package:lioby/firestore/firestore_data_schema.dart';
import 'package:lioby/data/premium_store.dart';
import 'package:lioby/pages/premium_page.dart';
import 'package:lioby/widgets/premium_banner.dart';

class RdvPage extends StatefulWidget {
  const RdvPage({super.key});

  @override
  State<RdvPage> createState() => _RdvPageState();
}

class _RdvPageState extends State<RdvPage> {
  DateTime _selectedDate = _stripTime(DateTime.now());
  bool _showMonthly = false;
  int _monthOffset = 0; // 0 = current month, +1 next, -1 prev
  bool _openingOverlay = false; // to prevent overlapping modals

  static DateTime _stripTime(DateTime d) => DateTime(d.year, d.month, d.day);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PageTitleContainer(
              title: 'Rendez-vous',
              leading: _GlassIconButton(
                icon: Icons.add,
                onPressed: () async {
                    final ok = _ensureCanCreateAppointment();
                    if (ok) {
                      await _openCreateDialog(context, presetDate: _selectedDate);
                    }
                  },
                tooltip: 'Ajouter un rendez-vous',
              ),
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
                        _openRemindersSheet();
                      },
                      child: const Center(child: Icon(Icons.notifications_none, color: Colors.black)),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: IconButton(
                onPressed: () => setState(() => _showMonthly = !_showMonthly),
                tooltip:
                    _showMonthly ? 'Masquer calendrier' : 'Afficher calendrier',
                icon: Icon(_showMonthly ? Icons.expand_less : Icons.expand_more,
                    color: Colors.black),
              ),
            ),
            const SizedBox(height: 28),
            _HorizontalDayStrip(
              selectedDate: _selectedDate,
              hasAppointment: (date) => _hasAppointmentOn(context, date),
              hasImportant: (date) => _hasImportantOn(context, date),
              onSelect: (date) => _onSelectDate(date),
              onSelectorTap: (date) => _onSelectorTap(date),
            ),
            AnimatedCrossFade(
              firstChild: const SizedBox.shrink(),
              secondChild: Padding(
                padding: const EdgeInsets.only(top: 12),
                child: _MonthlyCalendar(
                  baseMonth:
                      DateTime(DateTime.now().year, DateTime.now().month),
                  monthOffset: _monthOffset,
                  onPrevious: () => setState(() => _monthOffset -= 1),
                  onNext: () => setState(() => _monthOffset += 1),
                  isDisabled: (d) => d.isBefore(_stripTime(DateTime.now())),
                  isSelected: (d) => _stripTime(d) == _selectedDate,
                  hasAppointment: (d) => _hasAppointmentOn(context, d),
                  hasImportant: (d) => _hasImportantOn(context, d),
                  onTap: (d) {
                    setState(() => _selectedDate = _stripTime(d));
                    setState(() => _showMonthly = false);
                    _onDayTap(d);
                  },
                ),
              ),
              crossFadeState: _showMonthly
                  ? CrossFadeState.showSecond
                  : CrossFadeState.showFirst,
              duration: const Duration(milliseconds: 200),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    _maybeLimitBanner(context),
                    _SelectedDaySummary(
                      date: _selectedDate,
                      count: _countForDay(context, _selectedDate),
                      onView: () => _openDayListDialog(_selectedDate),
                      onAdd: () =>
                          _openCreateDialog(context, presetDate: _selectedDate),
                    ),
                    const SizedBox(height: 12),
                    Consumer<AppointmentsStore>(builder: (context, store, _) {
                      if (store.isLoading) {
                        return const RoundedSection(
                            child: Center(child: CircularProgressIndicator()));
                      }
                      if (store.appointments.isEmpty) {
                        return RoundedSection(
                            child: _EmptyState(
                                onCreate: () => _openCreateDialog(context,
                                    presetDate: _selectedDate)));
                      }
                      final upcoming = store.getUpcomingAppointments()
                        ..sort((a, b) => a.date.compareTo(b.date));
                      final past = store.appointments
                          .where((a) => a.date.isBefore(DateTime.now()))
                          .toList()
                        ..sort((a, b) => b.date.compareTo(a.date));
                      return Column(children: [
                        _SummaryCard(
                          title: 'Prochains rendez-vous',
                          items: upcoming.take(3).toList(),
                          muted: false,
                          onTapItem: (a) => _openDetailsDialog(a),
                        ),
                        const SizedBox(height: 12),
                        _SummaryCard(
                          title: 'Derniers RDV passés',
                          items: past.take(3).toList(),
                          muted: true,
                          onTapItem: (a) => _openDetailsDialog(a),
                        ),
                      ]);
                    })
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _hasAppointmentOn(BuildContext context, DateTime date) {
    final d = _stripTime(date);
    final store = Provider.of<AppointmentsStore>(context, listen: false);
    return store.appointments.any((a) => _stripTime(a.date) == d);
  }

  bool _hasImportantOn(BuildContext context, DateTime date) {
    final d = _stripTime(date);
    final store = Provider.of<AppointmentsStore>(context, listen: false);
    return store.appointments
        .any((a) => _stripTime(a.date) == d && a.isImportant);
  }

  int _countForDay(BuildContext context, DateTime date) {
    final d = _stripTime(date);
    final store = Provider.of<AppointmentsStore>(context, listen: false);
    return store.appointments.where((a) => _stripTime(a.date) == d).length;
  }

  void _onSelectDate(DateTime date) {
    setState(() => _selectedDate = _stripTime(date));
  }

  void _onSelectorTap(DateTime date) {
    setState(() => _selectedDate = _stripTime(date));
    if (_ensureCanCreateAppointment()) {
      _openCreateDialog(context, presetDate: date);
    }
  }

  void _onDayTap(DateTime date) {
    final store = Provider.of<AppointmentsStore>(context, listen: false);
    final sameDay = _stripTime;
    final list = store.appointments
        .where((a) => sameDay(a.date) == sameDay(date))
        .toList();
    if (list.isEmpty) {
      if (_ensureCanCreateAppointment()) {
        _openCreateDialog(context, presetDate: date);
      }
    } else {
      _openDayListDialog(date);
    }
  }

  Future<void> _openDayListDialog(DateTime date) async {
    if (_openingOverlay) return;
    _openingOverlay = true;
    final store = Provider.of<AppointmentsStore>(context, listen: false);
    final d = _stripTime(date);
    final items = store.appointments
        .where((a) => _stripTime(a.date) == d)
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Center(
            child: Text('RDV du ${_fmtDay(d)}', textAlign: TextAlign.center)),
        content: SizedBox(
            width: 360,
            child: items.isEmpty
                ? const Text('Aucun rendez-vous')
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: items
                        .map((a) => ListTile(
                              title: Text(a.title),
                              subtitle: Text(_fmtTime(a.date)),
                              trailing: a.isImportant
                                  ? const Icon(Icons.priority_high,
                                      color: Colors.red)
                                  : null,
                              onTap: () {
                                Navigator.of(ctx).pop();
                                _openDetailsDialog(a);
                              },
                            ))
                        .toList())),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Fermer')),
          FilledButton.icon(
              onPressed: () {
                Navigator.of(ctx).pop();
                _openCreateDialog(context, presetDate: d);
              },
              icon: const Icon(Icons.add),
              label: const Text('Ajouter')),
        ],
      ),
    );
    _openingOverlay = false;
  }

  Future<void> _openDetailsDialog(AppointmentData a) async {
    if (_openingOverlay) return;
    _openingOverlay = true;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Center(child: Text(a.title, textAlign: TextAlign.center)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Icon(Icons.event, size: 18),
              const SizedBox(width: 8),
              Text(_fmtDate(a.date))
            ]),
            const SizedBox(height: 8),
            if (a.description != null && a.description!.isNotEmpty)
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.notes, size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text(a.description!))
              ]),
            if (a.location != null && a.location!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(children: [
                const Icon(Icons.place, size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text(a.location!))
              ]),
            ],
            if (a.doctorName != null && a.doctorName!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(children: [
                const Icon(Icons.person, size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text(a.doctorName!))
              ]),
            ],
            const SizedBox(height: 8),
            Row(children: [
              const Icon(Icons.flag, size: 18),
              const SizedBox(width: 8),
              Text(a.isImportant ? 'Important' : 'Normal')
            ]),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(
                child: FilledButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    _openCreateDialog(context, presetDate: a.date, edit: a);
                  },
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Modifier'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (c2) => AlertDialog(
                        title: const Center(
                            child: Text('Supprimer ?', textAlign: TextAlign.center)),
                        content: const Text('Cette action est irréversible.'),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.of(c2).pop(false),
                              child: const Text('Annuler')),
                          FilledButton(
                              onPressed: () => Navigator.of(c2).pop(true),
                              child: const Text('Supprimer'))
                        ],
                      ),
                    );
                    if (confirm == true) {
                      final store = Provider.of<AppointmentsStore>(context, listen: false);
                      await store.deleteAppointment(a.id);
                      if (context.mounted) Navigator.of(ctx).pop();
                    }
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: Theme.of(ctx).colorScheme.error,
                    foregroundColor: Theme.of(ctx).colorScheme.onError,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Supprimer'),
                ),
              ),
            ]),
            const SizedBox(height: 12),
            Center(
              child: TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Fermer'),
              ),
            ),
          ],
        ),
      ),
    );
    _openingOverlay = false;
  }

  bool _ensureCanCreateAppointment() {
    final premium = Provider.of<PremiumStore>(context, listen: false);
    final count = Provider.of<AppointmentsStore>(context, listen: false).appointments.length;
    if (!premium.canCreateAppointment(count)) {
      PremiumPage.open(context);
      return false;
    }
    return true;
  }

  Widget _maybeLimitBanner(BuildContext context) {
    final premium = Provider.of<PremiumStore>(context);
    if (premium.isPremium) return const SizedBox.shrink();
    final count = Provider.of<AppointmentsStore>(context).appointments.length;
    final limit = premium.freeMaxAppointmentsPerChild;
    if (count < limit) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: PremiumInlineBanner(message: 'Limite atteinte: ${limit} RDV en gratuit. Débloquez les RDV illimités.'),
    );
  }

  Future<void> _openCreateDialog(BuildContext context,
      {DateTime? presetDate, AppointmentData? edit}) async {
    if (_openingOverlay) return;
    _openingOverlay = true;
    final titleCtrl = TextEditingController(text: edit?.title ?? '');
    final descCtrl = TextEditingController(text: edit?.description ?? '');
    final locationCtrl = TextEditingController(text: edit?.location ?? '');
    final doctorCtrl = TextEditingController(text: edit?.doctorName ?? '');
    DateTime? dateTime = edit?.date ?? presetDate ?? DateTime.now();
    bool isImportant = edit?.isImportant ?? false;

    Future<void> pickDateTime() async {
      final now = DateTime.now();
      final date = await showDatePicker(
          context: context,
          initialDate: dateTime ?? now,
          firstDate: now,
          lastDate: now.add(const Duration(days: 365 * 3)));
      if (date == null) return;
      final time = await showTimePicker(
          context: context,
          initialTime: TimeOfDay.fromDateTime(dateTime ?? now));
      if (time == null) return;
      dateTime =
          DateTime(date.year, date.month, date.day, time.hour, time.minute);
      setState(() {});
    }

    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Center(
            child: Text(edit == null ? 'Nouveau R.D.V' : 'Modifier le R.D.V',
                textAlign: TextAlign.center)),
        actionsAlignment: MainAxisAlignment.center,
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Titre')),
              const SizedBox(height: 8),
              TextField(
                  controller: descCtrl,
                  decoration: const InputDecoration(labelText: 'Notes'),
                  maxLines: 3),
              const SizedBox(height: 8),
              TextField(
                  controller: locationCtrl,
                  decoration: const InputDecoration(labelText: 'Lieu')),
              const SizedBox(height: 8),
              TextField(
                  controller: doctorCtrl,
                  decoration: const InputDecoration(labelText: 'Médecin')),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                    child: Text(dateTime != null
                        ? _fmtDate(dateTime!)
                        : 'Date et heure')),
                OutlinedButton.icon(
                    onPressed: pickDateTime,
                    icon: const Icon(Icons.calendar_today,
                        color: Colors.black, size: 18),
                    label: const Text('Date',
                        style: TextStyle(color: Colors.black)))
              ]),
              const SizedBox(height: 8),
              SwitchListTile(
                value: isImportant,
                onChanged: (v) {
                  isImportant = v;
                  (ctx as Element).markNeedsBuild();
                },
                title: const Text('Marquer comme important'),
                contentPadding: EdgeInsets.zero,
              )
            ],
          ),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop('cancel'),
            style: OutlinedButton.styleFrom(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12))),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop('save'),
            style: FilledButton.styleFrom(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12))),
            child: Text(edit == null ? 'Créer' : 'Enregistrer'),
          ),
        ],
      ),
    );

    if (result == 'save') {
      if ((titleCtrl.text.trim()).isEmpty || dateTime == null) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Titre et date/heure requis')));
        }
        _openingOverlay = false;
        return;
      }
      final store = Provider.of<AppointmentsStore>(context, listen: false);
      if (edit == null) {
        await store.addAppointment(
          title: titleCtrl.text.trim(),
          date: dateTime!,
          description:
              descCtrl.text.trim().isEmpty ? null : descCtrl.text.trim(),
          location: locationCtrl.text.trim().isEmpty
              ? null
              : locationCtrl.text.trim(),
          doctorName:
              doctorCtrl.text.trim().isEmpty ? null : doctorCtrl.text.trim(),
          isImportant: isImportant,
        );
        if (context.mounted)
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('R.D.V créé')));
      } else {
        final updated = AppointmentData(
          id: edit.id,
          title: titleCtrl.text.trim(),
          date: dateTime!,
          createdAt: edit.createdAt,
          description:
              descCtrl.text.trim().isEmpty ? null : descCtrl.text.trim(),
          location: locationCtrl.text.trim().isEmpty
              ? null
              : locationCtrl.text.trim(),
          doctorName:
              doctorCtrl.text.trim().isEmpty ? null : doctorCtrl.text.trim(),
          isCompleted: edit.isCompleted,
          isImportant: isImportant,
        );
        await store.updateAppointment(updated);
        if (context.mounted)
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('R.D.V mis à jour')));
      }
    }
    _openingOverlay = false;
  }

  void _openRemindersSheet() {
    if (_openingOverlay) return;
    final premium = context.read<PremiumStore>();
    if (!premium.canUseNotifications) {
      PremiumPage.open(context);
      return;
    }
    _openingOverlay = true;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) {
        bool enableReminders = true;
        String when = '1 jour avant';
        String second = '2 heures avant';
        return StatefulBuilder(builder: (ctx, setSt) {
          return Padding(
            padding:
                EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Stack(children: [
                      Align(
                          alignment: Alignment.center,
                          child: Text('Rappels',
                              style: Theme.of(ctx).textTheme.titleLarge)),
                      const Align(
                          alignment: Alignment.centerLeft,
                          child:
                              Icon(Icons.notifications, color: Colors.black)),
                    ]),
                    const SizedBox(height: 8),
                    ListTile(
                      title: const Text('Activer les rappels'),
                      trailing: Switch(
                        value: enableReminders,
                        onChanged: (v) => setSt(() => enableReminders = v),
                        thumbColor: WidgetStateProperty.resolveWith((states) {
                          if (states.contains(WidgetState.selected))
                            return Colors.white;
                          return const Color(0xFFE0E0E0);
                        }),
                        trackColor: WidgetStateProperty.resolveWith((states) {
                          if (states.contains(WidgetState.selected))
                            return const Color(0xFFE8DDF5);
                          return const Color(0xFFF5F5F5);
                        }),
                        trackOutlineColor: WidgetStateProperty.all(
                            Colors.black.withValues(alpha: 0.08)),
                      ),
                      onTap: () =>
                          setSt(() => enableReminders = !enableReminders),
                      contentPadding: EdgeInsets.zero,
                    ),
                    const SizedBox(height: 8),
                    _DropdownRow(
                      label: 'Rappel principal',
                      value: when,
                      values: const [
                        '30 min avant',
                        '1 heure avant',
                        '2 heures avant',
                        '1 jour avant',
                        '2 jours avant'
                      ],
                      onChanged: (v) => setSt(() => when = v ?? when),
                    ),
                    const SizedBox(height: 8),
                    _DropdownRow(
                      label: 'Second rappel',
                      value: second,
                      values: const [
                        'Aucun',
                        '30 min avant',
                        '1 heure avant',
                        '2 heures avant',
                        '1 jour avant'
                      ],
                      onChanged: (v) => setSt(() => second = v ?? second),
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          child: const Text('Fermer')),
                    )
                  ],
                ),
              ),
            ),
          );
        });
      },
    ).whenComplete(() {
      _openingOverlay = false;
    });
  }

  String _fmtDate(DateTime d) {
    final two = (int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
  }

  String _fmtTime(DateTime d) {
    final two = (int n) => n.toString().padLeft(2, '0');
    return '${two(d.hour)}:${two(d.minute)}';
  }

  String _fmtDay(DateTime d) {
    const names = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];
    final wd = d.weekday; // 1-7 Mon-Sun
    final two = (int n) => n.toString().padLeft(2, '0');
    return '${names[wd - 1]} ${two(d.day)}/${two(d.month)}';
  }
}

class _HorizontalDayStrip extends StatefulWidget {
  const _HorizontalDayStrip(
      {required this.selectedDate,
      required this.onSelect,
      required this.onSelectorTap,
      required this.hasAppointment,
      required this.hasImportant});
  final DateTime selectedDate;
  final void Function(DateTime) onSelect;
  final void Function(DateTime) onSelectorTap;
  final bool Function(DateTime) hasAppointment;
  final bool Function(DateTime) hasImportant;

  @override
  State<_HorizontalDayStrip> createState() => _HorizontalDayStripState();
}

class _HorizontalDayStripState extends State<_HorizontalDayStrip> {
  PageController? _pageController;
  double? _lastViewportFraction;
  static const double _chipWidth = 68; // visual width per day
  static const double _spacing = 8; // horizontal space between items
  static const int _totalDays = 90; // from today

  late final DateTime _start =
      DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);

  int _indexForDate(DateTime d) {
    final date = DateTime(d.year, d.month, d.day);
    final diff = date.difference(_start).inDays;
    return diff.clamp(0, _totalDays - 1);
  }

  DateTime _dateForIndex(int i) => _start.add(Duration(days: i));

  void _ensureController(double viewportWidth) {
    final vf = (_chipWidth + _spacing) / viewportWidth;
    if (_pageController == null || _lastViewportFraction != vf) {
      final initial = _indexForDate(widget.selectedDate);
      _pageController?.dispose();
      _pageController =
          PageController(initialPage: initial, viewportFraction: vf);
      _lastViewportFraction = vf;
    }
  }

  void _animateToIndex(int index) {
    final c = _pageController;
    if (c == null) return;
    c.animateToPage(index,
        duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
  }

  @override
  void didUpdateWidget(covariant _HorizontalDayStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedDate != widget.selectedDate &&
        _pageController != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _animateToIndex(_indexForDate(widget.selectedDate));
      });
    }
  }

  @override
  void dispose() {
    _pageController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 100,
      child: LayoutBuilder(builder: (context, constraints) {
        final viewport = constraints.maxWidth;
        _ensureController(viewport);
        final controller = _pageController!;
        final fractionalIndex = controller.hasClients
            ? (controller.page ?? controller.initialPage.toDouble())
            : controller.initialPage.toDouble();

        return Stack(
          alignment: Alignment.center,
          children: [
            ShaderMask(
              shaderCallback: (Rect r) => const LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  Colors.transparent,
                  Colors.black,
                  Colors.black,
                  Colors.transparent
                ],
                stops: [0.0, 0.06, 0.94, 1.0],
              ).createShader(r),
              blendMode: BlendMode.dstIn,
              child: PageView.builder(
                controller: controller,
                scrollDirection: Axis.horizontal,
                itemCount: _totalDays,
                physics:
                    const PageScrollPhysics(parent: BouncingScrollPhysics()),
                onPageChanged: (i) => widget.onSelect(_dateForIndex(i)),
                itemBuilder: (ctx, i) {
                  final date = _dateForIndex(i);
                  final isSelected = date.year == widget.selectedDate.year &&
                      date.month == widget.selectedDate.month &&
                      date.day == widget.selectedDate.day;
                  final isToday = date.year == _start.year &&
                      date.month == _start.month &&
                      date.day == _start.day;
                  final disabled = date.isBefore(_start);

                  final dist = (i - fractionalIndex).abs();
                  final proximity = (1.0 - dist).clamp(0.0, 1.0);

                  return Center(
                    child: GestureDetector(
                      onTap: disabled ? null : () => _animateToIndex(i),
                      child: _DayChip(
                        date: date,
                        isSelected: isSelected,
                        isToday: isToday,
                        disabled: disabled,
                        showDot: widget.hasAppointment(date),
                        important: widget.hasImportant(date),
                        proximity: proximity,
                        onTap: null,
                      ),
                    ),
                  );
                },
              ),
            ),
            // Center selector overlay (fixed and tappable to add RDV)
            GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () {
                final page = controller.hasClients
                    ? (controller.page ?? controller.initialPage.toDouble())
                    : controller.initialPage.toDouble();
                final int centerIndex = page.round().clamp(0, _totalDays - 1);
                final date = _dateForIndex(centerIndex);
                widget.onSelect(date);
                widget.onSelectorTap(date);
              },
              child: Container(
                width: _chipWidth + 8,
                height: 88,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border:
                      Border.all(color: Colors.black.withValues(alpha: 0.12)),
                  color: Colors.transparent,
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip(
      {required this.date,
      required this.isSelected,
      required this.isToday,
      required this.disabled,
      required this.showDot,
      required this.important,
      this.onTap,
      this.proximity = 0});
  final DateTime date;
  final bool isSelected;
  final bool isToday;
  final bool disabled;
  final bool showDot;
  final bool important;
  final VoidCallback? onTap;
  final double proximity; // 0..1 distance to center for floating effect

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dayNames = const ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];
    final label = dayNames[date.weekday - 1];
    final number = date.day.toString();

    // Colors without background: emphasize selected day with primary text, others black with varying alpha
    Color textColor;
    if (isSelected) {
      textColor = cs.primary;
    } else if (isToday) {
      textColor = Colors.black;
    } else {
      final base = 0.70 + 0.30 * proximity; // fade less near center
      textColor = Colors.black.withValues(alpha: base);
    }

    final scale = 1.0 + 0.08 * proximity;
    final lift = 2.0 * proximity;

    return GestureDetector(
      onTap: onTap,
      child: Opacity(
        opacity: disabled ? 0.5 : 1,
        child: SizedBox(
          width: 68,
          child: Transform.translate(
            offset: Offset(0, -lift),
            child: Transform.scale(
              scale: scale,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(label,
                        style:
                            TextStyle(color: textColor, fontSize: 12, shadows: [
                          Shadow(
                              color: Colors.black
                                  .withValues(alpha: 0.10 * proximity),
                              blurRadius: 6,
                              offset: const Offset(0, 2))
                        ])),
                    const SizedBox(height: 2),
                    Text(number,
                        style: TextStyle(
                            color: textColor,
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                            shadows: [
                              Shadow(
                                  color: Colors.black
                                      .withValues(alpha: 0.12 * proximity),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3))
                            ])),
                    const SizedBox(height: 6),
                    if (showDot)
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                            color: important ? Colors.red : Colors.green,
                            shape: BoxShape.circle),
                      )
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MonthlyCalendar extends StatelessWidget {
  const _MonthlyCalendar(
      {required this.baseMonth,
      required this.monthOffset,
      required this.onPrevious,
      required this.onNext,
      required this.onTap,
      required this.isDisabled,
      required this.isSelected,
      required this.hasAppointment,
      required this.hasImportant});
  final DateTime baseMonth;
  final int monthOffset;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final void Function(DateTime) onTap;
  final bool Function(DateTime) isDisabled;
  final bool Function(DateTime) isSelected;
  final bool Function(DateTime) hasAppointment;
  final bool Function(DateTime) hasImportant;

  DateTime get currentMonth =>
      DateTime(baseMonth.year, baseMonth.month + monthOffset);

  @override
  Widget build(BuildContext context) {
    final month = currentMonth;
    final firstDayOfMonth = DateTime(month.year, month.month, 1);
    final daysInMonth = DateUtils.getDaysInMonth(month.year, month.month);
    final firstWeekday = firstDayOfMonth.weekday; // 1 Mon ... 7 Sun
    final leadingEmpty = (firstWeekday - 1) % 7; // start from Monday

    final items = <Widget>[];
    // Weekday headers
    const weekdayNames = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];
    for (final w in weekdayNames) {
      items.add(Center(
          child: Text(w,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: Colors.black.withValues(alpha: 0.6)))));
    }

    // Empty placeholders
    for (int i = 0; i < leadingEmpty; i++) {
      items.add(const SizedBox());
    }

    for (int d = 1; d <= daysInMonth; d++) {
      final date = DateTime(month.year, month.month, d);
      final disabled = isDisabled(date);
      final selected = isSelected(date);
      final has = hasAppointment(date);
      final imp = hasImportant(date);
      final cs = Theme.of(context).colorScheme;
      Color bg;
      Color fg;
      if (selected) {
        bg = cs.primary;
        fg = cs.onPrimary;
      } else {
        bg = Colors.white;
        fg = Colors.black;
      }
      items.add(
        GestureDetector(
          onTap: disabled ? null : () => onTap(date),
          child: Opacity(
            opacity: disabled ? 0.5 : 1,
            child: Container(
              margin: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(10),
                  border:
                      Border.all(color: Colors.black.withValues(alpha: 0.06))),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('$d',
                      style: TextStyle(color: fg, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  if (has)
                    Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                            color: imp ? Colors.red : Colors.green,
                            shape: BoxShape.circle)),
                ],
              ),
            ),
          ),
        ),
      );
    }

    // Fill the grid to complete weeks
    while (items.length % 7 != 0) {
      items.add(const SizedBox());
    }

    final title = '${_monthName(month.month)} ${month.year}';

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragEnd: (details) {
        final vx = details.velocity.pixelsPerSecond.dx;
        if (vx < -150) {
          onNext();
        } else if (vx > 150) {
          onPrevious();
        }
      },
      child: RoundedSection(
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                    onPressed: onPrevious,
                    icon: const Icon(Icons.chevron_left, color: Colors.black)),
                Expanded(
                    child: Center(
                        child: Text(title,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(color: Colors.black)))),
                IconButton(
                    onPressed: onNext,
                    icon: const Icon(Icons.chevron_right, color: Colors.black)),
              ],
            ),
            const SizedBox(height: 8),
            GridView.count(
              shrinkWrap: true,
              crossAxisCount: 7,
              childAspectRatio: 1.2,
              physics: const NeverScrollableScrollPhysics(),
              children: items,
            ),
          ],
        ),
      ),
    );
  }

  String _monthName(int month) {
    const months = [
      'Janvier',
      'Février',
      'Mars',
      'Avril',
      'Mai',
      'Juin',
      'Juillet',
      'Août',
      'Septembre',
      'Octobre',
      'Novembre',
      'Décembre'
    ];
    return months[month - 1];
  }
}

class _SelectedDaySummary extends StatelessWidget {
  const _SelectedDaySummary(
      {required this.date,
      required this.count,
      required this.onView,
      required this.onAdd});
  final DateTime date;
  final int count;
  final VoidCallback onView;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final two = (int n) => n.toString().padLeft(2, '0');
    final label = '${two(date.day)}/${two(date.month)}/${date.year}';
    return RoundedSection(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sélection',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.black.withValues(alpha: 0.6),
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: Theme.of(
                    context,
                  ).textTheme.titleMedium?.copyWith(color: Colors.black),
                ),
                Text(
                  '$count rendez-vous',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.black.withValues(alpha: 0.7),
                      ),
                ),
              ],
            ),
          ),
          TextButton(onPressed: onView, child: const Text('Voir')),
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard(
      {required this.title,
      required this.items,
      required this.muted,
      required this.onTapItem});
  final String title;
  final List<AppointmentData> items;
  final bool muted;
  final void Function(AppointmentData) onTapItem;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return RoundedSection(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title,
            style: textTheme.titleMedium?.copyWith(color: Colors.black)),
        const SizedBox(height: 8),
        if (items.isEmpty)
          Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text('Aucun élément', style: textTheme.bodyMedium))
        else
          ...items.map((a) => ListTile(
                contentPadding: EdgeInsets.zero,
                onTap: () => onTapItem(a),
                leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: Colors.black.withValues(alpha: 0.08))),
                    child: Icon(
                        a.isImportant ? Icons.priority_high : Icons.event,
                        color: a.isImportant ? Colors.red : Colors.black)),
                title: Text(a.title,
                    style: muted
                        ? textTheme.bodyMedium?.copyWith(
                            decoration: TextDecoration.lineThrough,
                            color: Colors.black.withValues(alpha: 0.7))
                        : textTheme.titleSmall?.copyWith(color: Colors.black)),
                subtitle: Text(_formatShort(a.date),
                    style: textTheme.bodySmall
                        ?.copyWith(color: Colors.black.withValues(alpha: 0.6))),
                trailing: a.isCompleted
                    ? const Icon(Icons.check_circle, color: Colors.green)
                    : null,
              )),
      ]),
    );
  }

  String _formatShort(DateTime d) {
    final two = (int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)} ${two(d.hour)}:${two(d.minute)}';
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onCreate});
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.black.withValues(alpha: 0.1)),
            ),
            child: const Icon(Icons.event_available,
                color: Colors.black, size: 32),
          ),
          const SizedBox(height: 12),
          Text('Aucun rendez-vous',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          Text('Planifiez votre prochain R.D.V en appuyant sur le bouton.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurface.withValues(alpha: 0.7)),
              textAlign: TextAlign.center,
              softWrap: true),
          const SizedBox(height: 16),
          FilledButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.add),
              label: const Text('Nouveau R.D.V')),
        ],
      ),
    );
  }
}

class _DropdownRow extends StatelessWidget {
  const _DropdownRow(
      {required this.label,
      required this.value,
      required this.values,
      required this.onChanged});
  final String label;
  final String value;
  final List<String> values;
  final void Function(String?) onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Expanded(
          child: Text(label, style: Theme.of(context).textTheme.bodyMedium)),
      const SizedBox(width: 12),
      DropdownButton<String>(
        value: value,
        items: values
            .map((v) => DropdownMenuItem<String>(value: v, child: Text(v)))
            .toList(),
        onChanged: onChanged,
      )
    ]);
  }
}

class _GlassIconButton extends StatelessWidget {
  const _GlassIconButton(
      {required this.icon, required this.onPressed, this.tooltip});
  final IconData icon;
  final VoidCallback onPressed;
  final String? tooltip;

  static const double _kCornerRadius = 10;

  @override
  Widget build(BuildContext context) {
    final btn = SizedBox(
      width: 40,
      height: 40,
      child: Material(
        color: Colors.transparent,
        child: LiquidGlassSurface(
          borderRadius: BorderRadius.circular(_kCornerRadius),
          intensity: 20,
          tintAlpha: 0.20,
          strokeAlpha: 0.20,
          shadow: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(_kCornerRadius),
            onTap: onPressed,
            child: Center(child: Icon(icon, color: Colors.black)),
          ),
        ),
      ),
    );
    return tooltip == null ? btn : Tooltip(message: tooltip!, child: btn);
  }
}
