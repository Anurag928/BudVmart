import 'broadcast.dart';
import '../customer/subscriptions.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../widgets/common.dart';
import '../shared/inventory_screen.dart';
import 'admin_pages.dart';
import 'prices.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final items = <(IconData, String, String, Widget)>[
      (Icons.warehouse_rounded, 'Inventory', 'Stock levels & restock', const InventoryScreen()),
      (Icons.sell_rounded, 'Price management', 'Edit prices, bulk changes', const PricesScreen()),
      (Icons.category_rounded, 'Categories', 'Add, edit, reorder', const CategoriesAdminScreen()),
      (Icons.send_rounded, 'Send an offer', 'Notify every customer', const BroadcastScreen()),
      (Icons.campaign_rounded, 'Homepage & offers', 'Banners, featured, discounts', const HomepageOffersScreen()),
      (Icons.admin_panel_settings_rounded, 'Staff permissions', s.pendingStaff > 0 ? '${s.pendingStaff} waiting for approval' : '${s.staff.length} accounts', const StaffPermissionsScreen()),
      (Icons.event_repeat_rounded, 'Subscriptions', '${s.subscriptions.where((x) => x.active).length} active · tomorrow\'s list', const SubscriptionsAdminScreen()),
      (Icons.local_shipping_rounded, 'Delivery settings', s.pendingPartners > 0 ? '${s.pendingPartners} rider(s) waiting for approval' : 'Fees, radius, partners', const DeliverySettingsScreen()),
    ];
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(18, 18, 18, 24), children: [
          Text('More', style: display(32)).rise(0),
          const SizedBox(height: 14),
          Aurora(
            child: Row(children: [
              const Text('🏪', style: TextStyle(fontSize: 38)), const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.settings.storeName, style: display(24, color: Colors.white)), Text(s.session?.id ?? '', style: body(12.5, color: Colors.white70)),
              ])),
            ]),
          ).rise(1),
          const SizedBox(height: 14),
          for (var i = 0; i < items.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Panel(
                onTap: () => go(context, items[i].$4),
                child: Row(children: [
                  Container(padding: const EdgeInsets.all(11), decoration: BoxDecoration(color: C.leaf100, borderRadius: BorderRadius.circular(15)), child: Icon(items[i].$1, color: C.leaf700, size: 22)),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(items[i].$2, style: body(15, w: FontWeight.w800)), Text(items[i].$3, style: body(12.5, color: C.soft)),
                  ])),
                  const Icon(Icons.chevron_right_rounded, color: C.mute),
                ]),
              ).rise(i + 2),
            ),
          const SizedBox(height: 8),
          SoftButton('Sign out', danger: true, icon: Icons.logout_rounded, onTap: () async {
            if (await confirm(context, 'Sign out?', 'You will need your credentials to sign back in.', yes: 'Sign out')) s.signOut();
          }),
        ]),
      ),
    );
  }
}
