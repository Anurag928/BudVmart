import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';
import '../../widgets/notifications_screen.dart';
import '../../widgets/role_shell.dart';

class DeliveryShell extends StatelessWidget {
  const DeliveryShell({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    return RoleShell(tabs: [
      NavTab('Dashboard', Icons.dashboard_outlined, Icons.dashboard_rounded, () => const DeliveryDashboard(),
          badge: () => _mine(s).where((o) => o.active).length),
      NavTab('Active', Icons.navigation_outlined, Icons.navigation_rounded, () => const ActiveDelivery()),
      NavTab('History', Icons.history_rounded, Icons.history_toggle_off_rounded, () => const DeliveryHistory()),
      NavTab('Profile', Icons.person_outline_rounded, Icons.person_rounded, () => const DeliveryProfile()),
    ]);
  }
}

List<Order> _mine(AppState s) => s.orders.where((o) => o.partnerId == s.session?.id).toList();
bool _sameDay(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms), n = DateTime.now();
  return d.year == n.year && d.month == n.month && d.day == n.day;
}

// ============================================================ dashboard
class DeliveryDashboard extends StatelessWidget {
  const DeliveryDashboard({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final mine = _mine(s);
    final active = mine.where((o) => o.active).toList();
    final doneToday = mine.where((o) => o.status == OS.delivered && _sameDay(o.at(OS.delivered))).toList();
    final earn = doneToday.length * s.settings.partnerPayout;
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(18, 14, 18, 24), children: [
          Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Delivery partner', style: body(12.5, color: C.soft)), Text('Hi, ${s.session?.name.split(' ').first ?? ''} 🛵', style: display(28)),
            ])),
            Press(
              onTap: () => go(context, const NotificationsScreen()),
              child: Container(padding: const EdgeInsets.all(11), decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: softShadow(.12)),
                  child: Badge(isLabelVisible: s.unread > 0, label: Text('${s.unread}'), backgroundColor: C.petal, child: const Icon(Icons.notifications_none_rounded))),
            ),
          ]).rise(0),
          const SizedBox(height: 16),
          Aurora(
            padding: const EdgeInsets.all(22),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text("TODAY'S EARNINGS", style: body(11, w: FontWeight.w800, color: Colors.white70)),
              AnimatedNumber(earn, prefix: '₹', style: display(46, color: Colors.white)),
              const SizedBox(height: 12),
              Row(children: [
                _stat('${doneToday.length}', 'Delivered'), _stat('${active.length}', 'Assigned'), _stat('⭐ ${s.meP?.rating ?? '-'}', 'Rating'),
              ]),
            ]),
          ).rise(1),
          SectionTitle('Assigned to you', trailing: Pill('${active.length}', icon: Icons.two_wheeler_rounded)),
          if (active.isEmpty)
            const EmptyState('☕', 'No deliveries right now', hint: 'New assignments from the store will show up here.')
          else
            for (var i = 0; i < active.length; i++)
              Padding(padding: const EdgeInsets.only(bottom: 12), child: _deliveryCard(context, s, active[i], i)),
        ]),
      ),
    );
  }

  Widget _stat(String v, String l) => Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(v, style: display(24, color: Colors.white)), Text(l, style: body(11.5, color: Colors.white70)),
      ]));
}

Widget _deliveryCard(BuildContext context, AppState s, Order o, int i) {
  final ready = o.status == OS.packed;
  return Panel(
    onTap: () => shellTab.value = 1,
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Text('#${o.id}', style: body(15, w: FontWeight.w900)), const Spacer(), StatusChip(o.status)]),
      const SizedBox(height: 8),
      Row(children: [
        const Icon(Icons.location_on_rounded, size: 18, color: C.leaf600), const SizedBox(width: 6),
        Expanded(child: Text('${o.address.area} · ${o.address.distanceKm.toStringAsFixed(1)} km', style: body(13.5, w: FontWeight.w700))),
        Text(inr(o.total), style: body(15, w: FontWeight.w900, color: C.leaf800)),
      ]),
      const SizedBox(height: 6),
      Text(ready ? 'Ready for pickup at the store' : 'On the way to ${o.customerName}', style: body(12.5, color: C.soft)),
    ]),
  ).rise(i);
}

