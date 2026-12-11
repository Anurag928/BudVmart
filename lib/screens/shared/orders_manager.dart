import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';

/// Order desk used by Owner and Staff. Walks an order through
/// placed → confirmed → packed → (assign partner) → out for delivery → delivered.
class OrdersManager extends StatefulWidget {
  const OrdersManager({super.key});
  @override
  State<OrdersManager> createState() => _OrdersManagerState();
}

class _OrdersManagerState extends State<OrdersManager> {
  String filter = 'active';
  static const filters = [('active', 'Active'), (OS.placed, 'New'), (OS.confirmed, 'Confirmed'), (OS.packed, 'Packed'), (OS.out, 'On the way'), (OS.delivered, 'Delivered'), (OS.cancelled, 'Cancelled'), ('all', 'All')];

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final canAct = s.session?.role == 'owner' || (s.me?.orders ?? false);
    final list = s.orders.where((o) => filter == 'all' ? true : filter == 'active' ? o.active : o.status == filter).toList();
    int count(String f) => s.orders.where((o) => f == 'all' ? true : f == 'active' ? o.active : o.status == f).length;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
            child: Row(children: [Text('Orders', style: display(32)), const Spacer(), Pill('${s.orders.where((o) => o.active).length} active', icon: Icons.bolt_rounded)]),
          ),
          SizedBox(
            height: 46,
            child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4), children: [
              for (final f in filters)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Press(
                    onTap: () => setState(() => filter = f.$1),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200), padding: const EdgeInsets.symmetric(horizontal: 14), alignment: Alignment.center,
                      decoration: BoxDecoration(color: filter == f.$1 ? C.leaf600 : Colors.white, borderRadius: BorderRadius.circular(99), border: Border.all(color: C.leaf900.withOpacity(.08))),
                      child: Text('${f.$2} ${count(f.$1)}', style: body(12.5, w: FontWeight.w800, color: filter == f.$1 ? Colors.white : C.soft)),
                    ),
                  ),
                ),
            ]),
          ),
          Expanded(
            child: list.isEmpty
                ? const EmptyState('📭', 'No orders here', hint: 'New orders appear instantly.')
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(18, 10, 18, 24), itemCount: list.length, separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (_, i) => OrderCard(list[i], canAct: canAct).rise(i),
                  ),
          ),
        ]),
      ),
    );
  }
}

class OrderCard extends StatelessWidget {
  final Order o; final bool canAct;
  const OrderCard(this.o, {super.key, required this.canAct});

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    final partner = s.partners.where((p) => p.id == o.partnerId).firstOrNull;
    final by = s.session?.id;
    return Panel(
      onTap: () => showSheet(context, 'Order #${o.id}', (_) => OrderSheet(o.id)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text('#${o.id}', style: body(15.5, w: FontWeight.w900)), const SizedBox(width: 8),
          Pill(o.payMethod == 'cod' ? 'COD' : 'PAID', bg: o.payMethod == 'cod' ? C.marigold.withOpacity(.3) : C.leaf100, fg: o.payMethod == 'cod' ? const Color(0xFF8A5A00) : C.leaf800),
          const Spacer(), StatusChip(o.status),
        ]),
        const SizedBox(height: 8),
        Text('${o.customerName} · ${o.address.area}', style: body(13.5, w: FontWeight.w700)),
        Text('${o.itemCount} items · ${o.items.take(3).map((e) => e.name).join(', ')}${o.items.length > 3 ? '…' : ''}', style: body(12.5, color: C.soft), maxLines: 1, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 10),
        Row(children: [
          Text(inr(o.total), style: body(17, w: FontWeight.w900, color: C.leaf800)), const SizedBox(width: 10),
          Text(ago(o.createdAt), style: body(12, color: C.mute)), const Spacer(),
          if (partner != null) Pill(partner.name.split(' ').first, icon: Icons.two_wheeler_rounded),
        ]),
        if (canAct && o.active) ...[
          const SizedBox(height: 12),
          Row(children: [
            if (o.status == OS.placed) Expanded(child: GButton('Confirm order', icon: Icons.check_rounded, onTap: () => s.setStatus(o.id, OS.confirmed, by: by))),
            if (o.status == OS.confirmed) Expanded(child: GButton('Mark packed', icon: Icons.inventory_2_rounded, onTap: () => s.setStatus(o.id, OS.packed, by: by))),
            if (o.status == OS.packed)
              Expanded(child: GButton(partner == null ? 'Assign delivery partner' : 'Reassign partner', icon: Icons.two_wheeler_rounded,
                  gradient: partner == null ? C.brand : const LinearGradient(colors: [C.leaf700, C.leaf800]), onTap: () => pickPartner(context, o.id))),
            if (o.status == OS.out) Expanded(child: Text('🛵 With ${partner?.name ?? 'partner'} · delivered once the rider confirms', style: body(12.5, color: C.soft))),
            if (o.status == OS.placed || o.status == OS.confirmed) ...[
              const SizedBox(width: 8),
              SizedBox(width: 52, child: SoftButton('', danger: true, icon: Icons.close_rounded, onTap: () async {
                if (await confirm(context, 'Cancel order #${o.id}?', 'Stock is returned and the customer is notified.', yes: 'Cancel order', danger: true)) s.setStatus(o.id, OS.cancelled, by: by);
              })),
            ],
          ]),
        ],
      ]),
    );
  }
}

