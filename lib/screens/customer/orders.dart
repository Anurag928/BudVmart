import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';
import '../../widgets/role_shell.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});
  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  bool active = true;
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final list = s.myOrders.where((o) => o.active == active).toList();
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('My orders', style: display(32)),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(4), decoration: BoxDecoration(color: C.leaf100, borderRadius: BorderRadius.circular(18)),
                child: Row(children: [
                  for (final x in [(true, 'Active'), (false, 'Past')])
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => active = x.$1),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 250), padding: const EdgeInsets.symmetric(vertical: 11), alignment: Alignment.center,
                          decoration: BoxDecoration(color: active == x.$1 ? Colors.white : Colors.transparent, borderRadius: BorderRadius.circular(14),
                              boxShadow: active == x.$1 ? softShadow(.15) : null),
                          child: Text(x.$2, style: body(13.5, w: FontWeight.w800, color: active == x.$1 ? C.leaf800 : C.soft)),
                        ),
                      ),
                    ),
                ]),
              ),
            ]),
          ),
          Expanded(
            child: list.isEmpty
                ? EmptyState('', active ? 'No active orders' : 'No past orders yet', image: 'assets/img/cat_fruits.jpg',
                    hint: 'Orders you place will show up here.', action: active ? GButton('Shop now', expand: false, onTap: () => shellTab.value = 0) : null)
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 24), itemCount: list.length, separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (_, i) => _tile(context, list[i]).rise(i),
                  ),
          ),
        ]),
      ),
    );
  }

  Widget _tile(BuildContext context, Order o) => Panel(
        onTap: () => go(context, OrderDetailScreen(o.id)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text('#${o.id}', style: body(15, w: FontWeight.w900)), const Spacer(), StatusChip(o.status),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            for (final it in o.items.take(5)) Padding(padding: const EdgeInsets.only(right: 6), child: PhotoThumb(context.read<AppState>().imageOf(it), size: 42, radius: 13, emoji: it.emoji)),
            if (o.items.length > 5) Text('+${o.items.length - 5}', style: body(12, color: C.soft)),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Text('${o.itemCount} items · ${ago(o.createdAt)}', style: body(12.5, color: C.soft)), const Spacer(),
            Text(inr(o.total), style: body(16, w: FontWeight.w900, color: C.leaf800)),
          ]),
        ]),
      );
}

