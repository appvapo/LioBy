import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:lioby/data/premium_store.dart';
import 'package:lioby/data/auth_store.dart';
import 'package:lioby/pages/auth_page.dart';

class PremiumPage extends StatelessWidget {
  const PremiumPage({super.key});

  static Future<void> open(BuildContext context) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PremiumPage()));
  }

  @override
  Widget build(BuildContext context) {
    final isPremium = context.watch<PremiumStore>().isPremium;
    return Scaffold(
      appBar: AppBar(title: Text(isPremium ? 'Premium actif' : 'Passer à Premium')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const _HeaderCard(),
            const SizedBox(height: 12),
            const _AiHighlightCard(),
            const SizedBox(height: 12),
            const _BenefitsCard(),
            const SizedBox(height: 12),
            const _PlansCard(),
            const SizedBox(height: 16),
            Center(child: _LegalLinks()),
          ],
        ),
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard();
  @override
  Widget build(BuildContext context) {
    final isPremium = context.watch<PremiumStore>().isPremium;
    return Card(
      color: Colors.white,
      elevation: 8,
      shadowColor: Colors.black.withValues(alpha: 0.16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(color: Colors.amber.withValues(alpha: 0.2), shape: BoxShape.circle),
            child: const Icon(Icons.workspace_premium, color: Colors.black, size: 28),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Lioby Premium', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.black)),
              const SizedBox(height: 6),
              Text(isPremium ? 'Merci pour votre soutien !' : 'Débloquez tout le potentiel de Lioby.', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.black.withValues(alpha: 0.7))),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _AiHighlightCard extends StatelessWidget {
  const _AiHighlightCard();
  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 8,
      shadowColor: Colors.black.withValues(alpha: 0.16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: const LinearGradient(colors: [Color(0xFFF4F0FB), Color(0xFFEDE7F6)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            Container(width: 48, height: 48, decoration: BoxDecoration(color: const Color(0xFFD1C4E9), shape: BoxShape.circle), child: const Icon(Icons.smart_toy_outlined, color: Colors.black, size: 26)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.8), borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xFFB39DDB).withValues(alpha: 0.7))), child: const Text('Nouveau — Assistant IA', style: TextStyle(fontWeight: FontWeight.w700))),
                ]),
                const SizedBox(height: 8),
                Text('Lio Ai', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.black, fontWeight: FontWeight.w800, letterSpacing: -0.2)),
                const SizedBox(height: 4),
                Text('Posez vos questions, recevez des conseils personnalisés et des réponses instantanées. Accessible via la bulle flottante dans l\'app.', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.black.withValues(alpha: 0.8))),
                const SizedBox(height: 8),
                Row(children: const [
                  Icon(Icons.check_circle, color: Colors.black, size: 18), SizedBox(width: 6), Text('Exclusif Premium', style: TextStyle(color: Colors.black)),
                ]),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _BenefitsCard extends StatelessWidget {
  const _BenefitsCard();
  @override
  Widget build(BuildContext context) {
    Widget row(IconData icon, String title, String subtitle) => Row(children: [
          Container(width: 40, height: 40, decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: Colors.black)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)), const SizedBox(height: 2), Text(subtitle, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.black.withValues(alpha: 0.7)))])),
        ]);
    return Card(
      color: Colors.white,
      elevation: 6,
      shadowColor: Colors.black.withValues(alpha: 0.12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Avantages', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          row(Icons.smart_toy_outlined, 'Assistant IA — Lio Ai', 'Posez vos questions, obtenez des conseils personnalisés et des résumés. Exclusif Premium.'),
          const SizedBox(height: 10),
          row(Icons.group, 'Profils illimités', 'Ajoutez tous vos enfants sans limite.'),
          const SizedBox(height: 10),
          row(Icons.event_available, 'Rendez-vous illimités', 'Planifiez sans restriction, avec rappels.'),
          const SizedBox(height: 10),
          row(Icons.bar_chart, 'Statistiques avancées', 'Débloquez la vue hebdomadaire et l\'historique étendu.'),
          const SizedBox(height: 10),
          row(Icons.tips_and_updates, 'Contenus enrichis', 'Plus d\'astuces et d\'outils pour vous guider.'),
        ]),
      ),
    );
  }
}

