import '../shared/privacy_policy.dart';
import 'package:flutter/material.dart';
import '../../core/lang.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../models/models.dart';
import '../../services/location_service.dart';
import 'subscriptions.dart';
import '../../widgets/common.dart';
import '../../widgets/language_button.dart';
import '../../widgets/notifications_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final name = s.customerName;
    return Scaffold(
      appBar: AppBar(title: Text(tr('Profile'))),
      body: ListView(padding: const EdgeInsets.fromLTRB(18, 4, 18, 30), children: [
        Aurora(
          child: Row(children: [
            Container(width: 64, height: 64, alignment: Alignment.center, decoration: BoxDecoration(color: Colors.white.withOpacity(.18), shape: BoxShape.circle),
                child: Text(name.isEmpty ? 'G' : name[0].toUpperCase(), style: display(30, color: Colors.white))),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name, style: display(24, color: Colors.white)), Text((s.session?.phone ?? '').isEmpty ? 'Signed in with Google' : '+91 ${s.session!.phone}', style: body(13, color: Colors.white70)),
            ])),
          ]),
        ).rise(0),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: _stat('${s.myOrders.length}', tr('Orders'))), const SizedBox(width: 10),
          Expanded(child: _stat('${s.wishlist.length}', tr('Wishlist'))), const SizedBox(width: 10),
          Expanded(child: _stat(inr(s.myOrders.where((o) => o.status == OS.delivered).fold(0, (a, o) => a + o.total)), 'Spent')),
        ]).rise(1),
        const SizedBox(height: 14),
        _item(context, Icons.location_on_rounded, tr('Delivery address'), s.address.line1.isEmpty ? 'Add your address' : s.address.full, () => go(context, const AddressScreen())),
        _item(context, Icons.notifications_rounded, tr('Notifications'), '${s.unread} unread', () => go(context, const NotificationsScreen())),
        _item(context, Icons.event_repeat_rounded, tr('My subscriptions'), s.mySubscriptions.isEmpty ? 'Daily milk, flowers and more' : '${s.mySubscriptions.where((x) => x.active).length} active', () => go(context, const MySubscriptionsScreen())),
        _item(context, Icons.favorite_rounded, tr('Wishlist'), '${s.wishlist.length} saved items', () => go(context, const WishlistScreen())),
        _item(context, Icons.translate_rounded, tr('Language'), Lang.names[Lang.code]!, () => pickLanguage(context)),
        _item(context, Icons.privacy_tip_rounded, tr('Privacy policy'), 'What we collect and why', () => go(context, const PrivacyPolicyScreen())),
        _item(context, Icons.photo_library_rounded, tr('Image credits'), 'Photo sources and licences', () => go(context, const ImageCreditsScreen())),
        const SizedBox(height: 14),
        SoftButton(tr('Sign out'), danger: true, icon: Icons.logout_rounded, onTap: () async {
          if (await confirm(context, 'Sign out?', 'You can sign back in anytime with an OTP.', yes: tr('Sign out'))) {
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
  late double? lat = s.address.lat, lng = s.address.lng;
  bool locating = false;
  String? found;

  Future<void> useMyLocation() async {
    setState(() => locating = true);
    final err = await LocationService.ensure();
    if (err != null) {
      if (mounted) { setState(() => locating = false); toast(context, err, error: true); }
      return;
    }
    final p = await LocationService.current();
    if (!mounted) return;
    setState(() => locating = false);
    if (p == null) { toast(context, 'Could not get your location. Try again outdoors.', error: true); return; }
    // Turn the GPS point into a street address, like "use current address" in other delivery apps.
    final f = await LocationService.lookup(p.latitude, p.longitude);
    final street = f.street, locality = f.area, code = f.pin;
    if (!mounted) return;
    setState(() {
      if (street.isNotEmpty) line1.text = street;
      if (locality.isNotEmpty) area.text = locality;
      if (code.isNotEmpty) pin.text = code;
      found = street.isEmpty && locality.isEmpty ? null : [street, locality, code].where((e) => e.isNotEmpty).join(', ');
      lat = p.latitude; lng = p.longitude;
      final st = s.settings;
      if (st.storeLat != null && st.storeLng != null) {
        // straight-line distance x 1.3 is a good estimate of the road distance
        km = (LocationService.km(st.storeLat!, st.storeLng!, p.latitude, p.longitude) * 1.3).clamp(0.5, 20).toDouble();
      }
    });
    toast(context, found == null ? 'Location saved · add your house number below' : 'Address filled from your location');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(tr('Delivery address'))),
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
          Press(
            onTap: locating ? null : useMyLocation,
            child: Container(
              padding: const EdgeInsets.all(14), margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(color: lat == null ? C.leaf50 : C.leaf100, borderRadius: BorderRadius.circular(18), border: Border.all(color: lat == null ? C.leaf900.withOpacity(.08) : C.leaf500)),
              child: Row(children: [
                locating
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4))
                    : Icon(lat == null ? Icons.my_location_rounded : Icons.check_circle_rounded, color: C.leaf600),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(lat == null ? 'Use my current address' : 'Current address found', style: body(14, w: FontWeight.w800)),
                  Text(lat == null ? 'Fills in your street, area and pincode from where you are now.' : '${found ?? '${lat!.toStringAsFixed(4)}, ${lng!.toStringAsFixed(4)}'}\nAdd your flat / house number · tap to refresh', style: body(12, color: C.soft)),
                ])),
              ]),
            ),
          ),
          Text('DISTANCE FROM STORE · ${km.toStringAsFixed(1)} km', style: body(11, w: FontWeight.w800, color: C.soft)),
          Slider(value: km, min: 0.5, max: 20, divisions: 39, activeColor: C.leaf600, onChanged: (v) => setState(() => km = v)),
          Text('Delivery fee is calculated from this distance. Using your location sets it automatically once the store location is set.', style: body(12, color: C.mute)),
          const SizedBox(height: 20),
          GButton(tr('Save address'), icon: Icons.check_rounded, onTap: () {
            s.setAddress(Address(label: label, line1: line1.text.trim(), area: area.text.trim(), pincode: pin.text.trim(), distanceKm: km, lat: lat, lng: lng), name: name.text);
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
      appBar: AppBar(title: Text(tr('Wishlist'))),
      body: items.isEmpty
          ? const EmptyState('', 'Nothing saved yet', image: 'assets/img/p8.jpg', hint: 'Tap the heart on any product to save it.')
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


class ImageCreditsScreen extends StatelessWidget {
  const ImageCreditsScreen({super.key});
  static const _credits = [
    ('Rice', 'Basmati Rice India, raw.jpg', 'cookbookman17', 'CC BY 2.0'),
    ('Sugarcane juice', 'Glass of sugarcane juice.jpg', 'Fgnievinski', 'CC BY-SA 4.0'),
    ('Paneer', 'Homemade Paneer cottage cheese cut into cubes.JPG', 'Nithyasrm', 'CC BY-SA 4.0'),
    ('Milk', 'Milk splash in a glass (photo 35386596)', 'Pexels', 'Pexels licence'),
    ('Dairy', 'Milk Splash created with a Cherry.jpg', 'Tim Fields', 'CC BY 2.0'),
    ('Toor dal', 'Pigeon Pea (Toor Dal).jpg', 'Ajay Suresh', 'CC BY 2.0'),
    ('Tomato', 'Tomato je.jpg', 'Softeis', 'CC BY-SA 3.0'),
    ('Spinach', 'Basella alba leaves.jpg', 'Joydeep', 'CC BY-SA 3.0'),
    ('Onion', 'Red Onion on White.JPG', 'Colin', 'CC BY-SA 3.0'),
    ('Carrot', 'Carrots of many colors.jpg', 'Stephen Ausmus', 'Public domain'),
    ('Mango', 'Mangos - single and halved.jpg', 'Ivar Leidus', 'CC BY-SA 4.0'),
    ('Guava', 'Goiaba vermelha.jpg', 'Rodrigo.Argenton', 'CC BY-SA 4.0'),
    ('Apple', 'Red Apple.jpg', 'Abhijit Tembhekar', 'CC BY 2.0'),
    ('Rose', 'Red rose with black background.jpg', 'Laitche', 'CC BY-SA 4.0'),
    ('Marigold', 'Ringelblume (Calendula officinalis)', 'Ermell', 'CC BY-SA 4.0'),
    ('Orange juice', 'Orange juice 1 edit1.jpg', 'USDA, edited by Arad', 'Public domain'),
    ('Fruits market', 'Municipal Market of São Paulo city.jpg', 'Wilfredo Rodríguez', 'CC BY-SA 4.0'),
    ('Flowers', "Rosa 'Nostalgie'", 'Dominicus Johannes Bergsma', 'CC BY-SA 4.0'),
  ];
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(tr('Image credits'))),
        body: ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 30), children: [
          Text('Product photos are from Wikimedia Commons under free licences. Thank you to the photographers.', style: body(13, color: C.soft)),
          const SizedBox(height: 12),
          for (final c in _credits)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Panel(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(c.$1, style: body(14, w: FontWeight.w800)),
                  Text('"${c.$2}" by ${c.$3} · ${c.$4}', style: body(12, color: C.soft)),
                ]),
              ),
            ),
        ]),
      );
}
