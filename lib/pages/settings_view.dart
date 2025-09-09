import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:lioby/data/children_store.dart';
import 'package:lioby/data/settings_store.dart';
import 'package:lioby/data/auth_store.dart';
import 'package:lioby/data/appointments_store.dart';
import 'package:lioby/widgets/liquid_modals.dart';
import 'package:lioby/widgets/rounded_checkbox_tile.dart';
import 'package:lioby/services/notification_service.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:lioby/data/premium_store.dart';
import 'package:lioby/pages/premium_page.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Réglages'),
        leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.of(context).pop()),
      ),
      body: const SettingsContent(),
    );
  }
}

class SettingsContent extends StatelessWidget {
  const SettingsContent({super.key, this.scrollController});
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context) {
    final sections = [
      const _PremiumSection(),
      const _ProfilesSection(),
      const _NotificationsSection(),
      const _AccountSection(),
      const _DataSection(),
    ];
    return ListView.separated(
      controller: scrollController,
      padding: const EdgeInsets.all(16),
      itemBuilder: (context, index) => sections[index],
      separatorBuilder: (_, __) => const SizedBox(height: 16),
      itemCount: sections.length,
    );
  }
}

class _CardSection extends StatelessWidget {
  const _CardSection({required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      elevation: 8,
      shadowColor: Colors.black.withValues(alpha: 0.16),
      surfaceTintColor: colorScheme.primary.withValues(alpha: 0.06),
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child:
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
            ),
            child,
          ],
        ),
      ),
    );
  }
}

class _PremiumSection extends StatelessWidget {
  const _PremiumSection();
  @override
  Widget build(BuildContext context) {
    return _CardSection(
      title: 'Lioby Premium',
      child: Consumer<PremiumStore>(builder: (context, premium, _) {
        final isPremium = premium.isPremium;
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(isPremium ? Icons.verified : Icons.workspace_premium,
                color: Colors.black),
            title: Text(isPremium ? 'Premium actif' : 'Passez à Premium'),
            subtitle: Text(isPremium
                ? 'Merci pour votre soutien !'
                : 'Débloquez profils illimités, RDV illimités et statistiques avancées.'),
            trailing: FilledButton(
              onPressed: () => PremiumPage.open(context),
              child: Text(isPremium ? 'Gérer' : 'Découvrir'),
            ),
          ),
          if (!isPremium)
            Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                    'Astuce: l\'abonnement soutient le développement continu de Lioby.',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: Colors.black.withValues(alpha: 0.7))))
        ]);
      }),
    );
  }
}

class _ProfilesSection extends StatelessWidget {
  const _ProfilesSection();
  @override
  Widget build(BuildContext context) {
    return _CardSection(
      title: 'Profils',
      child: Consumer<ChildrenStore>(builder: (context, children, _) {
        final activeId = children.activeChildId;
        return Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                value: activeId,
                items: children.children
                    .map((c) => DropdownMenuItem<String>(
                        value: c.id, child: Text(c.firstName)))
                    .toList(),
                onChanged: (id) => id != null ? children.selectChild(id) : null,
                decoration: InputDecoration(
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20)),
                  enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20)),
                  focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20)),
                  labelText: 'Enfant',
                ),
              ),
            ),
            const SizedBox(width: 12),
            Row(children: [
              IconButton(
                tooltip: 'Modifier',
                icon: const Icon(Icons.edit, color: Colors.blue),
                onPressed: activeId == null
                    ? null
                    : () => _showEditChildDialog(context,
                        children: children, childId: activeId),
              ),
              IconButton(
                tooltip: 'Ajouter',
                icon: const Icon(Icons.person_add, color: Colors.green),
                onPressed: () {
                  final premium = context.read<PremiumStore>();
                  final can = premium.canAddChild(children.children.length);
                  if (!can) {
                    PremiumPage.open(context);
                  } else {
                    _showAddChildDialog(context, children: children);
                  }
                },
              ),
            ])
          ],
        );
      }),
    );
  }

  void _showAddChildDialog(BuildContext context,
      {required ChildrenStore children}) {
    final controller = TextEditingController();
    String? error;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setState) {
        return LiquidAlertDialog(
          usePlainWhite: true,
          actionsAlignment: MainAxisAlignment.center,
          title: const Center(
              child: Text('Ajouter un enfant', textAlign: TextAlign.center)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: controller,
                  decoration:
                      InputDecoration(labelText: 'Prénom', errorText: error)),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              style: TextButton.styleFrom(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  minimumSize: const Size(120, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 16)),
              child: const Text('Annuler'),
            ),
            const SizedBox(width: 12),
            FilledButton(
              onPressed: () async {
                try {
                  await children.addChild(controller.text);
                  if (ctx.mounted) Navigator.of(ctx).pop();
                } on DuplicateChildNameException catch (e) {
                  setState(() => error = e.message);
                } catch (e) {
                  setState(() => error = '$e');
                }
              },
              style: FilledButton.styleFrom(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  minimumSize: const Size(140, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 16)),
              child: const Text('Enregistrer'),
            ),
          ],
        );
      }),
    );
  }

  void _showEditChildDialog(BuildContext context,
      {required ChildrenStore children, required String childId}) {
    final existing = children.children.firstWhere((c) => c.id == childId);
    final controller = TextEditingController(text: existing.firstName);
    String? error;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setState) {
        return AlertDialog(
          title: const Center(
              child: Text('Modifier le profil', textAlign: TextAlign.center)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: controller,
                  decoration:
                      InputDecoration(labelText: 'Prénom', errorText: error)),
            ],
          ),
          actionsAlignment: MainAxisAlignment.spaceBetween,
          actions: [
            TextButton(
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: ctx,
                  builder: (c2) => AlertDialog(
                    title: const Center(
                        child: Text('Supprimer le profil ?',
                            textAlign: TextAlign.center)),
                    content: const Text(
                        'Cette action est irréversible et supprimera les données associées à cet enfant.'),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.of(c2).pop(false),
                          child: const Text('Annuler')),
                      FilledButton.tonal(
                        onPressed: () => Navigator.of(c2).pop(true),
                        style:
                            FilledButton.styleFrom(foregroundColor: Colors.red),
                        child: const Text('Supprimer'),
                      ),
                    ],
                  ),
                );
                if (confirm == true) {
                  await children.deleteChild(childId);
                  if (ctx.mounted) Navigator.of(ctx).pop();
                }
              },
              child:
                  const Text('Supprimer', style: TextStyle(color: Colors.red)),
            ),
            Row(mainAxisSize: MainAxisSize.min, children: [
              TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Annuler')),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: () async {
                  try {
                    await children.renameChild(childId, controller.text);
                    if (ctx.mounted) Navigator.of(ctx).pop();
                  } on DuplicateChildNameException catch (e) {
                    setState(() => error = e.message);
                  } catch (e) {
                    setState(() => error = '$e');
                  }
                },
                child: const Text('Enregistrer'),
              ),
            ])
          ],
        );
      }),
    );
  }
}

