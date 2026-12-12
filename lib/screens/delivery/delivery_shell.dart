import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart' show Position;
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../models/models.dart';
import '../../services/location_service.dart';
import '../../widgets/common.dart';
import '../../widgets/live_map.dart';
import '../../widgets/notifications_screen.dart';
import '../../widgets/role_shell.dart';

class DeliveryShell extends StatelessWidget {
  const DeliveryShell({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    return _TrackerHost(child: RoleShell(tabs: [
      NavTab('Dashboard', Icons.dashboard_outlined, Icons.dashboard_rounded, () => const DeliveryDashboard(),
          badge: () => s.requestsFor(s.session?.id ?? '').length + _mine(s).where((o) => o.active).length),
      NavTab('Active', Icons.navigation_outlined, Icons.navigation_rounded, () => const ActiveDelivery()),
      NavTab('History', Icons.history_rounded, Icons.history_toggle_off_rounded, () => const DeliveryHistory()),
      NavTab('Profile', Icons.person_outline_rounded, Icons.person_rounded, () => const DeliveryProfile()),
    ]));
  }
}

/// While the rider has an order out for delivery, streams the phone's GPS position into the order
/// so the store (and the customer) can see where the rider is. Stops by itself after delivery.
class _TrackerHost extends StatefulWidget {
  final Widget child;
  const _TrackerHost({required this.child});
  @override
  State<_TrackerHost> createState() => _TrackerHostState();
}

class _TrackerHostState extends State<_TrackerHost> {
  StreamSubscription<Position>? sub;
  bool starting = false;
  late AppState st;

  @override
  void dispose() { sub?.cancel(); super.dispose(); }

  Future<void> _sync() async {
    final out = _mine(st).where((o) => o.status == OS.out).toList();
    if (out.isEmpty) { await sub?.cancel(); sub = null; return; }
    if (sub != null || starting) return;
    starting = true;
    final err = await LocationService.ensure();
    starting = false;
    if (err != null || !mounted) return;
    final first = await LocationService.current();
    if (first != null) _push(first);
    sub = LocationService.stream().listen(_push);
  }

  void _push(Position p) {
    for (final o in _mine(st).where((o) => o.status == OS.out)) { st.updateRiderLocation(o.id, p.latitude, p.longitude); }
  }

  @override
  Widget build(BuildContext context) {
    st = context.watch<AppState>();
    WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) _sync(); });
    return widget.child;
  }
}

/// Explains why location is needed, then asks for the permission. Returns true when granted.
Future<bool> askLocation(BuildContext context) async {
  final err = await LocationService.ensure();
  if (err == null) return true;
  if (!context.mounted) return false;
  toast(context, err, error: true);
  if (err.contains('blocked')) await LocationService.openSettings();
  return false;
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
    final requests = s.requestsFor(s.session?.id ?? '');
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(18, 14, 18, 24), children: [
          Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Delivery partner', style: body(12.5, color: C.soft)), Text('Hi, ${s.session?.name.split(' ').first ?? ''}', style: display(28)),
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
                _stat('${doneToday.length}', 'Delivered'), _stat('${active.length}', 'Assigned'), _stat('⭐ ${s.meP?.rating.toStringAsFixed(1) ?? '-'}', 'Rating'),
              ]),
            ]),
          ).rise(1),
          if (requests.isNotEmpty) ...[
            SectionTitle('New delivery requests', trailing: Pill('${requests.length}', bg: C.petal.withOpacity(.14), fg: C.petal, icon: Icons.notifications_active_rounded)),
            for (var i = 0; i < requests.length; i++) Padding(padding: const EdgeInsets.only(bottom: 14), child: RequestCard(requests[i], i)),
          ],
          SectionTitle('Assigned to you', trailing: Pill('${active.length}', icon: Icons.two_wheeler_rounded)),
          if (active.isEmpty)
            EmptyState('', 'No deliveries right now', image: 'assets/img/delivery.jpg', hint: requests.isEmpty ? 'When the store packs an order, a request pops up here and you can accept or decline.' : 'Accept a request above to start.')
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

// ============================================================ delivery request (accept / decline)
class RequestCard extends StatefulWidget {
  final Order o; final int index;
  const RequestCard(this.o, this.index, {super.key});
  @override
  State<RequestCard> createState() => _RequestCardState();
}

