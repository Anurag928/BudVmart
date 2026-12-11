import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Wraps Firebase. If google-services.json is missing, [enabled] stays false and the
/// app runs fully in demo mode (local storage) so every screen can still be tested.
class FirebaseService {
  static bool enabled = false;
  static String? _verificationId;

  static Future<void> init() async {
    try {
      await Firebase.initializeApp();
      enabled = true;
    } catch (_) {
      enabled = false;
    }
  }

  // ---------- Firestore ----------
  static void set(String col, String id, Map<String, dynamic> data) {
    if (!enabled) return;
    FirebaseFirestore.instance.collection(col).doc(id).set(data);
  }

  static void delete(String col, String id) {
    if (!enabled) return;
    FirebaseFirestore.instance.collection(col).doc(id).delete();
  }

  static StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? listen(
      String col, void Function(List<Map<String, dynamic>> rows) cb) {
    if (!enabled) return null;
    return FirebaseFirestore.instance
        .collection(col)
        .snapshots()
        .listen((s) => cb(s.docs.map((d) => d.data()).toList()));
  }

  // ---------- Auth ----------
  static Future<void> emailLogin(String email, String password) async {
    await FirebaseAuth.instance.signInWithEmailAndPassword(email: email, password: password);
  }

  /// Sends the SMS. Returns normally once the code has been sent.
  static Future<void> sendOtp(String phone10) async {
    final done = Completer<void>();
    await FirebaseAuth.instance.verifyPhoneNumber(
      phoneNumber: '+91$phone10',
      timeout: const Duration(seconds: 60),
      verificationCompleted: (_) {},
      verificationFailed: (e) => done.completeError(e.message ?? 'Could not send OTP'),
      codeSent: (id, _) {
        _verificationId = id;
        if (!done.isCompleted) done.complete();
      },
      codeAutoRetrievalTimeout: (id) => _verificationId = id,
    );
    return done.future;
  }

  static Future<void> verifyOtp(String code) async {
    final id = _verificationId;
    if (id == null) throw 'Request an OTP first';
    final cred = PhoneAuthProvider.credential(verificationId: id, smsCode: code);
    await FirebaseAuth.instance.signInWithCredential(cred);
  }

  /// Google sign-in. Returns null when the user closes the account picker.
  static Future<({String uid, String name, String email})?> googleSignIn() async {
    final g = await GoogleSignIn().signIn();
    if (g == null) return null;
    final a = await g.authentication;
    final cred = GoogleAuthProvider.credential(accessToken: a.accessToken, idToken: a.idToken);
    final u = (await FirebaseAuth.instance.signInWithCredential(cred)).user!;
    return (uid: u.uid, name: u.displayName ?? '', email: u.email ?? '');
  }

  static Future<void> signOut() async {
    if (!enabled) return;
    try { await GoogleSignIn().signOut(); } catch (_) {}
    await FirebaseAuth.instance.signOut();
  }
}
