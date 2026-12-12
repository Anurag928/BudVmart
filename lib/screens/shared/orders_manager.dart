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
                ? const EmptyState('', 'No orders here', image: 'assets/img/cat_vegetables.jpg', hint: 'New orders appear instantly.')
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
            if (o.status == OS.confirmed) Expanded(child: GButton('Pack order', icon: Icons.checklist_rounded, onTap: () => showPackChecklist(context, o))),
            if (o.status == OS.packed)
              Expanded(child: Row(children: [
                Container(width: 10, height: 10, decoration: BoxDecoration(color: partner == null ? C.marigoldDeep : C.leaf500, shape: BoxShape.circle)),
                const SizedBox(width: 8),
                Expanded(child: Text(
                  partner == null
                      ? 'Request sent to riders${o.declinedBy.isEmpty ? '' : ' · ${o.declinedBy.length} declined'}. Waiting for one to accept…'
                      : '${partner.name} accepted · waiting for pickup',
                  style: body(12.5, w: FontWeight.w700, color: C.soft),
                )),
                if (partner == null) ...[
                  const SizedBox(width: 8),
                  SizedBox(width: 96, child: SoftButton('Assign', icon: Icons.two_wheeler_rounded, onTap: () => pickPartner(context, o.id))),
                ],
              ])),
            if (o.status == OS.out) Expanded(child: Text('On the way with ${partner?.name ?? 'rider'} · delivered once the rider confirms', style: body(12.5, color: C.soft))),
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
  showSheet(context, 'Assign a rider manually', (ctx) {
    final active = s.partners.where((p) => p.active && p.status == 'approved').toList();
    if (active.isEmpty) return const EmptyState('', 'No active partners', image: 'assets/img/delivery.jpg', hint: 'Add one in Delivery Settings.');
    return Column(children: [
      for (final p in active)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Panel(
            onTap: () { s.assignPartner(orderId, p.id); Navigator.pop(ctx); toast(context, 'Assigned to ${p.name}'); },
            child: Row(children: [
              ClipOval(child: SizedBox(width: 44, height: 44, child: AppImage('assets/img/delivery.jpg'))), const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.name, style: body(15, w: FontWeight.w800)),
                Text('${p.vehicle} · ⭐ ${p.rating.toStringAsFixed(1)} · ${s.orders.where((o) => o.partnerId == p.id && o.active).length} active', style: body(12, color: C.soft)),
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
            PhotoThumb(s.imageOf(it), size: 36, radius: 11, emoji: it.emoji), const SizedBox(width: 10),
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
        Press(onTap: () => launchUrl(Uri.parse('tel:${o.contact.isNotEmpty ? o.contact : o.customerPhone}')), child: Container(padding: const EdgeInsets.all(11), decoration: const BoxDecoration(gradient: C.brand, shape: BoxShape.circle), child: const Icon(Icons.call_rounded, color: Colors.white, size: 19))),
      ])),
      const SizedBox(height: 12),
      _RiderStatus(o),
      const SizedBox(height: 12),
      Text('TIMELINE', style: body(11, w: FontWeight.w800, color: C.soft)),
      const SizedBox(height: 6),
      for (final t in o.timeline) Text('${OS.labels[t.status]}  ·  ${clock(t.at)}', style: body(13, color: C.soft)),
    ]);
  }
}

