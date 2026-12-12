import '../customer/subscriptions.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../widgets/common.dart';
import '../../widgets/role_shell.dart';
import '../owner/dashboard.dart';
import '../shared/inventory_screen.dart';
import '../shared/orders_manager.dart';

class StaffShell extends StatelessWidget {
  const StaffShell({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    return RoleShell(tabs: [
      NavTab('Dashboard', Icons.dashboard_outlined, Icons.dashboard_rounded, () => const AdminDashboard(owner: false)),
      NavTab('Orders', Icons.receipt_long_outlined, Icons.receipt_long_rounded, () => const OrdersManager(), badge: () => s.orders.where((o) => o.status == 'placed').length),
      NavTab('Inventory', Icons.warehouse_outlined, Icons.warehouse_rounded, () => const InventoryScreen(embedded: true)),
      NavTab('Profile', Icons.person_outline_rounded, Icons.person_rounded, () => const StaffProfile()),
    ]);
  }
}

class StaffProfile extends StatelessWidget {
  const StaffProfile({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final me = s.me;
    final perms = [
      ('Manage orders', me?.orders ?? false), ('Update inventory', me?.inventory ?? false),
      ('Add / edit products', me?.products ?? false), ('Change prices', me?.prices ?? false),
    ];
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(18, 18, 18, 24), children: [
          Text('Profile', style: display(32)).rise(0),
          const SizedBox(height: 14),
          Aurora(
            child: Row(children: [
              CircleAvatar(radius: 32, backgroundColor: Colors.white24, child: Text(s.session?.name.substring(0, 1) ?? '?', style: display(28, color: Colors.white))),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.session?.name ?? '', style: display(24, color: Colors.white)), Text('Employee ID · ${s.session?.id}', style: body(12.5, color: Colors.white70)),
              ])),
            ]),
          ).rise(1),
          Panel(
            onTap: () => go(context, const SubscriptionsAdminScreen()),
            child: Row(children: [
              const Icon(Icons.event_repeat_rounded, color: C.leaf600), const SizedBox(width: 12),
              Expanded(child: Text('Subscriptions · tomorrow\'s list', style: body(14.5, w: FontWeight.w800))),
              const Icon(Icons.chevron_right_rounded, color: C.mute),
            ]),
          ).rise(1),
          const SectionTitle('Your permissions'),
          Panel(
            child: Column(children: [
              for (final p in perms)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Row(children: [
                    Icon(p.$2 ? Icons.check_circle_rounded : Icons.lock_rounded, color: p.$2 ? C.leaf600 : C.mute, size: 20), const SizedBox(width: 10),
                    Text(p.$1, style: body(14, w: FontWeight.w700, color: p.$2 ? C.ink : C.mute)),
                  ]),
                ),
              const SizedBox(height: 4),
              Text('Permissions are managed by the store owner.', style: body(12, color: C.mute)),
            ]),
          ).rise(2),
          const SizedBox(height: 16),
          SoftButton('Sign out', danger: true, icon: Icons.logout_rounded, onTap: () async {
            if (await confirm(context, 'Sign out?', 'End your shift?', yes: 'Sign out')) s.signOut();
          }),
        ]),
      ),
    );
  }
}
