import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:lioby/models/suivi_models.dart';
import 'package:lioby/firestore/firebase_service.dart';
import 'package:lioby/firestore/firestore_data_schema.dart';

class SuiviStore extends ChangeNotifier {
  final List<SuiviEvent> _events = [];
  final Map<String, Treatment> _treatments = {};
  final List<TreatmentCheck> _treatmentChecks = [];
  String? _childId;
  
  StreamSubscription? _suiviEventsSubscription;
  StreamSubscription? _treatmentsSubscription;
  StreamSubscription? _treatmentChecksSubscription;
  
  @override
  void dispose() {
    _suiviEventsSubscription?.cancel();
    _treatmentsSubscription?.cancel();
    _treatmentChecksSubscription?.cancel();
    super.dispose();
  }
  
  void clear() {
    _suiviEventsSubscription?.cancel();
    _treatmentsSubscription?.cancel();
    _treatmentChecksSubscription?.cancel();
    _events.clear();
    _treatments.clear();
    _treatmentChecks.clear();
    _childId = null;
    notifyListeners();
  }
  
  void initializeFirebaseListeners(String childId) {
    _childId = childId;
    _suiviEventsSubscription?.cancel();
    _treatmentsSubscription?.cancel();
    _treatmentChecksSubscription?.cancel();
    
    _suiviEventsSubscription = FirebaseService.getSuiviEventsStream(childId: childId).listen((eventDataList) {
      _events.clear();
      for (final eventData in eventDataList) {
        try {
          _events.add(FirebaseService.convertSuiviEventData(eventData));
        } catch (e) {
          debugPrint('Error converting suivi event: $e');
        }
      }
      notifyListeners();
    });
    
    _treatmentsSubscription = FirebaseService.getTreatmentsStream(childId: childId).listen((treatmentDataList) {
      _treatments.clear();
      for (final treatmentData in treatmentDataList) {
        _treatments[treatmentData.id] = Treatment(
          id: treatmentData.id,
          name: treatmentData.name,
          createdAt: treatmentData.createdAt,
          dosesPerDay: treatmentData.dosesPerDay,
          durationDays: treatmentData.durationDays,
          color: treatmentData.color != null ? Color(treatmentData.color!) : null,
        );
      }
      notifyListeners();
    });
    
    _treatmentChecksSubscription = FirebaseService.getTreatmentChecksStream(childId: childId).listen((checkDataList) {
      _treatmentChecks.clear();
      for (final checkData in checkDataList) {
        _treatmentChecks.add(TreatmentCheck(
          treatmentId: checkData.treatmentId,
          time: checkData.time,
        ));
      }
      notifyListeners();
    });
  }

  List<SuiviEvent> get events => List.unmodifiable(_events);
  List<Treatment> get treatments => _treatments.values.toList()..sort((a, b) => a.createdAt.compareTo(b.createdAt));

  // Add events (optimistic update so Stats refresh immediately)
  void addCouche({required DateTime time, required String kind}) async {
    final event = SuiviEvent.couche(time: time, coucheKind: kind);
    final eventData = FirebaseService.convertSuiviEvent(event);
    final childId = _childId;
    if (childId == null) return;
    // Optimistic
    _events.insert(0, event);
    notifyListeners();
    try {
      await FirebaseService.addSuiviEvent(eventData, childId: childId);
    } catch (e) {
      debugPrint('Error adding couche event: $e');
      // keep optimistic value; Firestore stream will reconcile when available
    }
  }

  void addBiberon({required DateTime time, required int ml}) async {
    final event = SuiviEvent.biberon(time: time, ml: ml);
    final eventData = FirebaseService.convertSuiviEvent(event);
    final childId = _childId;
    if (childId == null) return;
    // Optimistic
    _events.insert(0, event);
    notifyListeners();
    try {
      await FirebaseService.addSuiviEvent(eventData, childId: childId);
    } catch (e) {
      debugPrint('Error adding biberon event: $e');
      // keep optimistic value; Firestore stream will reconcile
    }
  }