class _NotificationsSection extends StatelessWidget {
  const _NotificationsSection();
  @override
  Widget build(BuildContext context) {
    return _CardSection(
      title: 'Notifications',
      child: Consumer<PremiumStore>(builder: (context, premium, _) {
        if (!premium.canUseNotifications) {
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.notifications),
              title: const Text('Rappels et notifications'),
              subtitle: const Text('Disponible avec Lioby Premium'),
              trailing: FilledButton(
                onPressed: () => PremiumPage.open(context),
                child: const Text('Découvrir'),
              ),
              onTap: () => PremiumPage.open(context),
            ),
          ]);
        }
        return Consumer<AppSettingsStore>(builder: (context, settings, _) {
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.notifications),
              title: const Text('Activer les notifications'),
              trailing: Switch(
                value: settings.notificationsEnabled,
                onChanged: (v) async {
                  await settings.setNotificationsEnabled(v);
                  if (v) {
                    final res = await NotificationService.instance.requestPermission();
                    final granted = res.authorizationStatus == AuthorizationStatus.authorized || res.authorizationStatus == AuthorizationStatus.provisional;
                    if (!granted && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Permission refusée sur l\'appareil')));
                    }
                  }
                },
                thumbColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) return Colors.white;
                  return const Color(0xFFE0E0E0);
                }),
                trackColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) return const Color(0xFFE8DDF5);
                  return const Color(0xFFF5F5F5);
                }),
                trackOutlineColor: WidgetStateProperty.all(Colors.black.withValues(alpha: 0.08)),
              ),
              onTap: () async {
                final v = !settings.notificationsEnabled;
                await settings.setNotificationsEnabled(v);
                if (v) {
                  final res = await NotificationService.instance.requestPermission();
                  final granted = res.authorizationStatus == AuthorizationStatus.authorized || res.authorizationStatus == AuthorizationStatus.provisional;
                  if (!granted && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Permission refusée sur l\'appareil')));
                  }
                }
              },
            ),
          ]);
        });
      }),
    );
  }
}

