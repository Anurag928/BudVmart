import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';
import '../../widgets/notifications_screen.dart';
import '../../widgets/role_shell.dart';
import '../shared/inventory_screen.dart';
import '../shared/orders_manager.dart';
import 'prices.dart';
import 'product_form.dart';

/// Dashboard for Owner (full) and Staff (permission-gated quick actions).
class AdminDashboard extends StatelessWidget {
  final bool owner;
  const AdminDashboard({super.key, required this.owner});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final today = DateTime.now();
    final todayOrders = s.ordersOn(today);
    final revenue = todayOrders.where((o) => o.status != OS.cancelled).fold(0, (a, o) => a + o.total);
    final pending = s.orders.where((o) => o.status == OS.placed).length;
    final active = s.orders.where((o) => o.active).length;
    final low = s.lowStock;
    final me = s.me;
    final recent = s.orders.take(4).toList();
    final isOpen = s.settings.storeOpen;
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(18, 14, 18, 24), children: [
          Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(owner ? 'Owner dashboard' : 'Staff dashboard', style: body(12.5, color: C.soft)),
              Text('Hi, ${s.session?.name.split(' ').first ?? ''} 👋', style: display(28)),
            ])),
            Press(
              onTap: () => go(context, const NotificationsScreen()),
              child: Container(
                padding: const EdgeInsets.all(11), decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: softShadow(.12)),
                child: Badge(isLabelVisible: s.unread > 0, label: Text('${s.unread}'), backgroundColor: C.petal, child: const Icon(Icons.notifications_none_rounded)),
              ),
            ),
          ]).rise(0),
          const SizedBox(height: 16),
          Aurora(
            padding: const EdgeInsets.all(22),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Pill(isOpen ? 'Store open' : 'Store closed', bg: Colors.white24, fg: Colors.white, icon: isOpen ? Icons.circle : Icons.nightlight_round),
                const Spacer(),
                if (owner)
                  Switch(value: isOpen, onChanged: (v) { s.settings.storeOpen = v; s.saveSettings(); }),
              ]),
              const SizedBox(height: 12),
              Text("TODAY'S REVENUE", style: body(11, w: FontWeight.w800, color: Colors.white70)),
              AnimatedNumber(revenue, prefix: '₹', style: display(46, color: Colors.white)),
              const SizedBox(height: 14),
              Row(children: [
                _hero('${todayOrders.length}', 'Orders today'), _hero('$pending', 'Awaiting'), _hero('$active', 'In progress'),
              ]),
            ]),
          ).rise(1),
          const SizedBox(height: 18),
          const SectionTitle('Quick actions'),
          Wrap(spacing: 10, runSpacing: 10, children: [
            if (owner || (me?.products ?? false)) _action(context, Icons.add_photo_alternate_rounded, 'Add product', () => go(context, const ProductForm())),
            if (owner || (me?.orders ?? false)) _action(context, Icons.receipt_long_rounded, 'Orders', () => shellTab.value = 1),
            if (owner || (me?.inventory ?? false)) _action(context, Icons.warehouse_rounded, 'Inventory', () => go(context, const InventoryScreen())),
            if (owner || (me?.prices ?? false)) _action(context, Icons.sell_rounded, 'Prices', () => go(context, const PricesScreen())),
          ]).rise(2),
          if (low.isNotEmpty) ...[
            const SizedBox(height: 8),
            SectionTitle('Low stock alerts', trailing: Pill('${low.length}', bg: C.petal.withOpacity(.15), fg: C.petal)),
            SizedBox(
              height: 108,
              child: ListView.separated(
                scrollDirection: Axis.horizontal, itemCount: low.length, separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (_, i) => Container(
                  width: 150, padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), border: Border.all(color: C.petal.withOpacity(.25))),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    PhotoThumb(low[i].image ?? '', size: 40, radius: 12, emoji: low[i].emoji),
                    const Spacer(),
                    Text(low[i].name, maxLines: 1, overflow: TextOverflow.ellipsis, style: body(13, w: FontWeight.w800)),
                    Text(low[i].out ? 'Out of stock' : '${qtyText(low[i].stock)} ${low[i].unit} left', style: body(12, w: FontWeight.w700, color: C.petal)),
                  ]),
                ).rise(i),
              ),
            ),
          ],
          const SizedBox(height: 8),
          SectionTitle('Recent orders', trailing: Press(onTap: () => shellTab.value = 1, child: Text('See all', style: body(13, w: FontWeight.w800, color: C.leaf600)))),
          if (recent.isEmpty) const EmptyState('📭', 'No orders yet')
          else for (var i = 0; i < recent.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: OrderCard(recent[i], canAct: owner || (me?.orders ?? false)).rise(i),
            ),
        ]),
      ),
    );
  }

  Widget _hero(String v, String l) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          AnimatedNumber(int.tryParse(v) ?? 0, style: display(26, color: Colors.white)),
          Text(l, style: body(11.5, color: Colors.white70)),
        ]),
      );

  Widget _action(BuildContext c, IconData i, String t, VoidCallback f) => Press(
        onTap: f,
        child: Container(
          width: (MediaQuery.of(c).size.width - 36 - 10) / 2, padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), boxShadow: softShadow(.12)),
          child: Row(children: [
            Container(padding: const EdgeInsets.all(9), decoration: BoxDecoration(color: C.leaf100, borderRadius: BorderRadius.circular(13)), child: Icon(i, color: C.leaf700, size: 20)),
            const SizedBox(width: 10), Expanded(child: Text(t, style: body(13.5, w: FontWeight.w800))),
          ]),
        ),
      );
}
