import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../models/models.dart';
import '../../services/firebase_service.dart';
import '../../services/location_service.dart';
import '../../widgets/common.dart';

const _gradients = [
  (0xFF0F4F2D, 0xFF1FA352), (0xFFF5A00A, 0xFFFF7A93), (0xFF126636, 0xFF3FC070), (0xFF1F4E99, 0xFF72B4FF), (0xFF8A2BE2, 0xFFFF7A93), (0xFFE4572E, 0xFFFFBE3B),
];

// ======================================================================= categories
class CategoriesAdminScreen extends StatelessWidget {
  const CategoriesAdminScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('Categories'), actions: [
        IconButton(icon: const Icon(Icons.add_circle_rounded, color: C.leaf600, size: 28), onPressed: () => _edit(context, s, null)),
      ]),
      body: s.categories.isEmpty
          ? const EmptyState('🗂️', 'No categories')
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 24), itemCount: s.categories.length, separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final c = s.categories[i];
                return Panel(
                  onTap: () => _edit(context, s, c),
                  child: Row(children: [
                    PhotoThumb(c.image, size: 52, radius: 16, emoji: c.emoji),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(c.name, style: body(15, w: FontWeight.w800)), Text('${s.products.where((p) => p.category == c.slug).length} products · ${c.blurb}', style: body(12.5, color: C.soft)),
                    ])),
                    const Icon(Icons.edit_rounded, size: 18, color: C.mute),
                  ]),
                ).rise(i);
              },
            ),
    );
  }

  void _edit(BuildContext context, AppState s, ShopCategory? c) {
    final name = TextEditingController(text: c?.name), emoji = TextEditingController(text: c?.emoji ?? '🛒'), blurb = TextEditingController(text: c?.blurb);
    var g = 0;
    showSheet(context, c == null ? 'New category' : 'Edit category', (ctx) => StatefulBuilder(builder: (ctx, set) => Column(children: [
      Field('Name', ctrl: name, hint: 'Vegetables'),
      Row(children: [Expanded(child: Field('Emoji', ctrl: emoji)), const SizedBox(width: 10), Expanded(flex: 2, child: Field('Tagline', ctrl: blurb, hint: 'From 250g'))]),
      Wrap(spacing: 8, children: [
        for (var i = 0; i < _gradients.length; i++)
          GestureDetector(
            onTap: () => set(() => g = i),
            child: Container(width: 40, height: 40, decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [Color(_gradients[i].$1), Color(_gradients[i].$2)]), border: Border.all(color: g == i ? C.ink : Colors.transparent, width: 2.5))),
          ),
      ]),
      const SizedBox(height: 18),
      Row(children: [
        if (c != null) ...[Expanded(child: SoftButton('Delete', danger: true, onTap: () async {
          if (s.products.any((p) => p.category == c.slug)) { toast(context, 'Move or delete its products first', error: true); return; }
          s.deleteCategory(c.slug); Navigator.pop(ctx);
        })), const SizedBox(width: 10)],
        Expanded(flex: 2, child: GButton('Save', icon: Icons.check_rounded, onTap: () {
          if (name.text.trim().isEmpty) return;
          final slug = c?.slug ?? name.text.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');
          s.saveCategory(ShopCategory(slug, name.text.trim(), emoji.text.trim(), blurb.text.trim(), _gradients[g].$1 + 0, _gradients[g].$2 + 0, image: c?.image ?? ''));
          Navigator.pop(ctx);
        })),
      ]),
    ])));
  }
}