class _PlansCard extends StatelessWidget {
  const _PlansCard();
  @override
  Widget build(BuildContext context) {
    final premium = context.watch<PremiumStore>();
    final auth = context.watch<AuthStore>();
    final isPremium = premium.isPremium;
    final authed = auth.isAuthenticated;
    return Card(
      color: Colors.white,
      elevation: 6,
      shadowColor: Colors.black.withValues(alpha: 0.12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(isPremium ? 'Abonnement' : 'Choisir une formule', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          if (!isPremium) ...[
            Row(children: [
              Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: const Color(0xFFEDE7F6), borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xFFB39DDB))), child: Row(mainAxisSize: MainAxisSize.min, children: const [Icon(Icons.smart_toy_outlined, size: 16, color: Colors.black), SizedBox(width: 6), Text('Inclut l\'assistant IA Lio Ai', style: TextStyle(color: Colors.black))])),
            ]),
            const SizedBox(height: 12),
            if (!authed) ...[
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AuthPage())),
                  child: const Text('Se connecter pour continuer'),
                ),
              ),
            ] else ...[
              _PlanTile(title: 'Mensuel', price: '2,99 € / mois', highlight: true, onTap: () async {
                await showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Achat via le Store'),
                    content: const Text('Les achats sont gérés par l\'App Store / Google Play. Une fois validé, votre statut Premium sera synchronisé automatiquement sur ce compte.'),
                    actions: [TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('OK'))],
                  ),
                );
              }),
              const SizedBox(height: 8),
              _PlanTile(title: 'Annuel', price: '24,99 € / an', highlight: false, onTap: () async {
                await showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Achat via le Store'),
                    content: const Text('Les achats sont gérés par l\'App Store / Google Play. Une fois validé, votre statut Premium sera synchronisé automatiquement sur ce compte.'),
                    actions: [TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('OK'))],
                  ),
                );
              }),
            ],
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () async {
                  if (!authed) {
                    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AuthPage()));
                    return;
                  }
                  await premium.restore();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Restauration en cours...')));
                  }
                },
                child: const Text('Restaurer un achat'),
              ),
            ),
          ] else ...[
            Container(
              decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.green.withValues(alpha: 0.3))),
              padding: const EdgeInsets.all(16),
              child: Row(children: const [Icon(Icons.verified, color: Colors.green), SizedBox(width: 8), Expanded(child: Text('Votre accès Premium est actif'))]),
            )
          ]
        ]),
      ),
    );
  }
}

class _PlanTile extends StatelessWidget {
  const _PlanTile({required this.title, required this.price, required this.onTap, this.highlight = false});
  final String title;
  final String price;
  final VoidCallback onTap;
  final bool highlight;
  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: highlight ? Colors.black : Colors.black.withValues(alpha: 0.12), width: highlight ? 2 : 1),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, 4))],
        ),
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          Icon(highlight ? Icons.star : Icons.workspace_premium, color: Colors.black),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)), const SizedBox(height: 2), Text(price, style: Theme.of(context).textTheme.bodyMedium)])),
          const Icon(Icons.chevron_right, color: Colors.black),
        ]),
      ),
    );
  }
}

class _LegalLinks extends StatelessWidget {
  const _LegalLinks();
  Future<void> _openUri(String url) async {
    final uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      // ignore failure silently
    }
  }

  @override
  Widget build(BuildContext context) {
    return Wrap(alignment: WrapAlignment.center, spacing: 12, children: [
      TextButton(onPressed: () => _openUri('https://sites.google.com/view/lioby/accueil'), child: const Text('Conditions')),
      TextButton(onPressed: () => _openUri('https://sites.google.com/view/lioby/accueil'), child: const Text('Politique')),
    ]);
  }
}
