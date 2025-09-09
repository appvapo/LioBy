import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:lioby/data/suivi_store.dart';
import 'package:lioby/data/auth_store.dart';
import 'package:lioby/data/appointments_store.dart';
import 'package:lioby/data/tips_store.dart';
import 'package:lioby/data/children_store.dart';
import 'package:lioby/theme.dart';
import 'package:lioby/pages/suivi_page.dart';
import 'package:lioby/pages/stats_page.dart';
import 'package:lioby/pages/rdv_page.dart';
import 'package:lioby/pages/astuce_page.dart';
import 'package:lioby/pages/auth_page.dart';
import 'package:lioby/pages/child_onboarding_page.dart';
import 'package:lioby/pages/settings_view.dart';
import 'package:lioby/widgets/child_selector.dart';
import 'package:lioby/widgets/liquid_glass.dart';
import 'package:lioby/widgets/ai_chat_sheet.dart';
import 'package:lioby/widgets/ai_chat_bubble.dart';
import 'package:lioby/pages/premium_page.dart';
import 'package:lioby/firebase_options.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:lioby/data/settings_store.dart';
import 'package:lioby/data/premium_store.dart';
import 'package:lioby/services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // Initialize notifications (FCM + local)
  await NotificationService.instance.initialize();
  runApp(const AppBootstrap(child: MyApp()));
}

class AppBootstrap extends StatefulWidget {
  const AppBootstrap({super.key, required this.child});
  final Widget child;
  @override
  State<AppBootstrap> createState() => _AppBootstrapState();
}

class _AppBootstrapState extends State<AppBootstrap> {
  String? _scopedChildId;
  bool _wasAuthed = false;

  void _applySideEffects(BuildContext ctx) {
    final auth = ctx.read<AuthStore>();
    final children = ctx.read<ChildrenStore>();
    final suiviStore = ctx.read<SuiviStore>();
    final appointmentsStore = ctx.read<AppointmentsStore>();
    final tipsStore = ctx.read<TipsStore>();

    if (auth.isAuthenticated) {
      if (!_wasAuthed) {
        children.initializeFirebaseListeners();
        tipsStore.initializeFirebaseListeners();
        _wasAuthed = true;
      }
      final cid = children.activeChildId;
      if (cid != null && cid != _scopedChildId) {
        suiviStore.initializeFirebaseListeners(cid);
        appointmentsStore.initializeFirebaseListeners(cid);
        _scopedChildId = cid;
      }
      if (cid == null && _scopedChildId != null) {
        suiviStore.clear();
        appointmentsStore.clear();
        tipsStore.clear();
        children.clear();
        _wasAuthed = false;
        _scopedChildId = null;
      }
    } else {
      if (_wasAuthed || _scopedChildId != null) {
        suiviStore.clear();
        appointmentsStore.clear();
        tipsStore.clear();
        children.clear();
        _wasAuthed = false;
        _scopedChildId = null;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthStore()..init()),
        ChangeNotifierProvider(create: (_) => ChildrenStore()),
        ChangeNotifierProvider(create: (_) => SuiviStore()),
        ChangeNotifierProvider(create: (_) => AppointmentsStore()),
        ChangeNotifierProvider(create: (_) => TipsStore()),
        ChangeNotifierProvider(create: (_) => AppSettingsStore()..load()),
        ChangeNotifierProvider(create: (_) => PremiumStore()..load()),
      ],
      child: Consumer2<AuthStore, ChildrenStore>(
        builder: (context, auth, children, _) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _applySideEffects(context));
          return widget.child;
        },
      ),
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return Consumer<AppSettingsStore>(builder: (context, settings, _) {
      return MaterialApp(
        title: 'Lioby',
        debugShowCheckedModeBanner: false,
        theme: lightTheme,
        locale: const Locale('fr', 'FR'),
        supportedLocales: const [Locale('fr', 'FR'), Locale('en', 'US')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (context, child) {
          return Stack(children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  image: DecorationImage(image: AssetImage('assets/images/lavande.png'), fit: BoxFit.cover),
                ),
              ),
            ),
            if (child != null) child,
          ]);
        },
        home: const AuthGate(child: ChildGate(child: RootNavigationScaffold())),
      );
    });
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key, required this.child});
  final Widget child;
  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      WidgetsBinding.instance.addPostFrameCallback((_) => setState(() => _initialized = true));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthStore>(context);
    if (!_initialized) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return auth.isAuthenticated ? widget.child : const AuthPage();
  }
}