class _RequestCardState extends State<RequestCard> {
  bool busy = false;

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    final o = widget.o;
    final pid = s.session?.id ?? '';
    final eta = (o.address.distanceKm * 4 + 5).round();
    return Panel(
      padding: EdgeInsets.zero,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // photo strip of the items to be picked up
        SizedBox(
          height: 96,
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            child: Row(children: [
              for (final it in o.items.take(4)) Expanded(child: SizedBox.expand(child: AppImage(s.imageOf(it)))),
            ]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text('#${o.id}', style: body(16, w: FontWeight.w900)), const SizedBox(width: 8),
              Pill('Earn ${inr(s.settings.partnerPayout)}', bg: C.leaf100, fg: C.leaf800, icon: Icons.payments_rounded),
              const Spacer(), Text(ago(o.at(OS.packed)), style: body(12, color: C.mute)),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              const Icon(Icons.location_on_rounded, size: 18, color: C.leaf600), const SizedBox(width: 6),
              Expanded(child: Text('${o.address.area} · ${o.address.distanceKm.toStringAsFixed(1)} km · ~$eta min', style: body(14, w: FontWeight.w800))),
            ]),
            const SizedBox(height: 8),
            Text('${o.itemCount} items · ${o.items.map((e) => '${e.name} × ${e.count}').join(', ')}', style: body(12.5, color: C.soft), maxLines: 3, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: Text(o.payMethod == 'cod' ? 'Collect ${inr(o.total)} cash' : 'Paid online · nothing to collect', style: body(13, w: FontWeight.w800, color: o.payMethod == 'cod' ? const Color(0xFF8A5A00) : C.leaf700))),
              Text(o.slot, style: body(12, color: C.soft)),
            ]),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(child: SoftButton('Decline', danger: true, icon: Icons.close_rounded, onTap: busy ? null : () async {
                if (await confirm(context, 'Decline #${o.id}?', 'It goes to other riders. The store is told you declined.', yes: 'Decline', danger: true)) {
                  s.declineDelivery(o.id, pid);
                }
              })),
              const SizedBox(width: 10),
              Expanded(flex: 2, child: GButton('Accept delivery', icon: Icons.check_rounded, loading: busy, onTap: () async {
                setState(() => busy = true);
                // Ask for location up front so the store and customer can follow the delivery.
                await askLocation(context);
                final ok = s.acceptDelivery(o.id, pid);
                if (!mounted) return;
                setState(() => busy = false);
                if (ok) { toast(context, 'Accepted · open the Active tab'); shellTab.value = 1; }
                else { toast(context, 'Another rider already took this order', error: true); }
              })),
            ]),
          ]),
        ),
      ]),
    ).rise(widget.index);
  }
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
            ? const EmptyState('', 'No active delivery', image: 'assets/img/delivery.jpg', hint: 'Accept a request from the Dashboard and it will show up here.')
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
          ClipRRect(borderRadius: BorderRadius.circular(14), child: SizedBox(width: 48, height: 48, child: AppImage(out ? 'assets/img/delivery.jpg' : (o.items.isEmpty ? '' : s.imageOf(o.items.first))))),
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
        if (o.address.lat != null && o.address.lng != null) ...[
          LiveMap(
            height: 200,
            home: LatLng(o.address.lat!, o.address.lng!),
            rider: o.riderLat == null || o.riderLng == null ? null : LatLng(o.riderLat!, o.riderLng!),
            store: out || s.settings.storeLat == null || s.settings.storeLng == null ? null : LatLng(s.settings.storeLat!, s.settings.storeLng!),
          ),
          const SizedBox(height: 14),
        ],
        Row(children: [
          Expanded(child: SoftButton('Call', icon: Icons.call_rounded, onTap: () => launchUrl(Uri.parse('tel:${o.contact.isNotEmpty ? o.contact : o.customerPhone}')))),
          const SizedBox(width: 10),
          Expanded(child: SoftButton('Navigate', icon: Icons.navigation_rounded, onTap: () => launchUrl(
              Uri.parse(o.address.lat != null && o.address.lng != null
                  ? 'https://www.google.com/maps/dir/?api=1&destination=${o.address.lat},${o.address.lng}'
                  : 'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(o.address.full)}'),
              mode: LaunchMode.externalApplication))),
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
        for (final it in o.items) Padding(padding: const EdgeInsets.only(top: 6), child: Row(children: [
          PhotoThumb(s.imageOf(it), size: 30, radius: 9, emoji: it.emoji), const SizedBox(width: 10),
          Expanded(child: Text('${it.name} · ${it.tier} × ${it.count}', style: body(12.5, color: C.soft))),
        ])),
        const SizedBox(height: 16),
        if (!out)
          GButton('Picked up · start delivery', icon: Icons.play_arrow_rounded, onTap: () async {
            final ok = await askLocation(context);   // live tracking while on the way
            s.setStatus(o.id, OS.out, by: s.session?.id);
            if (context.mounted) toast(context, ok ? 'Delivery started · sharing live location' : 'Delivery started · location sharing is off');
          })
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
          _Earnings(done, s.settings.partnerPayout).rise(1),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: Panel(child: Column(children: [AnimatedNumber(done.length, style: display(28, color: C.leaf800)), Text('Deliveries', style: body(12, color: C.soft))]))),
            const SizedBox(width: 10),
            Expanded(child: Panel(child: Column(children: [AnimatedNumber(earned, prefix: '₹', style: display(28, color: C.leaf800)), Text('Total earned', style: body(12, color: C.soft))]))),
          ]).rise(1),
          const SizedBox(height: 14),
          if (done.isEmpty) const EmptyState('', 'No deliveries yet', image: 'assets/img/delivery.jpg')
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
              ClipOval(child: SizedBox(width: 64, height: 64, child: AppImage('assets/img/delivery.jpg'))),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p?.name ?? '', style: display(24, color: Colors.white)), Text('+91 ${p?.phone ?? ''}', style: body(12.5, color: Colors.white70)),
              ])),
            ]),
          ).rise(1),
          const SizedBox(height: 14),
          Panel(child: Column(children: [
            _row('Vehicle', p?.vehicle ?? '-'), _row('Rating', '⭐ ${p?.rating.toStringAsFixed(1) ?? '-'}'), _row('Status', (p?.active ?? false) ? 'Active' : 'Deactivated'),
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


/// Today / this week / this month earnings with a 7-day bar chart.
class _Earnings extends StatelessWidget {
  final List<Order> done; final int pay;
  const _Earnings(this.done, this.pay);
  static const days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    DateTime at(Order o) => DateTime.fromMillisecondsSinceEpoch(o.at(OS.delivered));
    int since(DateTime d) => done.where((o) => !at(o).isBefore(d)).length * pay;
    final week = [for (var i = 6; i >= 0; i--) today.subtract(Duration(days: i))];
    final per = [for (final d in week) done.where((o) { final t = at(o); return t.year == d.year && t.month == d.month && t.day == d.day; }).length * pay];
    final top = per.fold(1, (a, b) => b > a ? b : a);
    Widget stat(String label, int v) => Expanded(child: Column(children: [
          AnimatedNumber(v, prefix: '₹', style: display(22, color: Colors.white)),
          Text(label, style: body(11.5, color: Colors.white70)),
        ]));
    return Aurora(
      colors: const [C.leaf900, C.leaf600],
      child: Column(children: [
        Row(children: [
          stat('Today', since(today)),
          stat('This week', since(today.subtract(Duration(days: today.weekday - 1)))),
          stat('This month', since(DateTime(now.year, now.month))),
        ]),
        const SizedBox(height: 16),
        SizedBox(
          height: 90,
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            for (var i = 0; i < 7; i++)
              Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: per[i] / top), duration: Duration(milliseconds: 600 + i * 70), curve: Curves.easeOutCubic,
                  builder: (_, v, __) => Container(
                    height: 60 * v + 3, margin: const EdgeInsets.symmetric(horizontal: 7),
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(7), color: i == 6 ? C.marigold : Colors.white.withOpacity(.35)),
                  ),
                ),
                const SizedBox(height: 6),
                Text(days[week[i].weekday - 1], style: body(11, w: FontWeight.w800, color: Colors.white70)),
              ])),
          ]),
        ),
      ]),
    );
  }
}