class OrderDetailScreen extends StatelessWidget {
  final String id;
  const OrderDetailScreen(this.id, {super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final o = s.orders.where((x) => x.id == id).firstOrNull;
    if (o == null) return Scaffold(appBar: AppBar(), body: const EmptyState('🕵️', 'Order not found'));
    final partner = s.partners.where((p) => p.id == o.partnerId).firstOrNull;
    final cancelled = o.status == OS.cancelled;
    final stage = OS.flow.indexOf(o.status);
    return Scaffold(
      appBar: AppBar(title: Text('Order #${o.id}')),
      body: ListView(padding: const EdgeInsets.fromLTRB(18, 4, 18, 30), children: [
        Aurora(
          colors: cancelled ? const [Color(0xFF7A2A3A), C.petal] : const [C.leaf900, C.leaf600],
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(cancelled ? 'Order cancelled' : OS.labels[o.status]!, style: display(28, color: Colors.white)),
                const SizedBox(height: 4),
                Text(cancelled ? 'Refunds (if any) are processed in 3–5 days.' : o.status == OS.delivered ? 'Enjoy your fresh picks!' : 'Arriving · ${o.slot}', style: body(13, color: Colors.white70)),
              ]),
            ),
            if (o.items.isNotEmpty) PhotoThumb(s.imageOf(o.items.first), size: 68, radius: 22, emoji: o.items.first.emoji),
          ]),
        ).animate().fadeIn().slideY(begin: .1),
        const SizedBox(height: 18),
        if (!cancelled) Panel(child: Column(children: [for (var i = 0; i < OS.flow.length; i++) _step(o, i, stage)])).rise(1),
        if (partner != null && o.status != OS.delivered && !cancelled) ...[
          const SizedBox(height: 12),
          Panel(
            child: Row(children: [
              ClipOval(child: SizedBox(width: 48, height: 48, child: AppImage('assets/img/delivery.jpg'))),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(partner.name, style: body(15, w: FontWeight.w800)), Text('${partner.vehicle} · ⭐ ${partner.rating}', style: body(12, color: C.soft)),
              ])),
              Press(
                onTap: () => launchUrl(Uri.parse('tel:${partner.phone}')),
                child: Container(padding: const EdgeInsets.all(12), decoration: const BoxDecoration(gradient: C.brand, shape: BoxShape.circle), child: const Icon(Icons.call_rounded, color: Colors.white, size: 20)),
              ),
            ]),
          ).rise(2),
        ],
        if (o.status == OS.out) ...[
          const SizedBox(height: 12),
          _liveCard(s, o),
        ],
        const SectionTitle('Items'),
        Panel(
          child: Column(children: [
            for (final it in o.items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(children: [
                  PhotoThumb(s.imageOf(it), size: 48, radius: 14, emoji: it.emoji), const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(it.name, style: body(14, w: FontWeight.w800)), Text('${it.tier} × ${it.count}', style: body(12, color: C.soft)),
                  ])),
                  Text(inr(it.price * it.count), style: body(14, w: FontWeight.w800)),
                ]),
              ),
            const Divider(height: 22),
            _r('Subtotal', inr(o.subtotal)), _r('Delivery', o.deliveryFee == 0 ? 'FREE' : inr(o.deliveryFee)),
            _r('Total', inr(o.total), bold: true),
            _r('Payment', '${o.payMethod == 'cod' ? 'Cash on delivery' : 'Online'} · ${o.payStatus}'),
          ]),
        ).rise(3),
        const SectionTitle('Delivery address'),
        Panel(child: Row(children: [
          const Icon(Icons.location_on_rounded, color: C.leaf600), const SizedBox(width: 10),
          Expanded(child: Text('${o.address.label} · ${o.address.full}', style: body(13.5))),
        ])),
        const SizedBox(height: 18),
        if (o.status == OS.placed || o.status == OS.confirmed)
          SoftButton('Cancel order', danger: true, icon: Icons.close_rounded, onTap: () async {
            if (await confirm(context, 'Cancel this order?', 'Items return to stock and you will not be charged for COD.', yes: 'Yes, cancel', danger: true)) {
              s.setStatus(o.id, OS.cancelled);
            }
          }),
        if (o.status == OS.delivered || cancelled)
          GButton('Order again', icon: Icons.replay_rounded, onTap: () {
            for (final it in o.items) { s.addToCart(it.productId, it.tier, it.count); }
            Navigator.of(context).popUntil((r) => r.isFirst);
            shellTab.value = 3;
          }),
      ]),
    );
  }

  Widget _liveCard(AppState s, Order o) {
    final has = o.riderLat != null && o.riderLng != null;
    final km = s.kmBetween(o.riderLat, o.riderLng, o.address.lat, o.address.lng);
    return Panel(
      color: C.leaf50,
      child: Row(children: [
        const Icon(Icons.my_location_rounded, color: C.leaf600), const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Live tracking', style: body(14.5, w: FontWeight.w800)),
          Text(has ? 'Rider seen ${ago(o.riderAt)}${km == null ? '' : ' · ${km.toStringAsFixed(1)} km away'}' : 'Waiting for the rider\'s location…', style: body(12.5, color: C.soft)),
        ])),
        if (has) Press(
          onTap: () => launchUrl(Uri.parse('https://www.google.com/maps/search/?api=1&query=${o.riderLat},${o.riderLng}'), mode: LaunchMode.externalApplication),
          child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9), decoration: BoxDecoration(gradient: C.brand, borderRadius: BorderRadius.circular(14)), child: Text('Map', style: body(12.5, w: FontWeight.w800, color: Colors.white))),
        ),
      ]),
    ).rise(2);
  }

  Widget _r(String a, String b, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(a, style: bold ? body(15, w: FontWeight.w800) : body(13, color: C.soft)),
          Text(b, style: bold ? body(16, w: FontWeight.w900, color: C.leaf800) : body(13, w: FontWeight.w700)),
        ]),
      );

  Widget _step(Order o, int i, int stage) {
    final done = i <= stage;
    final current = i == stage && o.status != OS.delivered;
    final at = o.at(OS.flow[i]);
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          width: 34,
          child: Column(children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 400),
              width: 26, height: 26,
              decoration: BoxDecoration(shape: BoxShape.circle, color: done ? C.leaf600 : C.leaf100, border: current ? Border.all(color: C.leaf300, width: 4) : null),
              child: Icon(done ? Icons.check_rounded : Icons.circle, size: done ? 16 : 6, color: done ? Colors.white : C.leaf300),
            ),
            if (i < OS.flow.length - 1) Expanded(child: Container(width: 3, margin: const EdgeInsets.symmetric(vertical: 3), decoration: BoxDecoration(color: i < stage ? C.leaf500 : C.leaf100, borderRadius: BorderRadius.circular(9)))),
          ]),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(OS.labels[OS.flow[i]]!, style: body(14.5, w: done ? FontWeight.w800 : FontWeight.w600, color: done ? C.ink : C.mute)),
              if (at > 0) Text(clock(at), style: body(12, color: C.soft)),
            ]),
          ),
        ),
      ]),
    ).animate(delay: (80 * i).ms).fadeIn().slideX(begin: -.08);
  }
}
