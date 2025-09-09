import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:lioby/firestore/firebase_service.dart';
import 'package:lioby/firestore/firestore_data_schema.dart';

class AuthStore extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  User? _user;
  bool _loading = false;
  String? _error;
  bool _justSignedUp = false; // True only right after a successful signup
  
  User? get user => _user;
  String? get email => _user?.email;
  String? get uid => _user?.uid;
  bool get isAuthenticated => _user != null;
  bool get isLoading => _loading;
  String? get error => _error;
  bool get justSignedUp => _justSignedUp;

  Future<void> init() async {
    _user = _auth.currentUser;
    _auth.authStateChanges().listen((User? user) {
      _user = user;
      _error = null;
      notifyListeners();
    });
    notifyListeners();
  }

  Future<void> signOut() async {
    try {
      await _auth.signOut();
      _user = null;
      _error = null;
      _justSignedUp = false;
    } catch (e) {
      _setError('Erreur lors de la déconnexion: $e');
    }
    notifyListeners();
  }

  Future<bool> signUp({required String email, required String password}) async {
    _setLoading(true);
    try {
      final v = _validate(email: email, password: password);
      if (v != null) {
        _setError(v);
        return false;
      }
      
      final UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      
      final user = result.user;
      if (user != null) {
        // Create user profile in Firestore
        final profile = UserProfile(
          uid: user.uid,
          email: email,
          createdAt: DateTime.now(),
          displayName: user.displayName,
          photoUrl: user.photoURL,
        );
        await FirebaseService.createUserProfile(profile);
        
        _user = user;
        _error = null;
        _justSignedUp = true; // mark as new signup to trigger child onboarding once
        notifyListeners();
        return true;
      }
      return false;
    } on FirebaseAuthException catch (e) {
      String errorMessage;
      switch (e.code) {
        case 'weak-password':
          errorMessage = 'Le mot de passe est trop faible';
          break;
        case 'email-already-in-use':
          errorMessage = 'Ce compte existe déjà';
          break;
        case 'invalid-email':
          errorMessage = 'Email invalide';
          break;
        default:
          errorMessage = 'Erreur: ${e.message}';
      }
      _setError(errorMessage);
      return false;
    } catch (e) {
      _setError('Erreur inattendue: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> signIn({required String email, required String password}) async {
    _setLoading(true);
    try {
      final v = _validate(email: email, password: password);
      if (v != null) {
        _setError(v);
        return false;
      }
      
      final UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      
      _user = result.user;
      _error = null;
      _justSignedUp = false; // regular login
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      String errorMessage;
      switch (e.code) {
        case 'user-not-found':
          errorMessage = 'Aucun compte trouvé pour cet email';
          break;
        case 'wrong-password':
          errorMessage = 'Mot de passe incorrect';
          break;
        case 'invalid-email':
          errorMessage = 'Email invalide';
          break;
        case 'user-disabled':
          errorMessage = 'Ce compte a été désactivé';
          break;
        default:
          errorMessage = 'Erreur: ${e.message}';
      }
      _setError(errorMessage);
      return false;
    } catch (e) {
      _setError('Erreur inattendue: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> signInWithGoogle() async {
    _setLoading(true);
    try {
      UserCredential result;
      if (kIsWeb) {
        final provider = GoogleAuthProvider();
        provider.addScope('email');
        result = await _auth.signInWithPopup(provider);
      } else {
        final provider = GoogleAuthProvider();
        provider.addScope('email');
        result = await _auth.signInWithProvider(provider);
      }

      final user = result.user;
      if (user == null) {
        _setError("Échec de la connexion Google");
        return false;
      }

      // If it's a new user, create a profile document
      if (result.additionalUserInfo?.isNewUser ?? false) {
        final profile = UserProfile(
          uid: user.uid,
          email: user.email ?? 'sans-email',
          createdAt: DateTime.now(),
          displayName: user.displayName,
          photoUrl: user.photoURL,
        );
        await FirebaseService.createUserProfile(profile);
        _justSignedUp = true;
      } else {
        _justSignedUp = false;
      }

      _user = user;
      _error = null;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      String? msg;
      switch (e.code) {
        case 'account-exists-with-different-credential':
          msg = 'Un compte existe déjà avec une autre méthode (email ou Apple).';
          break;
        case 'invalid-credential':
          msg = 'Identifiants Google invalides.';
          break;
        case 'operation-not-allowed':
          msg = 'La connexion Google n\'est pas activée.';
          break;
        case 'user-disabled':
          msg = 'Ce compte a été désactivé.';
          break;
        case 'popup-closed-by-user':
          msg = null;
          break;
        default:
          msg = 'Erreur: ${e.message}';
      }
      _setError(msg);
      return false;
    } catch (e) {
      _setError('Erreur inattendue: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  void clearJustSignedUp() {
    if (_justSignedUp) {
      _justSignedUp = false;
      notifyListeners();
    }
  }

  String? _validate({required String email, required String password}) {
    final emailOk = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
    if (!emailOk) return 'Email invalide';
    if (password.trim().length < 6) return 'Mot de passe: 6 caractères minimum';
    return null;
  }

  void _setLoading(bool v) {
    _loading = v;
    notifyListeners();
  }

  void _setError(String? v) {
    _error = v;
    notifyListeners();
  }

  // Additional Firebase Auth methods
  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      String errorMessage;
      switch (e.code) {
        case 'user-not-found':
          errorMessage = 'Aucun compte trouvé pour cet email';
          break;
        case 'invalid-email':
          errorMessage = 'Email invalide';
          break;
        default:
          errorMessage = 'Erreur: ${e.message}';
      }
      throw errorMessage;
    }
  }

  Future<void> updateProfile({String? displayName}) async {
    final user = _auth.currentUser;
    if (user != null && displayName != null) {
      await user.updateDisplayName(displayName);
      await user.reload();
      _user = _auth.currentUser;
      notifyListeners();
    }
  }
}