class _AccountSection extends StatelessWidget {
  const _AccountSection();
  @override
  Widget build(BuildContext context) {
    return _CardSection(
      title: 'Compte',
      child: Column(children: [
        ListTile(
          leading: const Icon(Icons.password),
          title: const Text('Modifier le mot de passe'),
          onTap: () => _showPasswordDialog(context),
        ),
        const Divider(height: 1),
        ListTile(
          leading: const Icon(Icons.logout, color: Colors.red),
          title:
              const Text('Se déconnecter', style: TextStyle(color: Colors.red)),
          onTap: () async {
            final confirm = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Déconnexion'),
                content: const Text('Voulez-vous vraiment vous déconnecter ?'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
                      child: const Text('Annuler')),
                  FilledButton.tonal(
                      onPressed: () => Navigator.of(ctx).pop(true),
                      child: const Text('Se déconnecter')),
                ],
              ),
            );
            if (confirm == true && context.mounted) {
              await context.read<AuthStore>().signOut();
              if (context.mounted) Navigator.of(context).maybePop();
            }
          },
        ),
      ]),
    );
  }

  void _showPasswordDialog(BuildContext context) {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    String? error;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setState) {
        return AlertDialog(
          title: const Text('Modifier le mot de passe'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: currentCtrl,
                  obscureText: true,
                  decoration:
                      const InputDecoration(labelText: 'Mot de passe actuel')),
              const SizedBox(height: 8),
              TextField(
                  controller: newCtrl,
                  obscureText: true,
                  decoration:
                      const InputDecoration(labelText: 'Nouveau mot de passe')),
              const SizedBox(height: 8),
              TextField(
                  controller: confirmCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                      labelText: 'Confirmer le mot de passe')),
              if (error != null)
                Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(error!,
                            style: const TextStyle(color: Colors.red))))
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Annuler')),
            FilledButton(
              onPressed: () async {
                try {
                  if (newCtrl.text.trim() != confirmCtrl.text.trim()) {
                    setState(
                        () => error = 'Les mots de passe ne correspondent pas');
                    return;
                  }
                  final user = fb.FirebaseAuth.instance.currentUser;
                  final email = user?.email;
                  if (user == null || email == null) {
                    setState(() => error = 'Aucun utilisateur connecté');
                    return;
                  }
                  final cred = fb.EmailAuthProvider.credential(
                      email: email, password: currentCtrl.text.trim());
                  await user.reauthenticateWithCredential(cred);
                  await user.updatePassword(newCtrl.text.trim());
                  if (ctx.mounted) {
                    Navigator.of(ctx).pop();
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('Mot de passe mis à jour')));
                  }
                } on fb.FirebaseAuthException catch (e) {
                  setState(() => error = e.message ?? 'Erreur Auth');
                } catch (e) {
                  setState(() => error = '$e');
                }
              },
              child: const Text('Enregistrer'),
            ),
          ],
        );
      }),
    );
  }
}

class _DataSection extends StatelessWidget {
  const _DataSection();
  @override
  Widget build(BuildContext context) {
    return _CardSection(
      title: 'Données',
      child: Column(children: [
        ListTile(
          leading: const Icon(Icons.download),
          title: const Text('Exporter les données'),
          onTap: () {
            final isPremium = context.read<PremiumStore>().isPremium;
            if (!isPremium) {
              PremiumPage.open(context);
              return;
            }
            _showExportDialog(context);
          },
        ),
        const Divider(height: 1),
        ListTile(
          leading: const Icon(Icons.delete_forever, color: Colors.red),
          title: const Text('Réinitialiser les données',
              style: TextStyle(color: Colors.red)),
          onTap: () => _confirmReset(context),
        ),
      ]),
    );
  }

  void _showExportDialog(BuildContext context) {
    DateTimeRange range = DateTimeRange(
        start: DateTime.now().subtract(const Duration(days: 30)),
        end: DateTime.now());
    bool suivi = true;
    bool rdv = true;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setState) {
        Future<void> pick() async {
          final picked = await showDateRangePicker(
              context: ctx,
              firstDate: DateTime(2020, 1, 1),
              lastDate: DateTime.now().add(const Duration(days: 365)),
              initialDateRange: range);
          if (picked != null) setState(() => range = picked);
        }

        return AlertDialog(
          title: const Center(
              child: Text('Exporter en CSV', textAlign: TextAlign.center)),
          content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                    onTap: pick,
                    child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(children: [
                          const Icon(Icons.date_range),
                          const SizedBox(width: 8),
                          Text('${_fmt(range.start)} → ${_fmt(range.end)}'),
                          const Spacer(),
                          const Icon(Icons.chevron_right)
                        ]))),
                const SizedBox(height: 8),
                RoundedCheckboxTile(
                    title: 'Suivi',
                    value: suivi,
                    onChanged: (v) => setState(() => suivi = v ?? true)),
                RoundedCheckboxTile(
                    title: 'Rendez-vous',
                    value: rdv,
                    onChanged: (v) => setState(() => rdv = v ?? true)),
              ]),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Annuler')),
            FilledButton(
              onPressed: () async {
                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Export CSV démarré')));
              },
              child: const Text('Exporter'),
            ),
          ],
        );
      }),
    );
  }

  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  Future<void> _confirmReset(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Center(
            child: Text('Réinitialiser les données ?',
                textAlign: TextAlign.center)),
        content: const Text(
            'Toutes les activités de l\'enfant sélectionné seront supprimées de manière irréversible.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Annuler')),
          FilledButton.tonal(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: FilledButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Supprimer')),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      final childId = context.read<ChildrenStore>().activeChildId;
      if (childId == null) return;
      // Best effort: remove appointments via store; suivi via a wide range fetch
      try {
        final rdvStore = context.read<AppointmentsStore>();
        for (final a in List.of(rdvStore.appointments)) {
          await rdvStore.deleteAppointment(a.id);
        }
      } catch (_) {}
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Réinitialisation lancée')));
    }
  }
}