// ======================================================================= homepage & offers
class HomepageOffersScreen extends StatelessWidget {
  const HomepageOffersScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('Homepage & offers'), actions: [
        IconButton(icon: const Icon(Icons.add_circle_rounded, color: C.leaf600, size: 28), onPressed: () => _edit(context, s, null)),
      ]),
      body: ListView(padding: const EdgeInsets.fromLTRB(18, 4, 18, 24), children: [
        const SectionTitle('Banners'),
        for (var i = 0; i < s.banners.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Panel(
              padding: const EdgeInsets.all(12),
              onTap: () => _edit(context, s, s.banners[i]),
              child: Row(children: [
                ClipRRect(borderRadius: BorderRadius.circular(14), child: SizedBox(width: 64, height: 52, child: AppImage(s.banners[i].image, fallback: Container(color: Color(s.banners[i].to))))),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s.banners[i].title, style: body(14.5, w: FontWeight.w800)), Text(s.banners[i].subtitle, style: body(12, color: C.soft), maxLines: 1, overflow: TextOverflow.ellipsis),
                ])),
                Switch(value: s.banners[i].active, onChanged: (v) { s.banners[i].active = v; s.saveBanner(s.banners[i]); }),
              ]),
            ).rise(i),
          ),
        const SectionTitle('Featured & offers'),
        Text('Featured products show under "Bestsellers". Offer % adds a badge.', style: body(12.5, color: C.soft)),
        const SizedBox(height: 10),
        for (final p in s.products)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Panel(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(children: [
                PhotoThumb(p.image ?? '', size: 38, radius: 11, emoji: p.emoji), const SizedBox(width: 10),
                Expanded(child: Text(p.name, style: body(14, w: FontWeight.w800))),
                Press(
                  onTap: () => _offer(context, s, p),
                  child: Pill(p.offerPercent > 0 ? '${p.offerPercent}% off' : 'Add offer', bg: p.offerPercent > 0 ? C.petal.withOpacity(.12) : C.leaf50, fg: p.offerPercent > 0 ? C.petal : C.soft),
                ),
                const SizedBox(width: 8),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () { p.featured = !p.featured; s.saveProduct(p); },
                  icon: Icon(p.featured ? Icons.star_rounded : Icons.star_border_rounded, color: p.featured ? C.marigoldDeep : C.mute),
                ),
              ]),
            ),
          ),
      ]),
    );
  }

  void _offer(BuildContext context, AppState s, Product p) {
    final c = TextEditingController(text: '${p.offerPercent}');
    showSheet(context, 'Offer · ${p.name}', (ctx) => Column(children: [
      Field('Discount badge %', ctrl: c, type: TextInputType.number, hint: '0 to remove'),
      GButton('Save offer', icon: Icons.check_rounded, onTap: () { p.offerPercent = (int.tryParse(c.text) ?? 0).clamp(0, 90); s.saveProduct(p); Navigator.pop(ctx); }),
    ]));
  }

  void _edit(BuildContext context, AppState s, PromoBanner? b) {
    final title = TextEditingController(text: b?.title), sub = TextEditingController(text: b?.subtitle), emoji = TextEditingController(text: b?.emoji ?? '🥬');
    var g = 0;
    showSheet(context, b == null ? 'New banner' : 'Edit banner', (ctx) => StatefulBuilder(builder: (ctx, set) => Column(children: [
      Field('Title', ctrl: title, hint: 'Morning Harvest'), Field('Subtitle', ctrl: sub, hint: 'Up to 20% off'),
      Field('Emoji', ctrl: emoji),
      Wrap(spacing: 8, children: [
        for (var i = 0; i < _gradients.length; i++)
          GestureDetector(
            onTap: () => set(() => g = i),
            child: Container(width: 40, height: 40, decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [Color(_gradients[i].$1), Color(_gradients[i].$2)]), border: Border.all(color: g == i ? C.ink : Colors.transparent, width: 2.5))),
          ),
      ]),
      const SizedBox(height: 18),
      Row(children: [
        if (b != null) ...[Expanded(child: SoftButton('Delete', danger: true, onTap: () { s.deleteBanner(b.id); Navigator.pop(ctx); })), const SizedBox(width: 10)],
        Expanded(flex: 2, child: GButton('Save', icon: Icons.check_rounded, onTap: () {
          if (title.text.trim().isEmpty) return;
          s.saveBanner(PromoBanner(id: b?.id ?? 'b${DateTime.now().millisecondsSinceEpoch}', title: title.text.trim(), subtitle: sub.text.trim(), emoji: emoji.text.trim(), from: _gradients[g].$1 + 0, to: _gradients[g].$2 + 0, active: b?.active ?? true, image: b?.image ?? ''));
          Navigator.pop(ctx);
        })),
      ]),
    ])));
  }
}

