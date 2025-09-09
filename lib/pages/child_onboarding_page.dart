import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lioby/data/children_store.dart';
import 'package:lioby/data/auth_store.dart';

class ChildOnboardingPage extends StatefulWidget {
  const ChildOnboardingPage({super.key});
  @override
  State<ChildOnboardingPage> createState() => _ChildOnboardingPageState();
}

class _ChildOnboardingPageState extends State<ChildOnboardingPage> {
  final _ctrl = TextEditingController();
  bool _saving = false;

  Future<void> _save() async {
    final name = _ctrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Entrez le prénom de l\'enfant')));
      return;
    }
    setState(() => _saving = true);
    try {
      await Provider.of<ChildrenStore>(context, listen: false).addChild(name);
      // Clear the one-time signup flag so onboarding won't be forced again
      Provider.of<AuthStore>(context, listen: false).clearJustSignedUp();
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      String msg = 'Erreur: $e';
      try {
        // ignore: avoid_dynamic_calls
        final code = (e as dynamic).code as String?;
        if (code == 'permission-denied') {
          msg = "Permission Firestore refusée. En mode aperçu, l'enregistrement se fera en local. Connectez-vous pour synchroniser.";
        }
      } catch (_) {}
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthStore>(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Votre enfant'),
        actions: [
          if (auth.isAuthenticated)
            IconButton(
              icon: const Icon(Icons.logout),
              color: Colors.black,
              tooltip: 'Se déconnecter',
              onPressed: () async {
                await Provider.of<AuthStore>(context, listen: false).signOut();
              },
            )
          else
            TextButton(
              onPressed: () => Navigator.of(context).maybePop(),
              child: const Text('Connexion'),
            ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Align(
            alignment: Alignment.center, // centered vertically
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Transform.translate(
                    offset: const Offset(0, -96),
                    child: Text(
                      'Re-coucou 👋',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.displaySmall?.copyWith(
                            color: Colors.black,
                            fontWeight: FontWeight.w300,
                            fontSize: 44,
                          ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Pour personnaliser le suivi, indiquez le prénom de votre enfant.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.black.withValues(alpha: 0.7)),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _ctrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Prénom de l\'enfant',
                      hintText: 'Ex: Léa',
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _saving ? null : _save,
                      style: FilledButton.styleFrom(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: _saving
                          ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Text('Continuer'),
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
}
