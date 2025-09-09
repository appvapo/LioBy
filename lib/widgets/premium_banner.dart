import 'package:flutter/material.dart';
import 'package:lioby/pages/premium_page.dart';

class PremiumInlineBanner extends StatelessWidget {
  const PremiumInlineBanner({super.key, required this.message});
  final String message;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.black.withValues(alpha: 0.1))),
      padding: const EdgeInsets.all(14),
      child: Row(children: [
        const Icon(Icons.lock, color: Colors.black),
        const SizedBox(width: 10),
        Expanded(child: Text(message, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.black))),
        const SizedBox(width: 8),
        FilledButton(
          onPressed: () => PremiumPage.open(context),
          style: FilledButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)), minimumSize: const Size(0, 40), padding: const EdgeInsets.symmetric(horizontal: 12)),
          child: const Text('Débloquer'),
        )
      ]),
    );
  }
}
