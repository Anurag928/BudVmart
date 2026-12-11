import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'core/theme.dart';
import 'data/app_state.dart';
import 'screens/auth/sign_in.dart';
import 'screens/customer/customer_shell.dart';
import 'screens/delivery/delivery_shell.dart';
import 'screens/owner/owner_shell.dart';
import 'screens/staff/staff_shell.dart';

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
        title: 'BudvMart', debugShowCheckedModeBanner: false, theme: buildTheme(), home: const Root());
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
    } else {
      page = switch (s.session!.role) {
        'owner' => const OwnerShell(),
        'staff' => const StaffShell(),
        'delivery' => const DeliveryShell(),
        _ => const CustomerShell(),
      };
    }
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 450),
      switchInCurve: Curves.easeOutCubic,
      child: KeyedSubtree(key: ValueKey('${s.ready}-${s.session?.role}-${s.session?.id}'), child: page),
    );
  }
}

class Splash extends StatelessWidget {
  const Splash({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        body: Container(
          decoration: const BoxDecoration(gradient: C.hero),
          child: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('🌿', style: TextStyle(fontSize: 72)).animate().scale(duration: 700.ms, curve: Curves.elasticOut),
              const SizedBox(height: 12),
              Text('BudvMart', style: display(38, color: Colors.white)).animate().fadeIn(delay: 250.ms).slideY(begin: .3),
              const SizedBox(height: 4),
              Text('Fresh market · direct to door', style: body(13, color: Colors.white70)).animate().fadeIn(delay: 500.ms),
            ]),
          ),
        ),
      );
}