  void addAllaitement({required DateTime start, required Duration duration, required String side}) async {
    if (duration.inMinutes <= 0) return;
    final end = start.add(duration);
    final event = SuiviEvent.allaitement(time: end, nursingDuration: duration, nursingSide: side);
    final eventData = FirebaseService.convertSuiviEvent(event);
    final childId = _childId;
    if (childId == null) return;
    _events.insert(0, event);
    notifyListeners();
    try {
      await FirebaseService.addSuiviEvent(eventData, childId: childId);
    } catch (e) {
      debugPrint('Error adding allaitement event: $e');
    }
  }

  // New: dual-side breastfeeding entry (chronometer-based)
  void addAllaitementChrono({required DateTime start, required Duration left, required Duration right}) async {
    final total = left + right;
    if (total.inMinutes <= 0) return;
    final end = start.add(total);
    final event = SuiviEvent.allaitementDual(time: end, nursingLeft: left, nursingRight: right);
    final eventData = FirebaseService.convertSuiviEvent(event);
    final childId = _childId;
    if (childId == null) return;
    _events.insert(0, event);
    notifyListeners();
    try {
      await FirebaseService.addSuiviEvent(eventData, childId: childId);
    } catch (e) {
      debugPrint('Error adding allaitement (dual) event: $e');
    }
  }

  void addSleep({required DateTime start, required DateTime end}) async {
    final duration = end.difference(start);
    if (duration.inMinutes <= 0) return;
    final event = SuiviEvent.lit(time: end, sleepDuration: duration);
    final eventData = FirebaseService.convertSuiviEvent(event);
    final childId = _childId;
    if (childId == null) return;
    // Optimistic
    _events.insert(0, event);
    notifyListeners();
    try {
      await FirebaseService.addSuiviEvent(eventData, childId: childId);
    } catch (e) {
      debugPrint('Error adding sleep event: $e');
      // keep optimistic value; Firestore stream will reconcile
    }
  }

  // Treatments
  String addTreatment(String name, {int? dosesPerDay, int? durationDays, Color? color}) {
    final id = FirebaseService.generateId();
    final now = DateTime.now();
    final treatment = TreatmentData(
      id: id,
      name: name,
      createdAt: now,
      dosesPerDay: dosesPerDay,
      durationDays: durationDays,
      color: color?.toARGB32(),
    );
    final childId = _childId;

    // Optimistic: add locally so Suivi updates immediately
    _treatments[id] = Treatment(id: id, name: name, createdAt: now, dosesPerDay: dosesPerDay, durationDays: durationDays, color: color);
    notifyListeners();

    if (childId == null) return id;

    FirebaseService.addTreatment(treatment, childId: childId).catchError((e) {
      debugPrint('Error adding treatment: $e');
      // Keep optimistic entry; Firestore stream will reconcile when available
    });

    return id;
  }

  Future<void> deleteTreatment(String id) async {
    // Optimistic removal
    _treatments.remove(id);
    _treatmentChecks.removeWhere((c) => c.treatmentId == id);
    notifyListeners();

    final childId = _childId;
    if (childId == null) return;
    try {
      await FirebaseService.deleteTreatment(childId, id);
    } catch (e) {
      debugPrint('Error deleting treatment: $e');
      // Firestore stream will reconcile state if needed
    }
  }

  // Helpers for treatment intake limits
  Treatment? getTreatmentById(String id) => _treatments[id];

  int treatmentChecksToday(String id) => treatmentChecksCount(id, DateRangeWindow.h24());

  int remainingDosesToday(String id) {
    final t = _treatments[id];
    if (t == null || t.dosesPerDay == null || t.dosesPerDay! <= 0) return 1 << 30; // effectively unlimited
    final taken = treatmentChecksToday(id);
    return (t.dosesPerDay! - taken).clamp(0, t.dosesPerDay!);
  }

  bool canAddTreatmentCheck(String id) {
    final t = _treatments[id];
    if (t == null) return false;
    final limit = t.dosesPerDay;
    if (limit == null || limit <= 0) return true;
    return treatmentChecksToday(id) < limit;
  }

