import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/app_user.dart';
import '../utils/constants.dart';

/// Wraps Firebase Auth (email/password + Google) and keeps the matching
/// `users/{uid}` Firestore profile document in sync.
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  // On Flutter Web, google_sign_in needs an explicit OAuth client ID or it
  // fails with a cryptic "Null check operator used on a null value" error.
  // Android/iOS don't need this — they pick up their client IDs from
  // firebase_options.dart / native config automatically.
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    clientId: kIsWeb ? AppConstants.googleWebClientId : null,
  );

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  Future<AppUser?> getUserProfile(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    if (!doc.exists) return null;
    return AppUser.fromMap(uid, doc.data()!);
  }

  Stream<AppUser?> userProfileStream(String uid) {
    return _db.collection('users').doc(uid).snapshots().map(
          (doc) => doc.exists ? AppUser.fromMap(uid, doc.data()!) : null,
        );
  }

  Future<AppUser> signUpWithEmail({
    required String name,
    required String email,
    required String password,
    String phone = '',
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(email: email, password: password);
    await cred.user!.updateDisplayName(name);
    final appUser = AppUser(
      uid: cred.user!.uid,
      name: name,
      email: email,
      phone: phone,
      isAdmin: false,
      createdAt: DateTime.now(),
    );
    await _db.collection('users').doc(cred.user!.uid).set(appUser.toMap());
    return appUser;
  }

  Future<AppUser?> signInWithEmail({required String email, required String password}) async {
    final cred = await _auth.signInWithEmailAndPassword(email: email, password: password);
    return getUserProfile(cred.user!.uid);
  }

  Future<AppUser?> signInWithGoogle() async {
    final googleUser = await _googleSignIn.signIn();
    if (googleUser == null) return null; // user cancelled

    final googleAuth = await googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );
    final userCred = await _auth.signInWithCredential(credential);
    final uid = userCred.user!.uid;

    final existing = await getUserProfile(uid);
    if (existing != null) return existing;

    // First-time Google sign in: create the Firestore profile.
    final appUser = AppUser(
      uid: uid,
      name: userCred.user!.displayName ?? 'Customer',
      email: userCred.user!.email ?? '',
      photoUrl: userCred.user!.photoURL,
      isAdmin: false,
      createdAt: DateTime.now(),
    );
    await _db.collection('users').doc(uid).set(appUser.toMap());
    return appUser;
  }

  Future<void> sendPasswordReset(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  Future<void> updateProfile(AppUser user) async {
    await _db.collection('users').doc(user.uid).update(user.toMap());
  }

  Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
  }
}
