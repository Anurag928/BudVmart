import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/config.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../models/models.dart';
import '../../services/cloudinary_service.dart';
import '../../widgets/common.dart';

class _TierRow {
  final label = TextEditingController(), qty = TextEditingController(), price = TextEditingController(), mrp = TextEditingController();
  _TierRow([Tier? t]) {
    if (t != null) {
      label.text = t.label; qty.text = qtyText(t.qty); price.text = '${t.price}'; mrp.text = t.mrp?.toString() ?? '';
    }
  }
  void dispose() { label.dispose(); qty.dispose(); price.dispose(); mrp.dispose(); }
}

/// Add / edit product. Image goes to Cloudinary (unsigned preset), the product to Firestore.
class ProductForm extends StatefulWidget {
  final String? editId;
  const ProductForm({super.key, this.editId});
  @override
  State<ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends State<ProductForm> {
  late final AppState s = context.read<AppState>();
  final name = TextEditingController(), emoji = TextEditingController(text: '🥬'), desc = TextEditingController(),
      stock = TextEditingController(text: '30'), low = TextEditingController(text: '8'), offer = TextEditingController(text: '0'),
      perKg = TextEditingController();
  String category = 'vegetables', unit = 'kg';
  bool available = true, featured = false, uploading = false;
  String? image;
  final tiers = <_TierRow>[];
  Product? editing;

  @override
  void initState() {
    super.initState();
    category = s.categories.isEmpty ? 'vegetables' : s.categories.first.slug;
    editing = widget.editId == null ? null : s.product(widget.editId!);
    final p = editing;
    if (p != null) {
      name.text = p.name; emoji.text = p.emoji; desc.text = p.description; stock.text = qtyText(p.stock); low.text = qtyText(p.lowStockAt);
      offer.text = '${p.offerPercent}'; category = p.category; unit = p.unit; available = p.available; featured = p.featured; image = p.image;
      tiers.addAll(p.tiers.map((t) => _TierRow(t)));
    } else {
      _genTiers(40);
      perKg.text = '40';
    }
  }

  @override
  void dispose() {
    for (final c in [name, emoji, desc, stock, low, offer, perKg]) { c.dispose(); }
    for (final t in tiers) { t.dispose(); }
    super.dispose();
  }

  void _genTiers(int price) {
    for (final t in tiers) { t.dispose(); }
    tiers..clear()..addAll([
      _TierRow(Tier('250g', .25, (price * .25).round())), _TierRow(Tier('500g', .5, (price * .5).round())),
      _TierRow(Tier('750g', .75, (price * .75).round())), _TierRow(Tier('1kg', 1, price)),
    ]);
  }

  Future<void> pickImage() async {
    final XFile? f = await CloudinaryService.pick();
    if (f == null) return;
    setState(() => uploading = true);
    try {
      final url = await CloudinaryService.upload(f);
      if (mounted) {
        setState(() => image = url);
        toast(context, Config.cloudinaryReady ? 'Image uploaded to Cloudinary' : 'Demo mode: image kept on device');
      }
    } catch (e) {
      if (mounted) toast(context, e.toString(), error: true);
    }
    if (mounted) setState(() => uploading = false);
  }

  void save({bool publish = true}) {
    if (name.text.trim().isEmpty) { toast(context, 'Enter a product name', error: true); return; }
    final ts = <Tier>[];
    for (final r in tiers) {
      final price = int.tryParse(r.price.text.trim());
      if (r.label.text.trim().isEmpty || price == null) continue;
      ts.add(Tier(r.label.text.trim(), double.tryParse(r.qty.text.trim()) ?? 1, price, int.tryParse(r.mrp.text.trim())));
    }
    if (ts.isEmpty) { toast(context, 'Add at least one price option', error: true); return; }
    final p = Product(
      id: editing?.id ?? 'p${DateTime.now().millisecondsSinceEpoch}', name: name.text.trim(), category: category,
      emoji: emoji.text.trim().isEmpty ? '🛒' : emoji.text.trim(), description: desc.text.trim(), unit: unit, image: image, tiers: ts,
      stock: double.tryParse(stock.text) ?? 0, lowStockAt: double.tryParse(low.text) ?? 5, available: publish && available,
      featured: featured, offerPercent: int.tryParse(offer.text) ?? 0, createdAt: editing?.createdAt,
    );
    s.saveProduct(p);
    Navigator.pop(context);
    toast(context, publish ? '${p.name} published · live for customers' : 'Saved as draft');
  }

  @override
  Widget build(BuildContext context) {
    final cats = s.categories;
    return Scaffold(
      appBar: AppBar(title: Text(editing == null ? 'Add product' : 'Edit product'), actions: [
        if (editing != null && s.session?.role == 'owner')
          IconButton(icon: const Icon(Icons.delete_outline_rounded, color: C.petal), onPressed: () async {
            if (await confirm(context, 'Delete ${editing!.name}?', 'This removes it from the store for good.', yes: 'Delete', danger: true)) {
              s.deleteProduct(editing!.id);
              if (mounted) Navigator.pop(context);
            }
          }),
      ]),
      body: ListView(padding: const EdgeInsets.fromLTRB(18, 4, 18, 30), children: [
        Press(
          onTap: uploading ? null : pickImage,
          child: Container(
            height: 170, decoration: BoxDecoration(color: C.leaf50, borderRadius: BorderRadius.circular(26), border: Border.all(color: C.leaf500.withOpacity(.5), width: 1.4)),
            clipBehavior: Clip.antiAlias,
            child: Stack(fit: StackFit.expand, children: [
              if (image != null && image!.isNotEmpty)
                ProductVisual(Product(id: 'x', name: name.text, category: category, emoji: emoji.text, tiers: [], image: image), radius: 0, float: false),
              Container(
                color: image == null ? Colors.transparent : Colors.black26,
                child: Center(
                  child: uploading
                      ? const CircularProgressIndicator(color: C.leaf600)
                      : Column(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.add_photo_alternate_rounded, size: 38, color: image == null ? C.leaf600 : Colors.white),
                          const SizedBox(height: 6),
                          Text(image == null ? 'Upload product image' : 'Change image', style: body(14, w: FontWeight.w800, color: image == null ? C.ink : Colors.white)),
                          Text(Config.cloudinaryReady ? 'Stored on Cloudinary' : 'Demo mode · add Cloudinary keys to host images', style: body(11.5, color: image == null ? C.soft : Colors.white70)),
                        ]),
                ),
              ),
            ]),
          ),
        ).rise(0),
        const SizedBox(height: 18),
        Field('Product name', ctrl: name, hint: 'e.g. Organic Baby Spinach', onChanged: (_) => setState(() {})),
        Row(children: [
          Expanded(flex: 3, child: _dropdown('Category', category, {for (final c in cats) c.slug: c.name}, (v) => setState(() => category = v))),
          const SizedBox(width: 10),
          Expanded(flex: 2, child: Field('Emoji', ctrl: emoji, hint: '🥬')),
        ]),
        Row(children: [
          Expanded(child: _dropdown('Sold by', unit, const {'kg': 'Weight (kg)', 'pc': 'Pack / piece', 'bunch': 'Bunch'}, (v) => setState(() => unit = v))),
          const SizedBox(width: 10),
          Expanded(child: Field('Stock ($unit)', ctrl: stock, type: const TextInputType.numberWithOptions(decimal: true))),
        ]),
        Field('Description', ctrl: desc, hint: 'Fresh morning harvest…', lines: 2),
        const SectionTitle('Quantity & pricing'),
        if (unit == 'kg')
          Panel(
            color: C.leaf50,
            child: Row(children: [
              Expanded(child: Field('Price per kg (₹)', ctrl: perKg, type: TextInputType.number)),
              const SizedBox(width: 10),
              Padding(padding: const EdgeInsets.only(top: 6), child: SoftButton('Auto-fill', expand: false, icon: Icons.auto_fix_high_rounded, onTap: () {
                final v = int.tryParse(perKg.text); if (v != null) setState(() => _genTiers(v));
              })),
            ]),
          ),
        const SizedBox(height: 10),
        for (var i = 0; i < tiers.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Panel(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                Expanded(flex: 3, child: _mini(tiers[i].label, 'Label')),
                const SizedBox(width: 8), Expanded(flex: 2, child: _mini(tiers[i].qty, 'Qty', num: true)),
                const SizedBox(width: 8), Expanded(flex: 2, child: _mini(tiers[i].price, '₹ Price', num: true)),
                const SizedBox(width: 8), Expanded(flex: 2, child: _mini(tiers[i].mrp, 'MRP', num: true)),
                IconButton(onPressed: () => setState(() { tiers.removeAt(i).dispose(); }), icon: const Icon(Icons.remove_circle_outline_rounded, color: C.petal, size: 20)),
              ]),
            ),
          ),
        SoftButton('Add option', icon: Icons.add_rounded, onTap: () => setState(() => tiers.add(_TierRow()))),
        const SizedBox(height: 18),
        Row(children: [
          Expanded(child: Field('Offer % (optional)', ctrl: offer, type: TextInputType.number)),
          const SizedBox(width: 10),
          Expanded(child: Field('Low-stock alert at', ctrl: low, type: const TextInputType.numberWithOptions(decimal: true))),
        ]),
        Panel(child: Column(children: [
          _sw('Available for customers', available, (v) => setState(() => available = v)),
          _sw('Mark as Featured / Seasonal', featured, (v) => setState(() => featured = v)),
        ])),
        const SizedBox(height: 20),
        Row(children: [
          Expanded(child: SoftButton('Save draft', onTap: () => save(publish: false))),
          const SizedBox(width: 10),
          Expanded(flex: 2, child: GButton('Publish product', icon: Icons.rocket_launch_rounded, onTap: save)),
        ]),
      ]),
    );
  }

  Widget _sw(String t, bool v, ValueChanged<bool> f) => Row(children: [Expanded(child: Text(t, style: body(14, w: FontWeight.w700))), Switch(value: v, onChanged: f)]);

  Widget _mini(TextEditingController c, String hint, {bool num = false}) => TextField(
        controller: c, keyboardType: num ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text, style: body(13.5, w: FontWeight.w700),
        decoration: InputDecoration(hintText: hint, isDense: true, contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12)),
      );

  Widget _dropdown(String label, String value, Map<String, String> items, ValueChanged<String> f) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.only(left: 4, bottom: 6), child: Text(label.toUpperCase(), style: body(11, w: FontWeight.w800, color: C.soft))),
          DropdownButtonFormField<String>(
            value: items.containsKey(value) ? value : items.keys.first, isExpanded: true, borderRadius: BorderRadius.circular(18),
            items: [for (final e in items.entries) DropdownMenuItem(value: e.key, child: Text(e.value, style: body(14, w: FontWeight.w700)))],
            onChanged: (v) { if (v != null) f(v); },
          ),
        ]),
      );
}
