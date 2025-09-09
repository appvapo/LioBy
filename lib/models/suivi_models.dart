import 'package:flutter/material.dart';

// Shared enum for suivi types
enum SuiviType { couche, biberon, allaitement, lit }

class SuiviEvent {
  SuiviEvent.couche({required this.time, required this.coucheKind})
      : type = SuiviType.couche,
        ml = null,
        sleepDuration = null,
        nursingDuration = null,
        nursingSide = null,
        nursingLeft = null,
        nursingRight = null;

  SuiviEvent.biberon({required this.time, required this.ml})
      : type = SuiviType.biberon,
        coucheKind = null,
        sleepDuration = null,
        nursingDuration = null,
        nursingSide = null,
        nursingLeft = null,
        nursingRight = null;

  // Legacy single-side constructor (kept for backward-compatibility with old data)
  SuiviEvent.allaitement({required this.time, required this.nursingDuration, required this.nursingSide})
      : type = SuiviType.allaitement,
        ml = null,
        sleepDuration = null,
        coucheKind = null,
        nursingLeft = null,
        nursingRight = null;

  // New dual-side constructor for chronometer-based entries
  SuiviEvent.allaitementDual({required this.time, this.nursingLeft, this.nursingRight})
      : type = SuiviType.allaitement,
        ml = null,
        sleepDuration = null,
        coucheKind = null,
        nursingDuration = null,
        nursingSide = null;

  SuiviEvent.lit({required this.time, required this.sleepDuration})
      : type = SuiviType.lit,
        ml = null,
        coucheKind = null,
        nursingDuration = null,
        nursingSide = null,
        nursingLeft = null,
        nursingRight = null;

  final SuiviType type;
  final DateTime time;
  final int? ml; // for biberon
  final Duration? sleepDuration; // for lit
  final String? coucheKind; // for couche: Pipi/Caca/Mixte

  // Legacy breastfeeding fields (single side)
  final Duration? nursingDuration; // for allaitement
  final String? nursingSide; // 'Gauche' | 'Droit'

  // New breastfeeding fields (per side)
  final Duration? nursingLeft; // duration for left breast
  final Duration? nursingRight; // duration for right breast

  // Helper to get total nursing duration (prefers dual-side when present)
  Duration get totalNursingDuration {
    final l = nursingLeft?.inMinutes ?? 0;
    final r = nursingRight?.inMinutes ?? 0;
    final legacy = nursingDuration?.inMinutes ?? 0;
    final total = (l + r) > 0 ? (l + r) : legacy;
    return Duration(minutes: total);
  }
}

class Treatment {
  Treatment({required this.id, required this.name, required this.createdAt, this.checked = false, this.dosesPerDay, this.durationDays, this.color});
  final String id;
  final String name;
  final DateTime createdAt;
  bool checked;
  final int? dosesPerDay;
  final int? durationDays;
  final Color? color;
}

class TreatmentCheck {
  TreatmentCheck({required this.treatmentId, required this.time});
  final String treatmentId;
  final DateTime time;
}

class DateRangeWindow {
  DateRangeWindow.h24()
      : start = DateTime.now().subtract(const Duration(hours: 24)),
        end = DateTime.now();
  DateRangeWindow.j7()
      : start = DateTime.now().subtract(const Duration(days: 7)),
        end = DateTime.now();

  final DateTime start;
  final DateTime end;

  bool contains(DateTime dt) => !dt.isBefore(start) && !dt.isAfter(end);
}

IconData iconForSuivi(SuiviType t) {
  switch (t) {
    case SuiviType.couche:
      return Icons.baby_changing_station;
    case SuiviType.biberon:
      return Icons.local_drink;
    case SuiviType.allaitement:
      return Icons.favorite_border;
    case SuiviType.lit:
      return Icons.bed;
  }
}

String labelForSuivi(SuiviType t) {
  switch (t) {
    case SuiviType.couche:
      return 'Couche';
    case SuiviType.biberon:
      return 'Biberon';
    case SuiviType.allaitement:
      return 'Allaitement';
    case SuiviType.lit:
      return 'Sommeil';
  }
}