// ======================================================================= staff permissions
class StaffPermissionsScreen extends StatelessWidget {
  const StaffPermissionsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final list = [...s.staff]..sort((a, b) => (b.status == 'pending' ? 1 : 0) - (a.status == 'pending' ? 1 : 0));
    return Scaffold(
      appBar: AppBar(title: const Text('Staff permissions'), actions: [
        if (!FirebaseService.enabled) IconButton(icon: const Icon(Icons.person_add_alt_1_rounded, color: C.leaf600), onPressed: () => _add(context, s)),
      ]),
      body: s.staff.isEmpty
          ? const EmptyState('👥', 'No staff yet', hint: 'Add up to 10 staff accounts.')
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 24), itemCount: list.length, separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, i) {
                final st = list[i];
                void save() => s.saveStaff(st);
                if (st.status != 'approved') {
                  return ApprovalCard(
                    title: st.name, subtitle: '${st.id} · ${st.phone.isEmpty ? 'no mobile' : '+91 ${st.phone}'}', role: 'Staff', status: st.status,
                    onApprove: () => s.setStaffStatus(st.id, 'approved'),
                    onReject: () => s.setStaffStatus(st.id, 'rejected'),
                    onRemove: () async { if (await confirm(context, 'Remove ${st.name}?', 'The request will be deleted.', yes: 'Remove', danger: true)) s.deleteStaff(st.id); },
                  ).rise(i);
                }
                return Panel(
                  child: Column(children: [
                    Row(children: [
                      CircleAvatar(backgroundColor: C.leaf100, child: Text(st.name.isEmpty ? '?' : st.name[0], style: body(16, w: FontWeight.w900, color: C.leaf800))),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(st.name, style: body(15, w: FontWeight.w800)), Text('${st.id} · PIN ${st.pin}', style: body(12, color: C.soft)),
                      ])),
                      Switch(value: st.active, onChanged: (v) { st.active = v; save(); }),
                    ]),
                    const Divider(height: 22),
                    _perm('Manage orders', st.orders, (v) { st.orders = v; save(); }),
                    _perm('Update inventory', st.inventory, (v) { st.inventory = v; save(); }),
                    _perm('Add / edit products', st.products, (v) { st.products = v; save(); }),
                    _perm('Change prices', st.prices, (v) { st.prices = v; save(); }),
                    Align(alignment: Alignment.centerRight, child: TextButton(onPressed: () async {
                      if (await confirm(context, 'Remove ${st.name}?', 'They will lose access immediately.', yes: 'Remove', danger: true)) s.deleteStaff(st.id);
                    }, child: Text('Remove', style: body(12.5, w: FontWeight.w800, color: C.petal)))),
                  ]),
                ).rise(i);
              },
            ),
    );
  }

  Widget _perm(String t, bool v, ValueChanged<bool> f) => Row(children: [Expanded(child: Text(t, style: body(13.5, w: FontWeight.w600))), Switch(value: v, onChanged: f)]);

  void _add(BuildContext context, AppState s) {
    if (s.staff.length >= 10) { toast(context, 'Maximum of 10 staff accounts', error: true); return; }
    final name = TextEditingController(), pin = TextEditingController();
    final id = 'BM-STF-${(s.staff.length + 1).toString().padLeft(2, '0')}';
    showSheet(context, 'New staff · $id', (ctx) => Column(children: [
      Field('Full name', ctrl: name, hint: 'Anita Rao'), Field('4-digit PIN', ctrl: pin, type: TextInputType.number, maxLen: 4),
      GButton('Create account', icon: Icons.check_rounded, onTap: () {
        if (name.text.trim().isEmpty || pin.text.length != 4) { toast(context, 'Enter a name and 4-digit PIN', error: true); return; }
        final uniq = s.staff.any((x) => x.id == id) ? '$id-${DateTime.now().millisecond}' : id;
        s.saveStaff(Staff(id: uniq, name: name.text.trim(), pin: pin.text));
        Navigator.pop(ctx);
        toast(context, 'Staff account $uniq created');
      }),
    ]));
  }
}

