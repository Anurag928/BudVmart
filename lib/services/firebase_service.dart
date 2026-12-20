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

  /// Adds 1 to [countField] and [by] to [sumField] on the server, safe when many phones rate at once.
  static void addRating(String col, String id, String sumField, String countField, int by) {
    if (!enabled) return;
    FirebaseFirestore.instance.collection(col).doc(id).update({sumField: FieldValue.increment(by), countField: FieldValue.increment(1)});
  }

  static void delete(String col, String id) {
    if (!enabled) return;
    FirebaseFirestore.instance.collection(col).doc(id).delete();
  }

  /// Live list of a collection. Pass [field] with [equals] or [whereIn] to read only what the signed-in
  /// person is allowed to see (the security rules require such a filter for private data).
  static StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? listen(
      String col, void Function(List<Map<String, dynamic>> rows) cb,
      {String? field, Object? equals, List<Object>? whereIn}) {
    if (!enabled) return null;
    Query<Map<String, dynamic>> q = FirebaseFirestore.instance.collection(col);
    if (field != null && equals != null) q = q.where(field, isEqualTo: equals);
    if (field != null && whereIn != null) q = q.where(field, whereIn: whereIn);
    return q.snapshots().listen((s) => cb(s.docs.map((d) => d.data()).toList()), onError: (_) {});
  }

  /// Live single document. [cb] gets null when it does not exist.
  static StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? listenDoc(
      String col, String id, void Function(Map<String, dynamic>? data) cb) {
    if (!enabled) return null;
    return FirebaseFirestore.instance.collection(col).doc(id).snapshots().listen((d) => cb(d.data()), onError: (_) {});
  }

  static String? get uid => enabled ? FirebaseAuth.instance.currentUser?.uid : null;
  static bool get signedIn => enabled && FirebaseAuth.instance.currentUser != null;
  static String? get email => enabled ? FirebaseAuth.instance.currentUser?.email : null;

  /// The login Firebase keeps on the phone. It can take a moment to be restored at start-up, so wait for it.
  static Future<User?> restoredUser() async =>
      FirebaseAuth.instance.currentUser ??
      await FirebaseAuth.instance.authStateChanges().first.timeout(const Duration(seconds: 8), onTimeout: () => null);

  static Future<void>? _googleOut;

  // ---------- Auth ----------
  static Future<void> emailLogin(String email, String password) async {
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(email: email.trim(), password: password);
    } catch (e) { throw _authError(e, 'Wrong email or password'); }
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

  static Future<String> verifyOtp(String code) async {
    final id = _verificationId;
    if (id == null) throw 'Request an OTP first';
    final cred = PhoneAuthProvider.credential(verificationId: id, smsCode: code);
    return (await FirebaseAuth.instance.signInWithCredential(cred)).user!.uid;
  }

  // ---------- staff and delivery partners use real Firebase accounts too (no PIN is stored in the database)
  static String staffEmail(String id) => '${id.trim().toLowerCase()}@staff.budvmart.app';
  static String riderId(String phone) => 'd${phone.trim()}';
  static String riderEmail(String phone) => '${riderId(phone)}@rider.budvmart.app';
  static String _crewPassword(String pin) => 'bvm-$pin';

  static String _authError(Object e, String notFound) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
        case 'invalid-email':
          return notFound;
        case 'email-already-in-use':
          return 'This account is already registered. Sign in instead';
        case 'user-disabled':
          return 'This account has been disabled';
        case 'too-many-requests':
          return 'Too many attempts. Try again in a few minutes';
        case 'network-request-failed':
          return 'No internet connection';
      }
      return e.message ?? e.code;
    }
    return e.toString();
  }

  static Future<void> crewSignUp(String email, String pin) async {
    try {
      await FirebaseAuth.instance.createUserWithEmailAndPassword(email: email, password: _crewPassword(pin));
    } catch (e) { throw _authError(e, 'Could not create the account'); }
  }

  static Future<void> crewSignIn(String email, String pin, String notFound) async {
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(email: email, password: _crewPassword(pin));
    } catch (e) { throw _authError(e, notFound); }
  }

  /// Google sign-in with the account list shown inside the app. Returns null when the user closes it.
  static Future<({String uid, String name, String email})?> googleSignIn() async {
    await _googleOut; // a sign-out still finishing in the background
    final google = GoogleSignIn();
    // Forget the last choice first, so the list is always shown instead of picking an account silently.
    try { await google.signOut(); } catch (_) {}
    final g = await google.signIn();
    if (g == null) return null;
    final a = await g.authentication;
    // The ID token alone is enough for Firebase; leaving the access token out avoids
    // "audience is not supported" when the build and the Firebase project disagree.
    final cred = GoogleAuthProvider.credential(idToken: a.idToken);
    final u = (await FirebaseAuth.instance.signInWithCredential(cred)).user!;
    return (uid: u.uid, name: u.displayName ?? '', email: u.email ?? '');
  }

  static Future<void> signOut() async {
    if (!enabled) return;
    await FirebaseAuth.instance.signOut(); // local and instant
    _googleOut = GoogleSignIn().signOut().then((_) {}, onError: (_) {}); // needs the network, so do not wait

  }
}