void pickPartner(BuildContext context, String orderId) {
  final s = context.read<AppState>();
  showSheet(context, 'Assign delivery partner', (ctx) {
    final active = s.partners.where((p) => p.active).toList();
    if (active.isEmpty) return const EmptyState('🛵', 'No active partners', hint: 'Add one in Delivery Settings.');
    return Column(children: [
      for (final p in active)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Panel(
            onTap: () { s.assignPartner(orderId, p.id); Navigator.pop(ctx); toast(context, 'Assigned to ${p.name}'); },
            child: Row(children: [
              const Text('🛵', style: TextStyle(fontSize: 28)), const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.name, style: body(15, w: FontWeight.w800)),
                Text('${p.vehicle} · ⭐ ${p.rating} · ${s.orders.where((o) => o.partnerId == p.id && o.active).length} active', style: body(12, color: C.soft)),
              ])),
              const Icon(Icons.chevron_right_rounded, color: C.mute),
            ]),
          ),
        ),
    ]);
  });
}

class OrderSheet extends StatelessWidget {
  final String id;
  const OrderSheet(this.id, {super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final o = s.orders.where((x) => x.id == id).firstOrNull;
    if (o == null) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [StatusChip(o.status), const SizedBox(width: 8), Text(o.slot, style: body(12.5, color: C.soft))]),
      const SizedBox(height: 14),
      Panel(child: Column(children: [
        for (final it in o.items)
          Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(children: [
            Text(it.emoji, style: const TextStyle(fontSize: 22)), const SizedBox(width: 10),
            Expanded(child: Text('${it.name} · ${it.tier} × ${it.count}', style: body(13.5, w: FontWeight.w600))),
            Text(inr(it.price * it.count), style: body(13.5, w: FontWeight.w800)),
          ])),
        const Divider(height: 20),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('Total', style: body(15, w: FontWeight.w800)), Text(inr(o.total), style: body(16, w: FontWeight.w900, color: C.leaf800))]),
      ])),
      const SizedBox(height: 12),
      Panel(child: Row(children: [
        const Icon(Icons.person_pin_circle_rounded, color: C.leaf600), const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(o.customerName, style: body(14, w: FontWeight.w800)), Text(o.address.full, style: body(12.5, color: C.soft)),
          Text('${o.address.distanceKm.toStringAsFixed(1)} km · ${o.payMethod == 'cod' ? 'Collect ${inr(o.total)}' : 'Paid online'}', style: body(12, color: C.mute)),
        ])),
        Press(onTap: () => launchUrl(Uri.parse('tel:${o.customerPhone}')), child: Container(padding: const EdgeInsets.all(11), decoration: const BoxDecoration(gradient: C.brand, shape: BoxShape.circle), child: const Icon(Icons.call_rounded, color: Colors.white, size: 19))),
      ])),
      const SizedBox(height: 12),
      Text('TIMELINE', style: body(11, w: FontWeight.w800, color: C.soft)),
      const SizedBox(height: 6),
      for (final t in o.timeline) Text('${OS.labels[t.status]}  ·  ${clock(t.at)}', style: body(13, color: C.soft)),
    ]);
  }
}
