import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';
import '../../widgets/notifications_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final name = s.customerName;
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(padding: const EdgeInsets.fromLTRB(18, 4, 18, 30), children: [
        Aurora(
          child: Row(children: [
            Container(width: 64, height: 64, alignment: Alignment.center, decoration: BoxDecoration(color: Colors.white.withOpacity(.18), shape: BoxShape.circle),
                child: Text(name.isEmpty ? 'G' : name[0].toUpperCase(), style: display(30, color: Colors.white))),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name, style: display(24, color: Colors.white)), Text('+91 ${s.session?.phone ?? ''}', style: body(13, color: Colors.white70)),
            ])),
          ]),
        ).rise(0),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: _stat('${s.myOrders.length}', 'Orders')), const SizedBox(width: 10),
          Expanded(child: _stat('${s.wishlist.length}', 'Wishlist')), const SizedBox(width: 10),
          Expanded(child: _stat(inr(s.myOrders.where((o) => o.status == OS.delivered).fold(0, (a, o) => a + o.total)), 'Spent')),
        ]).rise(1),
        const SizedBox(height: 14),
        _item(context, Icons.location_on_rounded, 'Delivery address', s.address.line1.isEmpty ? 'Add your address' : s.address.full, () => go(context, const AddressScreen())),
        _item(context, Icons.notifications_rounded, 'Notifications', '${s.unread} unread', () => go(context, const NotificationsScreen())),
        _item(context, Icons.favorite_rounded, 'Wishlist', '${s.wishlist.length} saved items', () => go(context, const WishlistScreen())),
        const SizedBox(height: 14),
        SoftButton('Sign out', danger: true, icon: Icons.logout_rounded, onTap: () async {
          if (await confirm(context, 'Sign out?', 'You can sign back in anytime with an OTP.', yes: 'Sign out')) {
            if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
            s.signOut();
          }
        }),
      ]),
    );
  }

  Widget _stat(String v, String l) => Panel(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Column(children: [Text(v, style: display(22, color: C.leaf800)), Text(l, style: body(11.5, color: C.soft))]),
      );

  Widget _item(BuildContext c, IconData i, String t, String sub, VoidCallback f) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Panel(
          onTap: f,
          child: Row(children: [
            Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: C.leaf100, borderRadius: BorderRadius.circular(14)), child: Icon(i, color: C.leaf700, size: 20)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t, style: body(14.5, w: FontWeight.w800)), Text(sub, style: body(12, color: C.soft), maxLines: 1, overflow: TextOverflow.ellipsis),
            ])),
            const Icon(Icons.chevron_right_rounded, color: C.mute),
          ]),
        ),
      );
}

class AddressScreen extends StatefulWidget {
  const AddressScreen({super.key});
  @override
  State<AddressScreen> createState() => _AddressScreenState();
}

class _AddressScreenState extends State<AddressScreen> {
  late final AppState s = context.read<AppState>();
  late final name = TextEditingController(text: s.customerName == 'Guest' ? '' : s.customerName);
  late final line1 = TextEditingController(text: s.address.line1);
  late final area = TextEditingController(text: s.address.area);
  late final pin = TextEditingController(text: s.address.pincode);
  late String label = s.address.label;
  late double km = s.address.distanceKm;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Delivery address')),
        body: ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 30), children: [
          Field('Your name', ctrl: name, hint: 'Priya Sharma'),
          Text('SAVE AS', style: body(11, w: FontWeight.w800, color: C.soft)),
          const SizedBox(height: 8),
          Row(children: [
            for (final l in ['Home', 'Work', 'Other'])
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Press(
                  onTap: () => setState(() => label = l),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200), padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                    decoration: BoxDecoration(color: label == l ? C.leaf600 : Colors.white, borderRadius: BorderRadius.circular(99), border: Border.all(color: C.leaf900.withOpacity(.08))),
                    child: Text(l, style: body(13, w: FontWeight.w800, color: label == l ? Colors.white : C.soft)),
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 16),
          Field('House / flat / street', ctrl: line1, hint: '12, 4th Cross, Defence Colony', lines: 2),
          Field('Area', ctrl: area, hint: 'Indiranagar'),
          Field('Pincode', ctrl: pin, type: TextInputType.number, maxLen: 6),
          Text('DISTANCE FROM STORE · ${km.toStringAsFixed(1)} km', style: body(11, w: FontWeight.w800, color: C.soft)),
          Slider(value: km, min: 0.5, max: 20, divisions: 39, activeColor: C.leaf600, onChanged: (v) => setState(() => km = v)),
          Text('Delivery fee is calculated from this distance. (Live GPS can replace this later.)', style: body(12, color: C.mute)),
          const SizedBox(height: 20),
          GButton('Save address', icon: Icons.check_rounded, onTap: () {
            s.setAddress(Address(label: label, line1: line1.text.trim(), area: area.text.trim(), pincode: pin.text.trim(), distanceKm: km), name: name.text);
            Navigator.pop(context);
            toast(context, 'Address saved');
          }),
        ]),
      );
}

class WishlistScreen extends StatelessWidget {
  const WishlistScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final items = s.products.where((p) => s.wishlist.contains(p.id)).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Wishlist')),
      body: items.isEmpty
          ? const EmptyState('💚', 'Nothing saved yet', hint: 'Tap the heart on any product to save it.')
          : ListView.separated(
              padding: const EdgeInsets.all(18), itemCount: items.length, separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) => Panel(
                child: Row(children: [
                  SizedBox(width: 56, height: 56, child: ProductVisual(items[i], radius: 16, float: false)), const SizedBox(width: 12),
                  Expanded(child: Text(items[i].name, style: body(15, w: FontWeight.w800))),
                  Text(inr(items[i].fromPrice), style: body(14, w: FontWeight.w800, color: C.leaf700)),
                  IconButton(onPressed: () => s.toggleWish(items[i].id), icon: const Icon(Icons.favorite_rounded, color: C.petal)),
                ]),
              ).rise(i),
            ),
    );
  }
}