/// Delivery status for the store: who has it, who declined, and where the rider is right now.
class _RiderStatus extends StatelessWidget {
  final Order o;
  const _RiderStatus(this.o);
  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    final p = s.partner(o.partnerId);
    final declined = o.declinedBy.map((id) => s.partner(id)?.name ?? id).toList();
    final hasPos = o.riderLat != null && o.riderLng != null;
    final km = s.kmBetween(o.riderLat, o.riderLng, o.address.lat, o.address.lng);
    String line;
    if (o.status == OS.delivered) {
      line = p == null ? 'Delivered' : 'Delivered by ${p.name}';
    } else if (o.status == OS.cancelled) {
      line = 'Order cancelled';
    } else if (p != null) {
      line = o.status == OS.out ? '${p.name} is on the way' : '${p.name} accepted · pickup pending';
    } else if (o.status == OS.packed) {
      line = 'Waiting for a rider to accept';
    } else {
      line = 'A rider is requested once the order is packed';
    }
    return Panel(
      color: C.leaf50,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          ClipOval(child: SizedBox(width: 38, height: 38, child: AppImage('assets/img/delivery.jpg'))), const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('DELIVERY', style: body(10.5, w: FontWeight.w800, color: C.soft)),
            Text(line, style: body(14, w: FontWeight.w800)),
          ])),
          if (p != null) Press(onTap: () => launchUrl(Uri.parse('tel:${p.phone}')), child: Container(padding: const EdgeInsets.all(10), decoration: const BoxDecoration(gradient: C.brand, shape: BoxShape.circle), child: const Icon(Icons.call_rounded, color: Colors.white, size: 18))),
        ]),
        if (declined.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text('Declined by: ${declined.join(', ')}', style: body(12, color: C.petal, w: FontWeight.w700)),
        ],
        if (o.status == OS.out) ...[
          const SizedBox(height: 10),
          if (hasPos) Row(children: [
            const Icon(Icons.my_location_rounded, size: 16, color: C.leaf600), const SizedBox(width: 6),
            Expanded(child: Text('Live location ${ago(o.riderAt)}${km == null ? '' : ' · ${km.toStringAsFixed(1)} km from customer'}', style: body(12.5, w: FontWeight.w700, color: C.leaf700))),
            Press(
              onTap: () => launchUrl(Uri.parse('https://www.google.com/maps/search/?api=1&query=${o.riderLat},${o.riderLng}'), mode: LaunchMode.externalApplication),
              child: Text('View map', style: body(12.5, w: FontWeight.w800, color: C.sky)),
            ),
          ]) else Text('Waiting for the rider\'s location…', style: body(12.5, color: C.soft)),
        ],
      ]),
    );
  }
}


/// Ticks kept while the app is open, so closing the sheet half-way does not lose progress.
final Map<String, Set<int>> _packed = {};

Future<void> showPackChecklist(BuildContext context, Order o) => showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (_) => _PackChecklist(o),
    );

class _PackChecklist extends StatefulWidget {
  final Order o;
  const _PackChecklist(this.o);
  @override
  State<_PackChecklist> createState() => _PackChecklistState();
}

class _PackChecklistState extends State<_PackChecklist> {
  Set<int> get done => _packed.putIfAbsent(widget.o.id, () => {});

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    final o = widget.o;
    final all = done.length == o.items.length;
    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * .85),
      padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + MediaQuery.of(context).padding.bottom),
      decoration: const BoxDecoration(color: C.cream, borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Center(child: Container(width: 44, height: 5, decoration: BoxDecoration(color: C.leaf900.withOpacity(.15), borderRadius: BorderRadius.circular(9)))),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: Text('Pack #${o.id}', style: display(24))),
          Pill('${done.length}/${o.items.length}', icon: Icons.checklist_rounded),
        ]),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(9),
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: o.items.isEmpty ? 1 : done.length / o.items.length), duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic,
            builder: (_, v, __) => LinearProgressIndicator(value: v, minHeight: 8, backgroundColor: C.leaf100, color: C.leaf600),
          ),
        ),
        const SizedBox(height: 12),
        Flexible(
          child: ListView(shrinkWrap: true, children: [
            for (var i = 0; i < o.items.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Panel(
                  padding: const EdgeInsets.all(10),
                  color: done.contains(i) ? C.leaf50 : Colors.white,
                  onTap: () => setState(() => done.contains(i) ? done.remove(i) : done.add(i)),
                  child: Row(children: [
                    PhotoThumb(s.imageOf(o.items[i]), size: 46, radius: 13, emoji: o.items[i].emoji), const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(o.items[i].name, style: body(14.5, w: FontWeight.w800).copyWith(decoration: done.contains(i) ? TextDecoration.lineThrough : null)),
                      Text('${o.items[i].tier} × ${o.items[i].count}', style: body(13, w: FontWeight.w700, color: C.leaf700)),
                    ])),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                      child: Icon(done.contains(i) ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                          key: ValueKey(done.contains(i)), color: done.contains(i) ? C.leaf600 : C.mute, size: 28),
                    ),
                  ]),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 8),
        GButton(all ? 'Packed · request a rider' : 'Tick every item to finish', icon: Icons.inventory_2_rounded, onTap: !all ? null : () {
          s.setStatus(o.id, OS.packed, by: s.session?.id);
          _packed.remove(o.id);
          Navigator.pop(context);
          toast(context, 'Delivery request sent to all riders');
        }),
      ]),
    );
  }
}