class ChildGate extends StatelessWidget {
  const ChildGate({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    return Consumer2<AuthStore, ChildrenStore>(builder: (context, auth, children, _) {
      if (children.isLoading) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      // If we already have a selected child (e.g., restored from last session), allow access immediately
      if (children.activeChildId != null) {
        return child;
      }
      // Show onboarding ONLY right after signup AND when the user has no children yet
      if (auth.justSignedUp && children.children.isEmpty) {
        return const ChildOnboardingPage();
      }
      // Otherwise, don't force onboarding on login. The user can add/select a child via the header selector.
      return child;
    });
  }
}

class RootNavigationScaffold extends StatefulWidget {
  const RootNavigationScaffold({super.key});

  @override
  State<RootNavigationScaffold> createState() => _RootNavigationScaffoldState();
}

class _RootNavigationScaffoldState extends State<RootNavigationScaffold> {
  int _index = 0;

  final List<Widget> _pages = const [SuiviPage(), StatsPage(), RdvPage(), AstucePage()];

  void _openSettings() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: true,
      enableDrag: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.3),
      builder: (ctx) {
        final maxHeight = MediaQuery.of(ctx).size.height * 0.75;
        return SafeArea(
          top: false,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              constraints: BoxConstraints(maxHeight: maxHeight),
              decoration: BoxDecoration(
                color: Theme.of(ctx).colorScheme.surface,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 20, offset: const Offset(0, -2)),
                  BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 40, offset: const Offset(0, -8)),
                ],
              ),
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 8),
                    Container(width: 44, height: 4, decoration: BoxDecoration(color: Colors.black54.withValues(alpha: 0.3), borderRadius: BorderRadius.circular(4))),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                      child: Stack(children: [
                        const Align(alignment: Alignment.center, child: Text('Réglages', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600))),
                        Align(alignment: Alignment.centerRight, child: IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.of(ctx).pop())),
                      ]),
                    ),
                    const Divider(height: 1),
                    const Expanded(child: SettingsContent()),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _openAiChat() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: true,
      enableDrag: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.3),
      builder: (ctx) => const AiChatSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        elevation: 10,
        shadowColor: Colors.black.withValues(alpha: 0.18),
        scrolledUnderElevation: 0,
        backgroundColor: Colors.grey.shade50,
        automaticallyImplyLeading: false,
        toolbarHeight: 72,
        titleSpacing: 12,
        centerTitle: false,
        title: Row(children: [
          const ChildSelectorButton(),
          const Spacer(),
          Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Text('LioBy', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w700), softWrap: false, overflow: TextOverflow.ellipsis),
                const SizedBox(width: 6),
                SizedBox(
                  width: 44,
                  height: 44,
                  child: IconButton(
                    onPressed: _openSettings,
                    icon: const Icon(Icons.settings, size: 22, color: Colors.black),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ],
            ),
          ),
        ]),
      ),
      body: Stack(children: [
        IndexedStack(index: _index, children: _pages),
        // Draggable AI chat bubble (premium-gated)
        Consumer<PremiumStore>(builder: (context, premium, _) {
          return AiChatDraggableBubble(
            isPremium: premium.isPremium,
            onTapPremium: _openAiChat,
            onTapLocked: () => PremiumPage.open(context),
          );
        }),
      ]),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: SizedBox(
              height: 64,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Liquid glass background
                  const LiquidGlassSurface(borderRadius: BorderRadius.all(Radius.circular(22)), intensity: 18, child: SizedBox()),
                  // Navigation bar content kept crisp on top
                  BottomNavigationBar(
                    currentIndex: _index,
                    onTap: (i) => setState(() => _index = i),
                    type: BottomNavigationBarType.fixed,
                    showSelectedLabels: false,
                    showUnselectedLabels: false,
                    items: const [
                      BottomNavigationBarItem(icon: Icon(Icons.timeline), label: ''),
                      BottomNavigationBarItem(icon: Icon(Icons.bar_chart), label: ''),
                      BottomNavigationBarItem(icon: Icon(Icons.event), label: ''),
                      BottomNavigationBarItem(icon: Icon(Icons.tips_and_updates), label: ''),
                    ],
                    backgroundColor: Colors.transparent,
                    elevation: 0,
                    selectedItemColor: Colors.black,
                    unselectedItemColor: Colors.black,
                    selectedIconTheme: const IconThemeData(color: Colors.black),
                    unselectedIconTheme: IconThemeData(color: Colors.black.withValues(alpha: 0.5)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
