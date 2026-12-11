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

class _ConnectivityGateState extends State<ConnectivityGate> {
  bool? online;
  bool checking = false;
  StreamSubscription? sub;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    check();
    sub = Connectivity().onConnectivityChanged.listen((_) => check());
    timer = Timer.periodic(const Duration(seconds: 12), (_) => check(silent: true));
  }

  @override
  void dispose() { sub?.cancel(); timer?.cancel(); super.dispose(); }

  Future<void> check({bool silent = false}) async {
    if (checking) return;
    if (!silent && mounted) setState(() => checking = true);
    bool ok;
    if (kIsWeb) { if (mounted) setState(() { online = true; checking = false; }); return; }
    try {
      final r = await InternetAddress.lookup('google.com').timeout(const Duration(seconds: 5));
      ok = r.isNotEmpty && r.first.rawAddress.isNotEmpty;
    } catch (_) {
      ok = false;
    }
    if (mounted) setState(() { online = ok; checking = false; });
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
