import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:cloud_firestore/cloud_firestore.dart';

class PremiumStore extends ChangeNotifier {
  static const String _prefKey = 'lioby.premium.v1';

  bool _isPremium = false;
  bool get isPremium => _isPremium;

  // Free plan limits
  int get freeMaxChildren => 1;
  int get freeMaxAppointmentsPerChild => 1; // limit RDV to 1 in free
  int get freeMaxTreatmentsPerChild => 1; // limit treatments to 1 in free
  bool get freeHasWeeklyStats => false;
  bool get freeHasNotifications => false;

  final fb.FirebaseAuth _auth = fb.FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  StreamSubscription<fb.User?>? _authSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _entSub;

  Future<void> load() async {
    // Load local preview flag as default (used only when not authenticated)
    try {
      final prefs = await SharedPreferences.getInstance();
      _isPremium = prefs.getBool(_prefKey) ?? false;
      notifyListeners();
    } catch (_) {}

    // Listen to auth changes to bind server entitlements when authenticated
    _authSub?.cancel();
    _authSub = _auth.authStateChanges().listen((user) {
      _bindEntitlements(user?.uid);
    });
    // Initial bind
    _bindEntitlements(_auth.currentUser?.uid);
  }

  void _bindEntitlements(String? uid) {
    // Stop existing subscription
    _entSub?.cancel();
    _entSub = null;

    if (uid == null) return; // not authenticated -> stay on local preview flag

    final ref = _db.collection('users').doc(uid).collection('entitlements').doc('premium');
    _entSub = ref.snapshots().listen((snap) {
      bool active = false;
      if (snap.exists) {
        final data = snap.data();
        final bool flag = (data?['active'] as bool?) ?? false;
        final Timestamp? ts = data?['expires_at'] as Timestamp?;
        final DateTime? exp = ts?.toDate();
        if (flag) {
          active = exp == null || exp.isAfter(DateTime.now());
        }
      }
      if (_isPremium != active) {
        _isPremium = active;
        notifyListeners();
      }
    }, onError: (_) {
      // On permission denied or other errors, default to non-premium for safety
      if (_isPremium) {
        _isPremium = false;
        notifyListeners();
      }
    });
  }

  // In preview (not authenticated), allow local toggle. When authenticated, do not modify client-side state.
  Future<void> upgradeToPremium() async {
    final user = _auth.currentUser;
    if (user != null) {
      // Authenticated users are server-authorized only; refuse local override.
      return;
    }
    _isPremium = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefKey, true);
    } catch (_) {}
    notifyListeners();
  }

  Future<void> restore() async {
    // For authenticated users, server stream drives state. Trigger a one-time fetch.
    final uid = _auth.currentUser?.uid;
    if (uid != null) {
      try {
        final snap = await _db.collection('users').doc(uid).collection('entitlements').doc('premium').get();
        bool active = false;
        if (snap.exists) {
          final data = snap.data();
          final bool flag = (data?['active'] as bool?) ?? false;
          final Timestamp? ts = data?['expires_at'] as Timestamp?;
          final DateTime? exp = ts?.toDate();
          if (flag) active = exp == null || exp.isAfter(DateTime.now());
        }
        if (_isPremium != active) {
          _isPremium = active;
          notifyListeners();
        }
      } catch (_) {
        // ignore; UI remains unchanged
      }
      return;
    }
    // Not authenticated: restore from local preview flag
    await load();
  }

  @override
  void dispose() {
    _entSub?.cancel();
    _authSub?.cancel();
    super.dispose();
  }

  // Helpers
  bool canAddChild(int currentChildrenCount) => isPremium || currentChildrenCount < freeMaxChildren;
  bool canCreateAppointment(int currentAppointmentsCount) => isPremium || currentAppointmentsCount < freeMaxAppointmentsPerChild;
  bool canAddTreatment(int currentTreatmentCount) => isPremium || currentTreatmentCount < freeMaxTreatmentsPerChild;
  bool get canUseWeeklyStats => isPremium || freeHasWeeklyStats;
  bool get canUseNotifications => isPremium || freeHasNotifications;
}
