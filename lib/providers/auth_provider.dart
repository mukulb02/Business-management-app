import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthProvider extends ChangeNotifier {
  final AuthService _authService;
  final NotificationService _notificationService;

  AuthProvider(this._authService, this._notificationService) {
    _authService.authStateChanges.listen(_onAuthChanged);
  }

  AuthStatus status = AuthStatus.unknown;
  AppUser? currentUser;
  String? errorMessage;
  bool isLoading = false;

  bool get isAdmin => currentUser?.isAdmin ?? false;

  Future<void> _onAuthChanged(User? firebaseUser) async {
    if (firebaseUser == null) {
      currentUser = null;
      status = AuthStatus.unauthenticated;
      notifyListeners();
      return;
    }
    currentUser = await _authService.getUserProfile(firebaseUser.uid);
    status = currentUser != null ? AuthStatus.authenticated : AuthStatus.unauthenticated;
    if (currentUser != null) {
      await _notificationService.registerTokenForUser(currentUser!.uid);
    }
    notifyListeners();
  }

  Future<bool> signUp({
    required String name,
    required String email,
    required String password,
    String phone = '',
  }) => _run(() async {
        currentUser = await _authService.signUpWithEmail(
          name: name,
          email: email,
          password: password,
          phone: phone,
        );
      });

  Future<bool> signIn({required String email, required String password}) => _run(() async {
        currentUser = await _authService.signInWithEmail(email: email, password: password);
      });

  Future<bool> signInWithGoogle() => _run(() async {
        currentUser = await _authService.signInWithGoogle();
      });

  Future<bool> sendPasswordReset(String email) => _run(() async {
        await _authService.sendPasswordReset(email);
      });

  Future<bool> updateProfile({
    required String name,
    required String phone,
    Address? address,
  }) =>
      _run(() async {
        if (currentUser == null) return;
        final updated = currentUser!.copyWith(
          name: name,
          phone: phone,
          addresses: address != null ? [address] : currentUser!.addresses,
        );
        await _authService.updateProfile(updated);
        currentUser = updated;
      });

  Future<void> signOut() async {
    await _authService.signOut();
    currentUser = null;
    status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  Future<bool> _run(Future<void> Function() action) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      await action();
      status = AuthStatus.authenticated;
      isLoading = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      errorMessage = e.message ?? 'Authentication failed.';
      isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      errorMessage = e.toString();
      isLoading = false;
      notifyListeners();
      return false;
    }
  }
}