// ======================================================================= delivery settings
class DeliverySettingsScreen extends StatelessWidget {
  const DeliverySettingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final st = s.settings;
    return Scaffold(
      appBar: AppBar(title: const Text('Delivery settings'), actions: [
        if (!FirebaseService.enabled) IconButton(icon: const Icon(Icons.person_add_alt_1_rounded, color: C.leaf600), onPressed: () => _addPartner(context, s)),
      ]),
      body: ListView(padding: const EdgeInsets.fromLTRB(18, 4, 18, 24), children: [
        Panel(child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Store open', style: body(15, w: FontWeight.w800)), Text('Closed stores cannot receive new orders', style: body(12, color: C.soft)),
          ])),
          Switch(value: st.storeOpen, onChanged: (v) { st.storeOpen = v; s.saveSettings(); }),
        ])),
        const SectionTitle('Store location'),
        Panel(child: Row(children: [
          const Icon(Icons.storefront_rounded, color: C.leaf600), const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(st.storeLat == null ? 'Not set' : '${st.storeLat!.toStringAsFixed(4)}, ${st.storeLng!.toStringAsFixed(4)}', style: body(14.5, w: FontWeight.w800)),
            Text('Used to work out each customer\'s distance and delivery fee.', style: body(12, color: C.soft)),
          ])),
          Press(
            onTap: () async {
              final err = await LocationService.ensure();
              if (err != null) { if (context.mounted) toast(context, err, error: true); return; }
              final p = await LocationService.current();
              if (p == null) { if (context.mounted) toast(context, 'Could not read your location', error: true); return; }
              st.storeLat = p.latitude; st.storeLng = p.longitude; s.saveSettings();
              if (context.mounted) toast(context, 'Store location set to where you are now');
            },
            child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10), decoration: BoxDecoration(gradient: C.brand, borderRadius: BorderRadius.circular(14)),
                child: Text('Set here', style: body(12.5, w: FontWeight.w800, color: Colors.white))),
          ),
        ])),
        const SectionTitle('Fees & radius'),
        _slider('Base delivery fee', '₹${st.baseFee}', st.baseFee.toDouble(), 0, 100, (v) { st.baseFee = v.round(); s.saveSettings(); }),
        _slider('Extra per km (after 2 km)', '₹${st.perKmFee}/km', st.perKmFee.toDouble(), 0, 30, (v) { st.perKmFee = v.round(); s.saveSettings(); }),
        _slider('Free delivery above', '₹${st.freeAbove}', st.freeAbove.toDouble(), 0, 1000, (v) { st.freeAbove = (v / 10).round() * 10; s.saveSettings(); }),
        _slider('Max delivery radius', '${st.maxRadiusKm.toStringAsFixed(0)} km', st.maxRadiusKm, 1, 30, (v) { st.maxRadiusKm = v.roundToDouble(); s.saveSettings(); }),
        _slider('Partner payout / delivery', '₹${st.partnerPayout}', st.partnerPayout.toDouble(), 0, 100, (v) { st.partnerPayout = v.round(); s.saveSettings(); }),
        _slider('Minimum order', st.minOrder == 0 ? 'No minimum' : '₹${st.minOrder}', st.minOrder.toDouble(), 0, 500, (v) { st.minOrder = (v / 10).round() * 10; s.saveSettings(); }),
        const SectionTitle('Delivery pincodes'),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(st.pincodes.isEmpty ? 'Delivering to every pincode inside the radius.' : 'Only these pincodes can order:', style: body(13, color: C.soft)),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final pin in st.pincodes)
                InputChip(
                  label: Text(pin, style: body(13, w: FontWeight.w800)),
                  onDeleted: () { st.pincodes.remove(pin); s.saveSettings(); },
                ),
              ActionChip(
                avatar: const Icon(Icons.add_rounded, size: 18, color: C.leaf700),
                label: Text('Add pincode', style: body(13, w: FontWeight.w800, color: C.leaf700)),
                onPressed: () async {
                  final ctrl = TextEditingController();
                  final pin = await showDialog<String>(context: context, builder: (c) => AlertDialog(
                    title: const Text('Add pincode'),
                    content: TextField(controller: ctrl, autofocus: true, keyboardType: TextInputType.number, maxLength: 6, decoration: const InputDecoration(hintText: '560038')),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
                      TextButton(onPressed: () => Navigator.pop(c, ctrl.text.trim()), child: const Text('Add')),
                    ],
                  ));
                  if (pin == null || !RegExp(r'^\d{6}$').hasMatch(pin)) return;
                  if (!st.pincodes.contains(pin)) { st.pincodes.add(pin); s.saveSettings(); }
                },
              ),
            ]),
          ]),
        ),
        SectionTitle('Delivery partners', trailing: Pill('${s.partners.length}')),
        for (final p in s.partners.where((x) => x.status != 'approved'))
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: ApprovalCard(
              title: p.name, subtitle: '+91 ${p.phone}${p.vehicle.isEmpty ? '' : '\n${p.vehicle}'}', role: 'Delivery partner', status: p.status,
              onApprove: () => s.setPartnerStatus(p.id, 'approved'),
              onReject: () => s.setPartnerStatus(p.id, 'rejected'),
              onRemove: () async { if (await confirm(context, 'Remove ${p.name}?', 'The request will be deleted.', yes: 'Remove', danger: true)) s.deletePartner(p.id); },
            ),
          ),
        for (final p in s.partners.where((x) => x.status == 'approved'))
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Panel(child: Column(children: [
              Row(children: [
                ClipOval(child: SizedBox(width: 44, height: 44, child: AppImage('assets/img/delivery.jpg'))), const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(p.name, style: body(14.5, w: FontWeight.w800)),
                  Text('+91 ${p.phone}${p.pin.isEmpty ? '' : ' · PIN ${p.pin}'}${p.vehicle.isEmpty ? '' : '\n${p.vehicle}'}', style: body(12, color: C.soft)),
                ])),
                Switch(value: p.active, onChanged: (v) { p.active = v; s.savePartner(p); }),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                _count('Accepted', s.orders.where((o) => o.partnerId == p.id).length, C.leaf700),
                _count('Delivered', s.orders.where((o) => o.partnerId == p.id && o.status == OS.delivered).length, C.sky),
                _count('Rejected', s.orders.where((o) => o.declinedBy.contains(p.id)).length, C.petal),
              ]),
            ])),
          ),
      ]),
    );
  }

  Widget _count(String label, int n, Color color) => Expanded(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 3), padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(color: color.withOpacity(.09), borderRadius: BorderRadius.circular(12)),
          child: Column(children: [
            Text('$n', style: display(18, color: color)),
            Text(label, style: body(11, w: FontWeight.w700, color: C.soft)),
          ]),
        ),
      );

  Widget _slider(String t, String v, double val, double min, double max, ValueChanged<double> f) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Panel(child: Column(children: [
          Row(children: [Expanded(child: Text(t, style: body(13.5, w: FontWeight.w700))), Text(v, style: body(15, w: FontWeight.w900, color: C.leaf700))]),
          Slider(value: val.clamp(min, max), min: min, max: max, activeColor: C.leaf600, onChanged: f),
        ])),
      );

  void _addPartner(BuildContext context, AppState s) {
    final name = TextEditingController(), phone = TextEditingController(), pin = TextEditingController(), veh = TextEditingController();
    showSheet(context, 'New delivery partner', (ctx) => Column(children: [
      Field('Name', ctrl: name), Field('Mobile', ctrl: phone, type: TextInputType.phone, maxLen: 10, prefix: '+91  '),
      Field('4-digit PIN', ctrl: pin, type: TextInputType.number, maxLen: 4), Field('Vehicle', ctrl: veh, hint: 'Bike · KA 05 AB 1234'),
      GButton('Add partner', icon: Icons.check_rounded, onTap: () {
        if (name.text.trim().isEmpty || phone.text.length != 10 || pin.text.length != 4) { toast(context, 'Fill name, 10-digit mobile and 4-digit PIN', error: true); return; }
        s.savePartner(Partner(id: 'd${DateTime.now().millisecondsSinceEpoch}', name: name.text.trim(), phone: phone.text, pin: pin.text, vehicle: veh.text.trim()));
        Navigator.pop(ctx);
      }),
    ]));
  }
}