  void setTreatmentChecked(String id, bool checked) async {
    final t = _treatments[id];
    if (t == null) return;
    final childId = _childId;
    if (childId == null) return;

    // Respect per-day limit when checking
    if (checked && !canAddTreatmentCheck(id)) {
      // Do not add a new check if over the daily limit
      return;
    }
    
    t.checked = checked;
    if (checked) {
      final checkData = TreatmentCheckData(
        id: FirebaseService.generateId(),
        treatmentId: id,
        time: DateTime.now(),
      );
      
      try {
        await FirebaseService.addTreatmentCheck(checkData, childId: childId);
      } catch (e) {
        debugPrint('Error adding treatment check: $e');
        _treatmentChecks.add(TreatmentCheck(treatmentId: id, time: DateTime.now()));
        notifyListeners();
      }
    }
    notifyListeners();
  }

  // Queries for stats
  Iterable<SuiviEvent> eventsIn(DateRangeWindow window, {SuiviType? type}) sync* {
    for (final e in _events) {
      if (window.contains(e.time) && (type == null || e.type == type)) yield e;
    }
  }

  int countCouche(DateRangeWindow window) => eventsIn(window, type: SuiviType.couche).length;

  int totalBiberonMl(DateRangeWindow window) => eventsIn(window, type: SuiviType.biberon).fold(0, (sum, e) => sum + (e.ml ?? 0));

  double totalSleepHours(DateRangeWindow window) {
    final minutes = eventsIn(window, type: SuiviType.lit).fold<int>(0, (sum, e) => sum + (e.sleepDuration?.inMinutes ?? 0));
    return minutes / 60.0;
  }

  Map<DateTime, num> seriesFor(SuiviType type, DateRangeWindow window) {
    // Aggregate by hour for 24h, by day for 7j
    final byHour = window.end.difference(window.start) <= const Duration(days: 1);
    final Map<DateTime, num> data = {};
    final round = (DateTime dt) => byHour ? DateTime(dt.year, dt.month, dt.day, dt.hour) : DateTime(dt.year, dt.month, dt.day);

    for (final e in eventsIn(window, type: type)) {
      final key = round(e.time);
      data[key] = (data[key] ?? 0) + _valueFor(e);
    }

    // Fill gaps with zeros for smooth sparkline
    if (byHour) {
      var t = DateTime(window.start.year, window.start.month, window.start.day, window.start.hour);
      final end = DateTime(window.end.year, window.end.month, window.end.day, window.end.hour);
      while (!t.isAfter(end)) {
        data.putIfAbsent(t, () => 0);
        t = t.add(const Duration(hours: 1));
      }
    } else {
      var t = DateTime(window.start.year, window.start.month, window.start.day);
      final end = DateTime(window.end.year, window.end.month, window.end.day);
      while (!t.isAfter(end)) {
        data.putIfAbsent(t, () => 0);
        t = t.add(const Duration(days: 1));
      }
    }

    final sorted = data.keys.toList()..sort();
    return {for (final k in sorted) k: data[k]!};
  }

   int treatmentChecksCount(String id, DateRangeWindow window) => _treatmentChecks.where((c) => c.treatmentId == id && window.contains(c.time)).length;
 
   // Expose checks list for UI histories
   List<TreatmentCheck> checksForTreatment(String id) {
     final list = _treatmentChecks.where((c) => c.treatmentId == id).toList();
     list.sort((a, b) => b.time.compareTo(a.time));
     return list;
   }
 
   num _valueFor(SuiviEvent e) {
     switch (e.type) {
       case SuiviType.couche:
         return 1; // count
       case SuiviType.biberon:
         return e.ml ?? 0; // sum ml
       case SuiviType.allaitement:
         final left = e.nursingLeft?.inMinutes ?? 0;
         final right = e.nursingRight?.inMinutes ?? 0;
         final legacy = e.nursingDuration?.inMinutes ?? 0;
         final minutes = (left + right) > 0 ? (left + right) : legacy;
         return minutes / 60.0; // hours
       case SuiviType.lit:
         return (e.sleepDuration?.inMinutes ?? 0) / 60.0; // hours
     }
   }
 }
