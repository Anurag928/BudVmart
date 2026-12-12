import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'core/theme.dart';
import 'data/app_state.dart';
import 'screens/auth/notification_permission.dart';
import 'screens/auth/onboarding.dart';
import 'screens/auth/pending_approval.dart';
import 'screens/auth/sign_in.dart';
import 'screens/customer/customer_shell.dart';
import 'screens/delivery/delivery_shell.dart';
import 'screens/owner/owner_shell.dart';
import 'screens/staff/staff_shell.dart';
import 'widgets/common.dart';
import 'widgets/connectivity_gate.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent, statusBarIconBrightness: Brightness.dark, systemNavigationBarColor: Colors.white));
  runApp(ChangeNotifierProvider(create: (_) => AppState()..init(), child: const BudvMartApp()));
}

class BudvMartApp extends StatelessWidget {
  const BudvMartApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'BudvMart', debugShowCheckedModeBanner: false, theme: buildTheme(), home: const Root(),
        scrollBehavior: const _SmoothScroll(),
        // The whole app needs internet: this blocks every screen until a real connection exists.
        builder: (context, child) => ConnectivityGate(child: child ?? const SizedBox.shrink()));
}

/// iPhone-style bouncy scrolling everywhere, with no Android glow.
class _SmoothScroll extends MaterialScrollBehavior {
  const _SmoothScroll();
  @override
  ScrollPhysics getScrollPhysics(BuildContext context) => const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());
  @override
  Widget buildOverscrollIndicator(BuildContext context, Widget child, ScrollableDetails details) => child;
}

class Root extends StatelessWidget {
  const Root({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final Widget page;
    if (!s.ready) {
      page = const Splash();
    } else if (s.session == null) {
      page = const SignInScreen();
    } else if (s.crewLoading) {
      page = const Splash();
    } else if (s.needsNotificationPrompt) {
      page = const NotificationPermissionScreen();
    } else {
      page = switch (s.session!.role) {
        'owner' => const OwnerShell(),
        'staff' => s.approval == 'approved' ? const StaffShell() : const PendingApprovalScreen(),
        'delivery' => s.approval == 'approved' ? const DeliveryShell() : const PendingApprovalScreen(),
        _ => s.needsOnboarding ? const OnboardingScreen() : const CustomerShell(),
      };
    }
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 520),
      switchInCurve: Curves.easeOutQuart,
      switchOutCurve: Curves.easeInCubic,
      // one screen fades out while the next fades in and settles from slightly larger
      transitionBuilder: (child, a) => FadeTransition(
        opacity: a,
        child: ScaleTransition(scale: Tween(begin: 1.04, end: 1.0).animate(a), child: child),
      ),
      child: KeyedSubtree(key: ValueKey('${s.ready}-${s.session?.role}-${s.session?.id}-${s.needsOnboarding}-${s.approval}-${s.crewLoading}-${s.needsNotificationPrompt}'), child: page),
    );
  }
}

class Splash extends StatelessWidget {
  const Splash({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        body: Stack(fit: StackFit.expand, children: [
          const AppImage('assets/img/hero.jpg'),
          Container(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [C.leaf950.withOpacity(.7), C.leaf950.withOpacity(.92)]))),
          Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 74, height: 74,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [C.leaf300, C.leaf600]),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [BoxShadow(color: C.leaf400.withOpacity(.6), blurRadius: 40, spreadRadius: -4)],
                ),
                child: const Icon(Icons.eco_rounded, color: Colors.white, size: 38),
              ).animate().scale(begin: const Offset(.3, .3), duration: 700.ms, curve: Curves.elasticOut).fadeIn(duration: 300.ms),
              const SizedBox(height: 18),
              Text('BudvMart', style: display(46, color: Colors.white)).animate().fadeIn(delay: 250.ms).slideY(begin: .3),
              const SizedBox(height: 6),
              Text('Fresh market · direct to door', style: body(13.5, color: Colors.white70)).animate().fadeIn(delay: 550.ms),
              const SizedBox(height: 28),
              const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: C.leaf300)).animate().fadeIn(delay: 900.ms),
            ]),
          ),
        ]),
      );
}
