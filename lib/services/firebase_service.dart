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

  /// Google sign-in on Google's own web "Choose an account" page, opened in a browser tab over the app.
  /// If that page cannot be used on a phone, the built-in account popup is used instead.
  /// Returns null when the user closes it without choosing.
  static Future<({String uid, String name, String email})?> googleSignIn() async {
    ({String uid, String name, String email}) who(User u) => (uid: u.uid, name: u.displayName ?? '', email: u.email ?? '');
    try {
      final web = GoogleAuthProvider()..setCustomParameters({'prompt': 'select_account'});
      return who((await FirebaseAuth.instance.signInWithProvider(web)).user!);
    } on FirebaseAuthException catch (e) {
      if (e.code.contains('cancel')) return null;
    } catch (_) {}
    await _googleOut; // a sign-out still finishing in the background
    final g = await GoogleSignIn().signIn();
    if (g == null) return null;
    final a = await g.authentication;
    final cred = GoogleAuthProvider.credential(accessToken: a.accessToken, idToken: a.idToken);
    return who((await FirebaseAuth.instance.signInWithCredential(cred)).user!);
  }

  static Future<void> signOut() async {
    if (!enabled) return;
    await FirebaseAuth.instance.signOut(); // local and instant
    _googleOut = GoogleSignIn().signOut().then((_) {}, onError: (_) {}); // needs the network, so do not wait

  }
}
