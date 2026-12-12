import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../core/theme.dart';
import 'common.dart';

/// The app only works with internet. This checks real reachability (not just Wi-Fi on) and
/// blocks the whole app with a friendly screen until the connection is back.
class ConnectivityGate extends StatefulWidget {
  final Widget child;
  const ConnectivityGate({super.key, required this.child});
  @override
  State<ConnectivityGate> createState() => _ConnectivityGateState();
}

class _ConnectivityGateState extends State<ConnectivityGate> with WidgetsBindingObserver {
  bool? online;
  bool checking = false;
  int _fails = 0; // consecutive failed checks while we believed we were online
  StreamSubscription? sub;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    check(startup: true);
    sub = Connectivity().onConnectivityChanged.listen((_) => check(silent: true));
    timer = Timer.periodic(const Duration(seconds: 15), (_) => check(silent: true));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Coming back from the background: the radio may still be waking up, so check quietly.
    if (state == AppLifecycleState.resumed) check(silent: true);
  }

  @override
  void dispose() { WidgetsBinding.instance.removeObserver(this); sub?.cancel(); timer?.cancel(); super.dispose(); }

  /// One reachability probe: any of a few well-known hosts answering is enough.
  static Future<bool> _probe() async {
    for (final host in const ['google.com', 'firestore.googleapis.com', 'one.one.one.one']) {
      try {
        final r = await InternetAddress.lookup(host).timeout(const Duration(seconds: 4));
        if (r.isNotEmpty && r.first.rawAddress.isNotEmpty) return true;
      } catch (_) {}
    }
    return false;
  }

  Future<void> check({bool silent = false, bool startup = false}) async {
    if (kIsWeb) { if (mounted) setState(() { online = true; checking = false; }); return; }
    if (checking) return;
    checking = true;
    if (!silent && mounted) setState(() {});
    // When the app has just opened, the phone often needs a few seconds before the network answers.
    // Keep showing the splash and retry instead of jumping straight to "No internet".
    final tries = startup ? 5 : (silent ? 2 : 3);
    var ok = false;
    for (var i = 0; i < tries && !ok; i++) {
      if (i > 0) await Future.delayed(Duration(milliseconds: 1200 * i));
      ok = await _probe();
    }
    checking = false;
    if (!mounted) return;
    setState(() {
      if (ok) {
        _fails = 0;
        online = true;
      } else if (online == true) {
        // Already running: only drop to the offline page after two bad checks in a row.
        _fails++;
        if (_fails >= 2) online = false;
      } else {
        online = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) => Stack(children: [
        widget.child,
        if (online != true)
          Positioned.fill(
            child: Material(
              color: C.leaf950,
              child: online == null ? const _Connecting() : _Offline(onRetry: () => check(), busy: checking),
            ),
          ),
      ]);
}

class _Connecting extends StatelessWidget {
  const _Connecting();
  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
        const AppImage('assets/img/hero.jpg'),
        Container(color: C.leaf950.withOpacity(.72)),
        Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('BudvMart', style: display(40, color: Colors.white)),
          const SizedBox(height: 18),
          const SizedBox(width: 26, height: 26, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.6)),
        ])),
      ]);
}

class _Offline extends StatelessWidget {
  final VoidCallback onRetry; final bool busy;
  const _Offline({required this.onRetry, required this.busy});
  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
        const AppImage('assets/img/hero.jpg'),
        Container(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [C.leaf950.withOpacity(.55), C.leaf950.withOpacity(.95)]))),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(mainAxisAlignment: MainAxisAlignment.end, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.white.withOpacity(.14), shape: BoxShape.circle, border: Border.all(color: Colors.white24)),
                child: const Icon(Icons.wifi_off_rounded, color: Colors.white, size: 34),
              ).animate(onPlay: (c) => c.repeat(reverse: true)).scale(begin: const Offset(1, 1), end: const Offset(1.08, 1.08), duration: 1.2.seconds),
              const SizedBox(height: 20),
              Text('No internet connection', style: display(34, color: Colors.white)).animate().fadeIn().slideY(begin: .2),
              const SizedBox(height: 8),
              Text('BudvMart needs the internet to show fresh stock, prices and your orders. Connect to Wi-Fi or mobile data and try again.',
                  style: body(14.5, color: Colors.white70)).animate().fadeIn(delay: 150.ms),
              const SizedBox(height: 26),
              GButton('Try again', icon: Icons.refresh_rounded, loading: busy, onTap: onRetry),
            ]),
          ),
        ),
      ]);
}
