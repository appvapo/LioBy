import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lioby/data/suivi_store.dart';
import 'package:lioby/models/suivi_models.dart';
import 'package:lioby/pages/stats_view.dart';

class StatsPage extends StatelessWidget {
  const StatsPage({super.key});
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Consumer<SuiviStore>(
        builder: (context, store, _) {
          final treatments = store.treatments;
          final checksMap = <String, List<TreatmentCheck>>{for (final t in treatments) t.id: store.checksForTreatment(t.id)};
          return StatsView(events: store.events, treatments: treatments, treatmentChecksById: checksMap);
        },
      ),
    );
  }
}
