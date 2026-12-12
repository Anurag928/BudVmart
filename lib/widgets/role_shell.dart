import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../data/app_state.dart';

class NavTab {
  final String label; final IconData icon, activeIcon; final Widget Function() build; final int Function()? badge;
  const NavTab(this.label, this.icon, this.activeIcon, this.build, {this.badge});
}

/// Switch tabs from anywhere (e.g. "View cart" on a product page).
final ValueNotifier<int> shellTab = ValueNotifier(0);

class RoleShell extends StatefulWidget {
  final List<NavTab> tabs;
  const RoleShell({super.key, required this.tabs});
  @override
  State<RoleShell> createState() => _RoleShellState();
}

class _RoleShellState extends State<RoleShell> with SingleTickerProviderStateMixin {
  late final List<Widget?> built = List.filled(widget.tabs.length, null);
  // Fades and lifts the new tab in. The tabs stay alive, so they keep their scroll position.
  late final AnimationController fade = AnimationController(vsync: this, duration: const Duration(milliseconds: 320), value: 1);
  int shown = 0;

  @override
  void initState() { super.initState(); shellTab.value = 0; }

  @override
  void dispose() { fade.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    context.watch<AppState>(); // keeps badges live
    return ValueListenableBuilder<int>(
        valueListenable: shellTab,
        builder: (_, i, __) {
          built[i] ??= widget.tabs[i].build();
          if (i != shown) { shown = i; fade.forward(from: 0); }
          final c = CurvedAnimation(parent: fade, curve: Curves.easeOutCubic);
          return Scaffold(
            extendBody: false,
            body: FadeTransition(
              opacity: c,
              child: SlideTransition(
                position: Tween(begin: const Offset(0, .015), end: Offset.zero).animate(c),
                child: IndexedStack(index: i, children: [
                  for (var k = 0; k < built.length; k++) built[k] ?? const SizedBox.shrink(),
                ]),
              ),
            ),
            bottomNavigationBar: Container(
              decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: C.leaf900.withOpacity(.08), blurRadius: 24, offset: const Offset(0, -6))]),
              child: SafeArea(
                top: false,
                child: NavigationBar(
                  selectedIndex: i, onDestinationSelected: (v) { HapticFeedback.selectionClick(); shellTab.value = v; },
                  animationDuration: const Duration(milliseconds: 420),
                  labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                  destinations: [
                    for (final t in widget.tabs)
                      NavigationDestination(
                        label: t.label,
                        icon: _icon(t.icon, t.badge),
                        selectedIcon: _icon(t.activeIcon, t.badge),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      );
  }

  Widget _icon(IconData i, int Function()? badge) {
    final n = badge?.call() ?? 0;
    return Badge(isLabelVisible: n > 0, label: Text('$n'), backgroundColor: C.petal, child: Icon(i));
  }
}
