import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../core/config.dart';
import 'firebase_service.dart';

/// Push notifications that also arrive when the app is closed.
/// Each device subscribes to Firebase Cloud Messaging "topics" for the audiences it belongs to, and a small
/// free relay (push-worker/worker.js on Cloudflare) sends messages to a topic after checking the sender is signed in.
class PushService {
  static Set<String>? _current; // topics this phone is subscribed to (saved, so it survives restarts)
  static Future<void> _queue = Future.value();
  static const _key = 'budvmart_topics';

  /// Maps a notice audience to an FCM topic name.
  static String topicFor(String audience) {
    if (const {'customers', 'staff', 'owner', 'delivery'}.contains(audience)) return audience;
    if (audience.startsWith('delivery:')) return 'delivery_${audience.substring(9)}';
    return 'u_$audience';
  }

  static bool get ready => FirebaseService.enabled && Config.pushReady;

  /// Subscribes to the topics for the signed-in person and drops the ones they no longer belong to.
  static Future<void> setAudiences(Set<String> audiences) {
    final want = audiences.map(topicFor).toSet();
    return _queue = _queue.then((_) => _apply(want));
  }

  static Future<void> _apply(Set<String> want) async {
    if (!ready) return;
    try {
      final fm = FirebaseMessaging.instance;
      final sp = await SharedPreferences.getInstance();
      var have = _current ?? sp.getStringList(_key)?.toSet();
      if (have == null) {
        // Older versions never recorded their topics: a fresh token clears all of the leftovers once.
        await fm.deleteToken();
        have = <String>{};
        await sp.setStringList(_key, []);
      }
      _current = have;
      if (want.length == have.length && want.containsAll(have)) return;
      if (have.isEmpty && want.isNotEmpty) await fm.requestPermission();
      for (final t in have.difference(want)) {
        await fm.unsubscribeFromTopic(t);
        have.remove(t);
        await sp.setStringList(_key, have.toList());
      }
      for (final t in want.difference(have)) {
        await fm.subscribeToTopic(t);
        have.add(t);
        await sp.setStringList(_key, have.toList());
      }
    } catch (_) {}
  }

  /// Asks the relay to push [title]/[body] to everyone in [audience]. Never throws.
  static Future<void> send(String audience, String title, String body) async {
    if (!ready) return;
    try {
      final token = await FirebaseAuth.instance.currentUser?.getIdToken();
      if (token == null) return;
      await http
          .post(Uri.parse(Config.pushUrl),
              headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
              body: jsonEncode({'topic': topicFor(audience), 'title': title, 'body': body}))
          .timeout(const Duration(seconds: 10));
    } catch (_) {}
  }
}
