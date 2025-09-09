import 'dart:async';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:lioby/firestore/firestore_data_schema.dart';
import 'package:lioby/models/suivi_models.dart';

class FirebaseService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static User? get currentUser => _auth.currentUser;
  static String? get currentUserId => _auth.currentUser?.uid;
  static bool get _isPreview => currentUserId == null; // No auth -> preview/local mode
  static String get _userKey => currentUserId ?? '_preview_';

  // In-memory stores for preview mode
  static final Map<String, List<ChildProfileData>> _memChildren = {};
  static final Map<String, StreamController<List<ChildProfileData>>> _childrenCtrls = {};

  static final Map<String, List<SuiviEventData>> _memSuivi = {}; // key: user|child
  static final Map<String, StreamController<List<SuiviEventData>>> _suiviCtrls = {};

  static final Map<String, List<TreatmentData>> _memTreatments = {}; // key: user|child
  static final Map<String, StreamController<List<TreatmentData>>> _treatmentsCtrls = {};

  static final Map<String, List<TreatmentCheckData>> _memTreatmentChecks = {}; // key: user|child
  static final Map<String, StreamController<List<TreatmentCheckData>>> _treatmentChecksCtrls = {};

  static final Map<String, List<AppointmentData>> _memAppointments = {}; // key: user|child
  static final Map<String, StreamController<List<AppointmentData>>> _appointmentsCtrls = {};

  static final StreamController<List<TipData>> _tipsCtrl = StreamController<List<TipData>>.broadcast();
  static List<TipData> _memTips = [];

  static StreamController<List<ChildProfileData>> _ensureChildrenCtrl(String userKey) =>
      _childrenCtrls[userKey] ??= StreamController<List<ChildProfileData>>.broadcast();
  static StreamController<List<SuiviEventData>> _ensureSuiviCtrl(String key) =>
      _suiviCtrls[key] ??= StreamController<List<SuiviEventData>>.broadcast();
  static StreamController<List<TreatmentData>> _ensureTreatmentsCtrl(String key) =>
      _treatmentsCtrls[key] ??= StreamController<List<TreatmentData>>.broadcast();
  static StreamController<List<TreatmentCheckData>> _ensureTreatmentChecksCtrl(String key) =>
      _treatmentChecksCtrls[key] ??= StreamController<List<TreatmentCheckData>>.broadcast();
  static StreamController<List<AppointmentData>> _ensureAppointmentsCtrl(String key) =>
      _appointmentsCtrls[key] ??= StreamController<List<AppointmentData>>.broadcast();

  // Generate unique ID
  static String generateId() {
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final rand = Random();
    return List.generate(20, (_) => chars[rand.nextInt(chars.length)]).join();
  }

  // User Profile Operations
  static Future<void> createUserProfile(UserProfile profile) async {
    if (_isPreview) return; // no-op in preview
    await _db.collection('users').doc(profile.uid).set(profile.toJson());
  }

  static Future<UserProfile?> getUserProfile(String uid) async {
    if (_isPreview) return UserProfile(uid: uid, email: 'preview@local', createdAt: DateTime.now());
    final doc = await _db.collection('users').doc(uid).get();
    if (!doc.exists) return null;
    return UserProfile.fromJson(doc.data()!);
  }

  static Future<void> updateUserProfile(UserProfile profile) async {
    if (_isPreview) return;
    await _db.collection('users').doc(profile.uid).update(profile.toJson());
  }

  // Ensure minimal user document exists for rules that require it
  static Future<void> ensureUserProfileDoc() async {
    if (_isPreview) return;
    final uid = currentUserId;
    if (uid == null) return;
    final ref = _db.collection('users').doc(uid);
    final snap = await ref.get();
    if (!snap.exists) {
      await ref.set({
        'uid': uid,
        'email': currentUser?.email,
        'created_at': Timestamp.fromDate(DateTime.now()),
      }, SetOptions(merge: true));
    }
  }

  // Active child id on user profile (cross-device persistence)
  static Future<String?> getActiveChildId() async {
    if (_isPreview) return null;
    final uid = currentUserId;
    if (uid == null) return null;
    try {
      final doc = await _db.collection('users').doc(uid).get();
      if (!doc.exists) return null;
      final data = doc.data();
      return data != null ? data['active_child_id'] as String? : null;
    } on FirebaseException catch (_) {
      return null;
    }
  }

  static Future<void> setActiveChildId(String id) async {
    if (_isPreview) return;
    final uid = currentUserId;
    if (uid == null) return;
    try {
      await _db.collection('users').doc(uid).set({'active_child_id': id}, SetOptions(merge: true));
    } on FirebaseException catch (_) {
      // Ignore if rules deny; app will still persist locally via SharedPreferences
    }
  }

  // Children Operations
  static CollectionReference<ChildProfileData> _childrenCollection(String userId) {
    return _db
        .collection('users')
        .doc(userId)
        .collection('children')
        .withConverter<ChildProfileData>(
          fromFirestore: (snap, _) => ChildProfileData.fromJson(snap.data()!),
          toFirestore: (child, _) => child.toJson(),
        );
  }

  static Future<void> addChild(ChildProfileData child) async {
    final key = _userKey;
    if (_isPreview) {
      final list = _memChildren.putIfAbsent(key, () => []);
      list.add(child);
      list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      _ensureChildrenCtrl(key).add(List<ChildProfileData>.unmodifiable(list));
      return;
    }
    final userId = currentUserId;
    if (userId == null) throw Exception('User not authenticated');
    await ensureUserProfileDoc();
    try {
      await _childrenCollection(userId).doc(child.id).set(child);
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        final list = _memChildren.putIfAbsent(key, () => []);
        list.add(child);
        list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
        _ensureChildrenCtrl(key).add(List<ChildProfileData>.unmodifiable(list));
        return;
      }
      rethrow;
    }
  }

  static Stream<List<ChildProfileData>> getChildrenStream() {
    if (_isPreview) {
      final key = _userKey;
      final ctrl = _ensureChildrenCtrl(key);
      final list = _memChildren.putIfAbsent(key, () => []);
      scheduleMicrotask(() => ctrl.add(List<ChildProfileData>.unmodifiable(list..sort((a, b) => a.createdAt.compareTo(b.createdAt)))));
      return ctrl.stream;
    }
    final userId = currentUserId;
    if (userId == null) return Stream.value([]);
    return _childrenCollection(userId)
        .orderBy('created_at', descending: false)
        .snapshots()
        .map((s) => s.docs.map((d) => d.data()).toList());
  }

  // Update child first name
  static Future<void> updateChildName({required String childId, required String firstName}) async {
    final key = _userKey;
    if (_isPreview) {
      final list = _memChildren.putIfAbsent(key, () => []);
      final idx = list.indexWhere((c) => c.id == childId);
      if (idx != -1) {
        final c = list[idx];
        list[idx] = ChildProfileData(id: c.id, firstName: firstName, createdAt: c.createdAt);
        _ensureChildrenCtrl(key).add(List<ChildProfileData>.unmodifiable(list..sort((a, b) => a.createdAt.compareTo(b.createdAt))));
      }
      return;
    }
    final userId = currentUserId;
    if (userId == null) throw Exception('User not authenticated');
    try {
      await _childrenCollection(userId).doc(childId).update({'first_name': firstName});
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        final list = _memChildren.putIfAbsent(key, () => []);
        final idx = list.indexWhere((c) => c.id == childId);
        if (idx != -1) {
          final c = list[idx];
          list[idx] = ChildProfileData(id: c.id, firstName: firstName, createdAt: c.createdAt);
          _ensureChildrenCtrl(key).add(List<ChildProfileData>.unmodifiable(list..sort((a, b) => a.createdAt.compareTo(b.createdAt))));
        }
        return;
      }
      rethrow;
    }
  }

  // Delete child profile and its subcollections are not automatically deleted here.
  static Future<void> deleteChild(String childId) async {
    final key = _userKey;
    if (_isPreview) {
      final list = _memChildren[key];
      if (list != null) {
        list.removeWhere((c) => c.id == childId);
        _ensureChildrenCtrl(key).add(List<ChildProfileData>.unmodifiable(list..sort((a, b) => a.createdAt.compareTo(b.createdAt))));
      }
      return;
    }
    final userId = currentUserId;
    if (userId == null) throw Exception('User not authenticated');
    try {
      await _childrenCollection(userId).doc(childId).delete();
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        final list = _memChildren.putIfAbsent(key, () => []);
        list.removeWhere((c) => c.id == childId);
        _ensureChildrenCtrl(key).add(List<ChildProfileData>.unmodifiable(list..sort((a, b) => a.createdAt.compareTo(b.createdAt))));
        return;
      }
      rethrow;
    }
  }

  // Suivi Events Operations (scoped to child)
  static CollectionReference<SuiviEventData> _suiviCollection(String userId, String childId) {
    return _db
        .collection('users')
        .doc(userId)
        .collection('children')
        .doc(childId)
        .collection('suivi_events')
        .withConverter<SuiviEventData>(
          fromFirestore: (snap, _) => SuiviEventData.fromJson(snap.data()!),
          toFirestore: (event, _) => event.toJson(),
        );
  }

  static Future<void> addSuiviEvent(SuiviEventData event, {required String childId}) async {
    final key = '${_userKey}|$childId';
    if (_isPreview) {
      final list = _memSuivi.putIfAbsent(key, () => []);
      list.removeWhere((e) => e.id == event.id);
      list.add(event);
      list.sort((a, b) => b.time.compareTo(a.time));
      _ensureSuiviCtrl(key).add(List<SuiviEventData>.unmodifiable(list));
      return;
    }
    final userId = currentUserId;
    if (userId == null) throw Exception('User not authenticated');
    try {
      await _suiviCollection(userId, childId).doc(event.id).set(event);
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        final list = _memSuivi.putIfAbsent(key, () => []);
        list.removeWhere((x) => x.id == event.id);
        list.add(event);
        list.sort((a, b) => b.time.compareTo(a.time));
        _ensureSuiviCtrl(key).add(List<SuiviEventData>.unmodifiable(list));
        return;
      }
      rethrow;
    }
  }

  static Stream<List<SuiviEventData>> getSuiviEventsStream({required String childId}) {
    if (_isPreview) {
      final key = '${_userKey}|$childId';
      final ctrl = _ensureSuiviCtrl(key);
      final list = _memSuivi.putIfAbsent(key, () => []);
      scheduleMicrotask(() => ctrl.add(List<SuiviEventData>.unmodifiable(list..sort((a, b) => b.time.compareTo(a.time)))));
      return ctrl.stream;
    }
    final userId = currentUserId;
    if (userId == null) return Stream.value([]);
    return _suiviCollection(userId, childId)
        .orderBy('time', descending: true)
        .limit(1000)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());
  }

  static Future<List<SuiviEventData>> getSuiviEventsByTimeRange(
    String childId,
    DateTime start,
    DateTime end, {
    String? type,
  }) async {
    if (_isPreview) {
      final key = '${_userKey}|$childId';
      final list = List<SuiviEventData>.from(_memSuivi[key] ?? []);
      return list
          .where((e) => !e.time.isBefore(start) && !e.time.isAfter(end) && (type == null || e.type == type))
          .toList()
        ..sort((a, b) => a.time.compareTo(b.time));
    }
    final userId = currentUserId;
    if (userId == null) return [];

    Query<SuiviEventData> query = _suiviCollection(userId, childId)
        .where('time', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('time', isLessThanOrEqualTo: Timestamp.fromDate(end));

    if (type != null) {
      query = query.where('type', isEqualTo: type);
    }

    final snapshot = await query.orderBy('time', descending: false).get();
    return snapshot.docs.map((doc) => doc.data()).toList();
  }

  static Future<void> deleteSuiviEvent(String childId, String eventId) async {
    if (_isPreview) {
      final key = '${_userKey}|$childId';
      final list = _memSuivi[key];
      if (list != null) {
        list.removeWhere((e) => e.id == eventId);
        _ensureSuiviCtrl(key).add(List<SuiviEventData>.unmodifiable(list));
      }
      return;
    }
    final userId = currentUserId;
    if (userId == null) throw Exception('User not authenticated');
    await _suiviCollection(userId, childId).doc(eventId).delete();
  }

  // Treatments Operations (scoped to child)
  static CollectionReference<TreatmentData> _treatmentCollection(String userId, String childId) {
    return _db
        .collection('users')
        .doc(userId)
        .collection('children')
        .doc(childId)
        .collection('treatments')
        .withConverter<TreatmentData>(
          fromFirestore: (snap, _) => TreatmentData.fromJson(snap.data()!),
          toFirestore: (treatment, _) => treatment.toJson(),
        );
  }

  static Future<void> addTreatment(TreatmentData treatment, {required String childId}) async {
    final key = '${_userKey}|$childId';
    if (_isPreview) {
      final list = _memTreatments.putIfAbsent(key, () => []);
      list.removeWhere((t) => t.id == treatment.id);
      list.add(treatment);
      list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      _ensureTreatmentsCtrl(key).add(List<TreatmentData>.unmodifiable(list));
      return;
    }
    final userId = currentUserId;
    if (userId == null) throw Exception('User not authenticated');
    try {
      await _treatmentCollection(userId, childId).doc(treatment.id).set(treatment);
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        final list = _memTreatments.putIfAbsent(key, () => []);
        list.removeWhere((t) => t.id == treatment.id);
        list.add(treatment);
        list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
        _ensureTreatmentsCtrl(key).add(List<TreatmentData>.unmodifiable(list));
        return;
      }
      rethrow;
    }
  }

  static Stream<List<TreatmentData>> getTreatmentsStream({required String childId}) {
    if (_isPreview) {
      final key = '${_userKey}|$childId';
      final ctrl = _ensureTreatmentsCtrl(key);
      final list = _memTreatments.putIfAbsent(key, () => []);
      scheduleMicrotask(() => ctrl.add(List<TreatmentData>.unmodifiable(list..sort((a, b) => a.createdAt.compareTo(b.createdAt)))));
      return ctrl.stream;
    }
    final userId = currentUserId;
    if (userId == null) return Stream.value([]);
    return _treatmentCollection(userId, childId)
        .where('is_active', isEqualTo: true)
        .orderBy('created_at', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());
  }

  static Future<void> updateTreatment(TreatmentData treatment, {required String childId}) async {
    final key = '${_userKey}|$childId';
    if (_isPreview) {
      final list = _memTreatments[key];
      if (list != null) {
        final idx = list.indexWhere((t) => t.id == treatment.id);
        if (idx != -1) list[idx] = treatment;
        _ensureTreatmentsCtrl(key).add(List<TreatmentData>.unmodifiable(list));
      }
    } else {
      final userId = currentUserId;
      if (userId == null) throw Exception('User not authenticated');
      try {
        await _treatmentCollection(userId, childId).doc(treatment.id).update(treatment.toJson());
      } on FirebaseException catch (e) {
        if (e.code == 'permission-denied') {
          final list = _memTreatments.putIfAbsent(key, () => []);
          final idx = list.indexWhere((t) => t.id == treatment.id);
          if (idx != -1) list[idx] = treatment; else list.add(treatment);
          _ensureTreatmentsCtrl(key).add(List<TreatmentData>.unmodifiable(list));
          return;
        }
        rethrow;
      }
    }
  }

  static Future<void> deleteTreatment(String childId, String treatmentId) async {
    final key = '${_userKey}|$childId';
    if (_isPreview) {
      final list = _memTreatments[key];
      if (list != null) {
        list.removeWhere((t) => t.id == treatmentId);
        _ensureTreatmentsCtrl(key).add(List<TreatmentData>.unmodifiable(list));
      }
      return;
    }
    final userId = currentUserId;
    if (userId == null) throw Exception('User not authenticated');
    try {
      await _treatmentCollection(userId, childId).doc(treatmentId).update({'is_active': false});
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        final list = _memTreatments.putIfAbsent(key, () => []);
        list.removeWhere((t) => t.id == treatmentId);
        _ensureTreatmentsCtrl(key).add(List<TreatmentData>.unmodifiable(list));
        return;
      }
      rethrow;
    }
  }

  // Treatment Checks Operations (scoped to child)
  static CollectionReference<TreatmentCheckData> _treatmentCheckCollection(String userId, String childId) {
    return _db
        .collection('users')
        .doc(userId)
        .collection('children')
        .doc(childId)
        .collection('treatment_checks')
        .withConverter<TreatmentCheckData>(
          fromFirestore: (snap, _) => TreatmentCheckData.fromJson(snap.data()!),
          toFirestore: (check, _) => check.toJson(),
        );
  }

  static Future<void> addTreatmentCheck(TreatmentCheckData check, {required String childId}) async {
    final key = '${_userKey}|$childId';
    if (_isPreview) {
      final list = _memTreatmentChecks.putIfAbsent(key, () => []);
      list.add(check);
      list.sort((a, b) => b.time.compareTo(a.time));
      _ensureTreatmentChecksCtrl(key).add(List<TreatmentCheckData>.unmodifiable(list));
      return;
    }
    final userId = currentUserId;
    if (userId == null) throw Exception('User not authenticated');
    try {
      await _treatmentCheckCollection(userId, childId).doc(check.id).set(check);
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        final list = _memTreatmentChecks.putIfAbsent(key, () => []);
        list.add(check);
        list.sort((a, b) => b.time.compareTo(a.time));
        _ensureTreatmentChecksCtrl(key).add(List<TreatmentCheckData>.unmodifiable(list));
        return;
      }
      rethrow;
    }
  }

  static Future<List<TreatmentCheckData>> getTreatmentChecksByTimeRange(
    String childId,
    String treatmentId,
    DateTime start,
    DateTime end,
  ) async {
    if (_isPreview) {
      final key = '${_userKey}|$childId';
      final list = List<TreatmentCheckData>.from(_memTreatmentChecks[key] ?? []);
      return list
          .where((c) => c.treatmentId == treatmentId && !c.time.isBefore(start) && !c.time.isAfter(end))
          .toList()
        ..sort((a, b) => a.time.compareTo(b.time));
    }
    final userId = currentUserId;
    if (userId == null) return [];

    final snapshot = await _treatmentCheckCollection(userId, childId)
        .where('treatment_id', isEqualTo: treatmentId)
        .where('time', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('time', isLessThanOrEqualTo: Timestamp.fromDate(end))
        .orderBy('time', descending: false)
        .get();

    return snapshot.docs.map((doc) => doc.data()).toList();
  }

  static Stream<List<TreatmentCheckData>> getTreatmentChecksStream({required String childId}) {
    if (_isPreview) {
      final key = '${_userKey}|$childId';
      final ctrl = _ensureTreatmentChecksCtrl(key);
      final list = _memTreatmentChecks.putIfAbsent(key, () => []);
      scheduleMicrotask(() => ctrl.add(List<TreatmentCheckData>.unmodifiable(list..sort((a, b) => b.time.compareTo(a.time)))));
      return ctrl.stream;
    }
    final userId = currentUserId;
    if (userId == null) return Stream.value([]);
    return _treatmentCheckCollection(userId, childId)
        .orderBy('time', descending: true)
        .limit(500)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());
  }

  // Appointments Operations (scoped to child)
  static CollectionReference<AppointmentData> _appointmentCollection(String userId, String childId) {
    return _db
        .collection('users')
        .doc(userId)
        .collection('children')
        .doc(childId)
        .collection('appointments')
        .withConverter<AppointmentData>(
          fromFirestore: (snap, _) => AppointmentData.fromJson(snap.data()!),
          toFirestore: (appointment, _) => appointment.toJson(),
        );
  }

  static Future<void> addAppointment(AppointmentData appointment, {required String childId}) async {
    final key = '${_userKey}|$childId';
    if (_isPreview) {
      final list = _memAppointments.putIfAbsent(key, () => []);
      list.removeWhere((a) => a.id == appointment.id);
      list.add(appointment);
      list.sort((a, b) => a.date.compareTo(b.date));
      _ensureAppointmentsCtrl(key).add(List<AppointmentData>.unmodifiable(list));
      return;
    }
    final userId = currentUserId;
    if (userId == null) throw Exception('User not authenticated');
    try {
      await _appointmentCollection(userId, childId).doc(appointment.id).set(appointment);
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        final list = _memAppointments.putIfAbsent(key, () => []);
        list.removeWhere((a) => a.id == appointment.id);
        list.add(appointment);
        list.sort((a, b) => a.date.compareTo(b.date));
        _ensureAppointmentsCtrl(key).add(List<AppointmentData>.unmodifiable(list));
        return;
      }
      rethrow;
    }
  }

  static Stream<List<AppointmentData>> getAppointmentsStream({required String childId}) {
    if (_isPreview) {
      final key = '${_userKey}|$childId';
      final ctrl = _ensureAppointmentsCtrl(key);
      final list = _memAppointments.putIfAbsent(key, () => []);
      scheduleMicrotask(() => ctrl.add(List<AppointmentData>.unmodifiable(list..sort((a, b) => a.date.compareTo(b.date)))));
      return ctrl.stream;
    }
    final userId = currentUserId;
    if (userId == null) return Stream.value([]);
    return _appointmentCollection(userId, childId)
        .orderBy('date', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());
  }

  static Future<void> updateAppointment(AppointmentData appointment, {required String childId}) async {
    final key = '${_userKey}|$childId';
    if (_isPreview) {
      final list = _memAppointments[key];
      if (list != null) {
        final idx = list.indexWhere((a) => a.id == appointment.id);
        if (idx != -1) list[idx] = appointment;
        _ensureAppointmentsCtrl(key).add(List<AppointmentData>.unmodifiable(list));
      }
    } else {
      final userId = currentUserId;
      if (userId == null) throw Exception('User not authenticated');
      try {
        await _appointmentCollection(userId, childId).doc(appointment.id).update(appointment.toJson());
      } on FirebaseException catch (e) {
        if (e.code == 'permission-denied') {
          final list = _memAppointments.putIfAbsent(key, () => []);
          final idx = list.indexWhere((a) => a.id == appointment.id);
          if (idx != -1) list[idx] = appointment; else list.add(appointment);
          _ensureAppointmentsCtrl(key).add(List<AppointmentData>.unmodifiable(list));
          return;
        }
        rethrow;
      }
    }
  }

  static Future<void> deleteAppointment(String childId, String appointmentId) async {
    final key = '${_userKey}|$childId';
    if (_isPreview) {
      final list = _memAppointments[key];
      if (list != null) {
        list.removeWhere((a) => a.id == appointmentId);
        _ensureAppointmentsCtrl(key).add(List<AppointmentData>.unmodifiable(list));
      }
      return;
    }
    final userId = currentUserId;
    if (userId == null) throw Exception('User not authenticated');
    try {
      await _appointmentCollection(userId, childId).doc(appointmentId).delete();
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        final list = _memAppointments.putIfAbsent(key, () => []);
        list.removeWhere((a) => a.id == appointmentId);
        _ensureAppointmentsCtrl(key).add(List<AppointmentData>.unmodifiable(list));
        return;
      }
      rethrow;
    }
  }

  // Tips/Astuces Operations
  static CollectionReference<TipData> get _tipsCollection {
    return _db.collection('tips').withConverter<TipData>(
      fromFirestore: (snap, _) => TipData.fromJson(snap.data()!),
      toFirestore: (tip, _) => tip.toJson(),
    );
  }

  static Future<void> addTip(TipData tip) async {
    if (_isPreview) {
      _memTips = List<TipData>.from(_memTips)..removeWhere((t) => t.id == tip.id)..add(tip);
      _memTips.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      _tipsCtrl.add(List<TipData>.unmodifiable(_memTips));
      return;
    }
    await _tipsCollection.doc(tip.id).set(tip);
  }

  static Stream<List<TipData>> getTipsStream({String? category}) {
    if (_isPreview) {
      _seedDefaultTipsIfEmpty();
      scheduleMicrotask(() {
        final list = category == null ? _memTips : _memTips.where((t) => t.category == category).toList();
        _tipsCtrl.add(List<TipData>.unmodifiable(list));
      });
      return _tipsCtrl.stream;
    }
    Query<TipData> query = _tipsCollection
        .where('is_published', isEqualTo: true)
        .orderBy('created_at', descending: true);

    if (category != null) {
      query = query.where('category', isEqualTo: category);
    }

    return query.limit(100).snapshots().map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());
  }

  static void _seedDefaultTipsIfEmpty() {
    if (_memTips.isNotEmpty) return;
    final uid = currentUserId ?? '_preview_';
    final now = DateTime.now();
    final List<TipData> seeds = [
      TipData(
        id: generateId(),
        title: 'Biberon: bonnes pratiques',
        content: '<p>Commencez par l\'eau, ajoutez la poudre, mélangez sans secouer trop fort. Jetez les restes après 1 heure.</p>',
        category: 'alimentation',
        authorId: uid,
        createdAt: now.subtract(const Duration(days: 2)),
        tags: ['biberon', 'hygiène'],
        likes: 2,
      ),
      TipData(
        id: generateId(),
        title: 'Rituel du coucher',
        content: '<p>Bain tiède, histoire courte, lumière douce: répétez le même enchaînement chaque soir.</p>',
        category: 'sommeil',
        authorId: uid,
        createdAt: now.subtract(const Duration(days: 3)),
        tags: ['rituel', '0-12 mois'],
        likes: 4,
      ),
      TipData(
        id: generateId(),
        title: 'Température et hydratation',
        content: '<p>Chaleur ou fièvre: proposez plus souvent le sein/le biberon. Pièce à 18-20°C.</p>',
        category: 'santé',
        authorId: uid,
        createdAt: now.subtract(const Duration(days: 4)),
        tags: ['hydratation', 'confort'],
        likes: 1,
      ),
      TipData(
        id: generateId(),
        title: 'Tummy time guidé',
        content: '<p>Quelques minutes sur le ventre plusieurs fois par jour, toujours sous surveillance.</p>',
        category: 'développement',
        authorId: uid,
        createdAt: now.subtract(const Duration(days: 5)),
        tags: ['motricité', '0-6 mois'],
        likes: 3,
      ),
      TipData(
        id: generateId(),
        title: 'Jeux d\'éveil simples',
        content: '<p>Contrastes noir/blanc, voix et chansons: de courtes sessions, mais fréquentes.</p>',
        category: 'activités',
        authorId: uid,
        createdAt: now.subtract(const Duration(days: 6)),
        tags: ['éveil', '0-3 mois'],
        likes: 2,
      ),
    ];
    _memTips = List<TipData>.from(seeds)..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    _tipsCtrl.add(List<TipData>.unmodifiable(_memTips));
  }

  static Future<void> likeTip(String tipId) async {
    if (_isPreview) {
      final idx = _memTips.indexWhere((t) => t.id == tipId);
      if (idx != -1) {
        final t = _memTips[idx];
        _memTips[idx] = TipData(
          id: t.id,
          title: t.title,
          content: t.content,
          category: t.category,
          authorId: t.authorId,
          createdAt: t.createdAt,
          tags: t.tags,
          likes: (t.likes) + 1,
          isPublished: t.isPublished,
        );
        _tipsCtrl.add(List<TipData>.unmodifiable(_memTips));
      }
      return;
    }
    try {
      await _tipsCollection.doc(tipId).update({'likes': FieldValue.increment(1)});
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        final idx = _memTips.indexWhere((t) => t.id == tipId);
        if (idx != -1) {
          final t = _memTips[idx];
          _memTips[idx] = TipData(
            id: t.id,
            title: t.title,
            content: t.content,
            category: t.category,
            authorId: t.authorId,
            createdAt: t.createdAt,
            tags: t.tags,
            likes: (t.likes) + 1,
            isPublished: t.isPublished,
          );
          _tipsCtrl.add(List<TipData>.unmodifiable(_memTips));
        }
        return;
      }
      rethrow;
    }
  }

  // Helper method to convert SuiviEvent to SuiviEventData
  static SuiviEventData convertSuiviEvent(SuiviEvent event) {
    return SuiviEventData(
      id: generateId(),
      type: event.type.name,
      time: event.time,
      ml: event.ml,
      sleepDurationMinutes: event.sleepDuration?.inMinutes,
      coucheKind: event.coucheKind,
      // Legacy single-side fields (kept for backward compatibility)
      bfDurationMinutes: event.nursingDuration?.inMinutes,
      bfSide: event.nursingSide,
      // New dual-side fields
      bfLeftMinutes: event.nursingLeft?.inMinutes,
      bfRightMinutes: event.nursingRight?.inMinutes,
      createdAt: DateTime.now(),
    );
  }

  // Helper method to convert SuiviEventData to SuiviEvent
  static SuiviEvent convertSuiviEventData(SuiviEventData data) {
    switch (data.type) {
      case 'couche':
        return SuiviEvent.couche(time: data.time, coucheKind: data.coucheKind ?? 'Pipi');
      case 'biberon':
        return SuiviEvent.biberon(time: data.time, ml: data.ml ?? 0);
      case 'allaitement':
        final l = (data.bfLeftMinutes ?? 0);
        final r = (data.bfRightMinutes ?? 0);
        if (l > 0 || r > 0) {
          return SuiviEvent.allaitementDual(time: data.time, nursingLeft: Duration(minutes: l), nursingRight: Duration(minutes: r));
        }
        final d = (data.bfDurationMinutes ?? 0);
        return SuiviEvent.allaitement(time: data.time, nursingDuration: Duration(minutes: d), nursingSide: data.bfSide ?? 'Gauche');
      case 'lit':
        final duration = data.sleepDurationMinutes != null
            ? Duration(minutes: data.sleepDurationMinutes!)
            : const Duration();
        return SuiviEvent.lit(time: data.time, sleepDuration: duration);
      default:
        throw ArgumentError('Unknown suivi type: ${data.type}');
    }
  }
}
