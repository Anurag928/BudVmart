import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';

class PricesScreen extends StatelessWidget {
  const PricesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('Price management'), actions: [
        TextButton.icon(
          onPressed: () => _bulk(context, s),
          icon: const Icon(Icons.percent_rounded, size: 18, color: C.leaf700),
          label: Text('Bulk', style: body(13, w: FontWeight.w800, color: C.leaf700)),
        ),
      ]),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 24), itemCount: s.products.length, separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, i) {
          final p = s.products[i];
          return Panel(
            onTap: () => _edit(context, s, p),
            child: Row(children: [
              PhotoThumb(p.image ?? '', size: 46, radius: 14, emoji: p.emoji), const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.name, style: body(14.5, w: FontWeight.w800)),
                const SizedBox(height: 4),
                Wrap(spacing: 6, runSpacing: 4, children: [for (final t in p.tiers) Pill('${t.label} ${inr(t.price)}', bg: C.leaf50, fg: C.leaf800)]),
              ])),
              const Icon(Icons.edit_rounded, color: C.mute, size: 18),
            ]),
          ).rise(i);
        },
      ),
    );
  }

  void _edit(BuildContext context, AppState s, Product p) {
    final ctrls = [for (final t in p.tiers) TextEditingController(text: '${t.price}')];
    showSheet(context, p.name, (ctx) => Column(children: [
      for (var i = 0; i < p.tiers.length; i++) Field('${p.tiers[i].label} price (₹)', ctrl: ctrls[i], type: TextInputType.number),
      GButton('Update prices', icon: Icons.check_rounded, onTap: () {
        for (var i = 0; i < p.tiers.length; i++) { p.tiers[i].price = int.tryParse(ctrls[i].text) ?? p.tiers[i].price; }
        s.saveProduct(p);
        Navigator.pop(ctx);
        toast(context, 'Prices updated · live now');
      }),
    ]));
  }

  void _bulk(BuildContext context, AppState s) {
    final pct = TextEditingController(text: '5');
    String cat = '';
    showSheet(context, 'Bulk price change', (ctx) => StatefulBuilder(builder: (ctx, set) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Raise or lower prices by a percentage. Use a negative number to reduce.', style: body(13, color: C.soft)),
      const SizedBox(height: 14),
      Field('Change %', ctrl: pct, type: const TextInputType.numberWithOptions(signed: true, decimal: true)),
      Text('APPLY TO', style: body(11, w: FontWeight.w800, color: C.soft)),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final c in [('', 'All products'), ...s.categories.map((c) => (c.slug, c.name))])
          Press(
            onTap: () => set(() => cat = c.$1),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200), padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(color: cat == c.$1 ? C.leaf600 : Colors.white, borderRadius: BorderRadius.circular(99), border: Border.all(color: C.leaf900.withOpacity(.08))),
              child: Text(c.$2, style: body(12.5, w: FontWeight.w800, color: cat == c.$1 ? Colors.white : C.soft)),
            ),
          ),
      ]),
      const SizedBox(height: 20),
      GButton('Apply change', icon: Icons.check_rounded, onTap: () {
        final v = double.tryParse(pct.text);
        if (v == null) return;
        var n = 0;
        for (final p in s.products.where((p) => cat.isEmpty || p.category == cat)) {
          for (final t in p.tiers) { t.price = (t.price * (1 + v / 100)).round().clamp(1, 1000000); }
          s.saveProduct(p); n++;
        }
        Navigator.pop(ctx);
        toast(context, '$n products updated');
      }),
    ])));
  }
}