// ============================================================ active delivery
class ActiveDelivery extends StatelessWidget {
  const ActiveDelivery({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final list = _mine(s).where((o) => o.active).toList()
      ..sort((a, b) => (a.status == OS.out ? 0 : 1).compareTo(b.status == OS.out ? 0 : 1));
    return Scaffold(
      body: SafeArea(
        child: list.isEmpty
            ? const EmptyState('🛵', 'No active delivery', hint: 'When the store assigns you an order it appears here.')
            : ListView(padding: const EdgeInsets.fromLTRB(18, 18, 18, 24), children: [
                Text('Active delivery', style: display(32)).rise(0),
                const SizedBox(height: 14),
                for (var i = 0; i < list.length; i++) Padding(padding: const EdgeInsets.only(bottom: 16), child: _activeCard(context, s, list[i], i)),
              ]),
      ),
    );
  }

  Widget _activeCard(BuildContext context, AppState s, Order o, int i) {
    final out = o.status == OS.out;
    return Panel(
      padding: const EdgeInsets.all(18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: out ? const Color(0xFFDCEBFF) : C.leaf100, borderRadius: BorderRadius.circular(14)),
            child: Text(out ? '🛵' : '📦', style: const TextStyle(fontSize: 22)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('#${o.id}', style: body(16, w: FontWeight.w900)), Text(out ? 'Heading to customer' : 'Pick up from store', style: body(12.5, color: C.soft)),
          ])),
          StatusChip(o.status),
        ]),
        const Divider(height: 26),
        Text('CUSTOMER', style: body(10.5, w: FontWeight.w800, color: C.mute)),
        const SizedBox(height: 4),
        Text(o.customerName, style: body(16, w: FontWeight.w800)),
        Text(o.address.full, style: body(13.5, color: C.soft)),
        const SizedBox(height: 4),
        Row(children: [
          const Icon(Icons.route_rounded, size: 16, color: C.leaf600), const SizedBox(width: 6),
          Text('${o.address.distanceKm.toStringAsFixed(1)} km · ~${(o.address.distanceKm * 4 + 5).round()} min', style: body(13, w: FontWeight.w700, color: C.leaf700)),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: SoftButton('Call', icon: Icons.call_rounded, onTap: () => launchUrl(Uri.parse('tel:${o.customerPhone}')))),
          const SizedBox(width: 10),
          Expanded(child: SoftButton('Navigate', icon: Icons.navigation_rounded, onTap: () => launchUrl(Uri.parse('https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent('${o.address.full}')}'), mode: LaunchMode.externalApplication))),
        ]),
        const SizedBox(height: 14),
        Panel(
          color: o.payMethod == 'cod' ? C.marigold.withOpacity(.2) : C.leaf50, padding: const EdgeInsets.all(12),
          child: Row(children: [
            Icon(o.payMethod == 'cod' ? Icons.payments_rounded : Icons.verified_rounded, color: o.payMethod == 'cod' ? const Color(0xFF8A5A00) : C.leaf600),
            const SizedBox(width: 10),
            Expanded(child: Text(o.payMethod == 'cod' ? 'Collect ${inr(o.total)} in cash' : 'Already paid online · nothing to collect', style: body(13.5, w: FontWeight.w800))),
          ]),
        ),
        const SizedBox(height: 8),
        for (final it in o.items) Text('${it.emoji} ${it.name} · ${it.tier} × ${it.count}', style: body(12.5, color: C.soft)),
        const SizedBox(height: 16),
        if (!out)
          GButton('Picked up · start delivery', icon: Icons.play_arrow_rounded, onTap: () { s.setStatus(o.id, OS.out, by: s.session?.id); toast(context, 'Delivery started · customer notified'); })
        else
          GButton('Mark delivered', icon: Icons.check_circle_rounded, onTap: () async {
            final msg = o.payMethod == 'cod' ? 'Confirm you collected ${inr(o.total)} in cash.' : 'Confirm the order reached the customer.';
            if (await confirm(context, 'Mark #${o.id} delivered?', msg, yes: 'Delivered')) {
              s.setStatus(o.id, OS.delivered, by: s.session?.id);
              if (context.mounted) toast(context, 'Delivered · +${inr(s.settings.partnerPayout)} earned');
            }
          }),
      ]),
    ).rise(i);
  }
}

// ============================================================ history
class DeliveryHistory extends StatelessWidget {
  const DeliveryHistory({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final done = _mine(s).where((o) => o.status == OS.delivered).toList()..sort((a, b) => b.at(OS.delivered).compareTo(a.at(OS.delivered)));
    final earned = done.length * s.settings.partnerPayout;
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(18, 18, 18, 24), children: [
          Text('History', style: display(32)).rise(0),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(child: Panel(child: Column(children: [AnimatedNumber(done.length, style: display(28, color: C.leaf800)), Text('Deliveries', style: body(12, color: C.soft))]))),
            const SizedBox(width: 10),
            Expanded(child: Panel(child: Column(children: [AnimatedNumber(earned, prefix: '₹', style: display(28, color: C.leaf800)), Text('Total earned', style: body(12, color: C.soft))]))),
          ]).rise(1),
          const SizedBox(height: 14),
          if (done.isEmpty) const EmptyState('🧾', 'No deliveries yet')
          else for (var i = 0; i < done.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Panel(child: Row(children: [
                Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: C.leaf100, borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.check_rounded, color: C.leaf700)),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('#${done[i].id} · ${done[i].address.area}', style: body(14, w: FontWeight.w800)),
                  Text('${ago(done[i].at(OS.delivered))} · ${done[i].address.distanceKm.toStringAsFixed(1)} km', style: body(12, color: C.soft)),
                ])),
                Text('+${inr(s.settings.partnerPayout)}', style: body(14, w: FontWeight.w900, color: C.leaf700)),
              ])).rise(i),
            ),
        ]),
      ),
    );
  }
}

// ============================================================ profile
class DeliveryProfile extends StatelessWidget {
  const DeliveryProfile({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final p = s.meP;
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(18, 18, 18, 24), children: [
          Text('Profile', style: display(32)).rise(0),
          const SizedBox(height: 14),
          Aurora(
            child: Row(children: [
              CircleAvatar(radius: 32, backgroundColor: Colors.white24, child: const Text('🛵', style: TextStyle(fontSize: 30))),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p?.name ?? '', style: display(24, color: Colors.white)), Text('+91 ${p?.phone ?? ''}', style: body(12.5, color: Colors.white70)),
              ])),
            ]),
          ).rise(1),
          const SizedBox(height: 14),
          Panel(child: Column(children: [
            _row('Vehicle', p?.vehicle ?? '-'), _row('Rating', '⭐ ${p?.rating ?? '-'}'), _row('Status', (p?.active ?? false) ? 'Active' : 'Deactivated'),
          ])).rise(2),
          const SizedBox(height: 16),
          SoftButton('End shift & sign out', danger: true, icon: Icons.logout_rounded, onTap: () async {
            if (await confirm(context, 'End your shift?', 'You will stop receiving new assignments.', yes: 'Sign out')) s.signOut();
          }),
        ]),
      ),
    );
  }

  Widget _row(String a, String b) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(a, style: body(13.5, color: C.soft)), Text(b, style: body(14, w: FontWeight.w800))]),
      );
}
