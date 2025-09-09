import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lioby/firestore/firebase_service.dart';
import 'package:lioby/firestore/firestore_data_schema.dart';

class DuplicateChildNameException implements Exception {
  DuplicateChildNameException(this.message);
  final String message;
  @override
  String toString() => message;
}

class ChildrenStore extends ChangeNotifier {
  final List<ChildProfileData> _children = [];
  String? _activeChildId;
  StreamSubscription? _childrenSub;
  bool _loading = false;

  List<ChildProfileData> get children => List.unmodifiable(_children);
  String? get activeChildId => _activeChildId;
  ChildProfileData? get activeChild {
    final id = _activeChildId;
    if (id == null) return null;
    try {
      return _children.firstWhere((c) => c.id == id);
    } catch (_) {
      return null;
    }
  }
  bool get isLoading => _loading;

  Future<void> initializeFirebaseListeners() async {
    await _childrenSub?.cancel();
    _loading = true;
    notifyListeners();

    // Load persisted active child id (remote first, then local)
    final uid = FirebaseService.currentUserId;
    SharedPreferences? prefs;
    String? persistedLocal;
    String? persistedRemote;
    if (uid != null) {
      prefs = await SharedPreferences.getInstance();
      persistedLocal = prefs.getString(_prefsKey(uid));
      persistedRemote = await FirebaseService.getActiveChildId();
    }

    _childrenSub = FirebaseService.getChildrenStream().listen((list) async {
      _children
        ..clear()
        ..addAll(list);
      _loading = false;

      // Ensure active child is valid
      if (_children.isEmpty) {
        _activeChildId = null;
      } else {
        String? nextActive;
        if (persistedRemote != null && _children.any((c) => c.id == persistedRemote)) {
          nextActive = persistedRemote;
        } else if (persistedLocal != null && _children.any((c) => c.id == persistedLocal)) {
          nextActive = persistedLocal;
        } else if (_activeChildId != null && _children.any((c) => c.id == _activeChildId)) {
          nextActive = _activeChildId;
        } else {
          nextActive = _children.first.id;
        }
        final changed = _activeChildId != nextActive;
        _activeChildId = nextActive;

        // Persist selection if changed
        if (changed && uid != null && nextActive != null) {
          await FirebaseService.setActiveChildId(nextActive);
          await prefs?.setString(_prefsKey(uid), nextActive);
        }
      }

      notifyListeners();
    }, onError: (e) {
      debugPrint('Children stream error: $e');
      _loading = false;
      notifyListeners();
    });
  }

  Future<void> addChild(String firstName) async {
    final normalized = firstName.trim();
    if (normalized.isEmpty) {
      throw Exception("Le prénom ne peut pas être vide.");
    }
    final exists = _children.any((c) => c.firstName.trim().toLowerCase() == normalized.toLowerCase());
    if (exists) {
      throw DuplicateChildNameException("Vous avez déjà un enfant avec ce prénom. Choisissez un prénom différent.");
    }

    final id = FirebaseService.generateId();
    final child = ChildProfileData(id: id, firstName: normalized, createdAt: DateTime.now());
    await FirebaseService.addChild(child);
    // Optimistically add locally so the selector and app bar show it immediately
    if (!_children.any((c) => c.id == id)) {
      _children.add(child);
      notifyListeners();
    }
    await selectChild(id);
  }

  Future<void> selectChild(String id) async {
    _activeChildId = id;
    final uid = FirebaseService.currentUserId;
    if (uid != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey(uid), id);
      await FirebaseService.setActiveChildId(id);
    }
    notifyListeners();
  }

  Future<void> clear() async {
    await _childrenSub?.cancel();
    _children.clear();
    _activeChildId = null;
    _loading = false;
    notifyListeners();
  }

  Future<void> renameChild(String id, String newFirstName) async {
    final normalized = newFirstName.trim();
    if (normalized.isEmpty) {
      throw Exception("Le prénom ne peut pas être vide.");
    }
    final exists = _children.any((c) => c.id != id && c.firstName.trim().toLowerCase() == normalized.toLowerCase());
    if (exists) {
      throw DuplicateChildNameException("Vous avez déjà un enfant avec ce prénom. Choisissez un prénom différent.");
    }
    await FirebaseService.updateChildName(childId: id, firstName: normalized);
  }

  Future<void> deleteChild(String id) async {
    await FirebaseService.deleteChild(id);
    // Selection will be reconciled by the stream in initializeFirebaseListeners
  }

  String _prefsKey(String uid) => 'active_child_$uid';
}
