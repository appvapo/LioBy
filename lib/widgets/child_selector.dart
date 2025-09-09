import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lioby/data/children_store.dart';
import 'package:lioby/pages/child_onboarding_page.dart';
import 'package:lioby/data/premium_store.dart';
import 'package:lioby/pages/premium_page.dart';

class ChildSelectorButton extends StatelessWidget {
  const ChildSelectorButton({super.key});

  String _capitalizeFirst(String input) {
    if (input.isEmpty) return input;
    return input[0].toUpperCase() + input.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ChildrenStore>(builder: (context, store, _) {
      final raw = store.activeChild?.firstName ?? 'Enfant';
      final current = _capitalizeFirst(raw.trim());
      return TextButton(
        onPressed: () => _openSelector(context, store),
        style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(current, style: const TextStyle(color: Colors.black)),
            const SizedBox(width: 6),
            const Icon(Icons.expand_more, color: Colors.black, size: 20),
          ],
        ),
      );
    });
  }

  void _openSelector(BuildContext context, ChildrenStore store) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Sélectionner l\'enfant', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                ...store.children.map((c) => ListTile(
                      leading: const Icon(Icons.child_care, color: Colors.black),
                      title: Text(c.firstName),
                      onTap: () async {
                        await store.selectChild(c.id);
                        if (Navigator.of(ctx).canPop()) Navigator.of(ctx).pop();
                      },
                    )),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.add, color: Colors.black),
                  title: const Text('Ajouter un enfant'),
                  onTap: () async {
                    final premium = context.read<PremiumStore>();
                    final can = premium.canAddChild(store.children.length);
                    if (!can) {
                      PremiumPage.open(context);
                      return;
                    }
                    final res = await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ChildOnboardingPage()));
                    if (res == true && Navigator.of(ctx).canPop()) Navigator.of(ctx).pop();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
