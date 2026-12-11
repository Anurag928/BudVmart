import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';

/// Stock levels with quick restock. Used by Owner and Staff (needs the inventory permission).
class InventoryScreen extends StatelessWidget {
  final bool embedded;
  const InventoryScreen({super.key, this.embedded = false});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final can = s.session?.role == 'owner' || (s.me?.inventory ?? false);
    final list = [...s.products]..sort((a, b) {
        if (a.low != b.low) return a.low ? -1 : 1;
        return a.stock.compareTo(b.stock);
      });
    final lowN = list.where((p) => p.low).length;
    final body0 = ListView.separated(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 24), itemCount: list.length + 1, separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        if (i == 0) {
          return Row(children: [
            Expanded(child: _kpi('${list.length}', 'Products', C.leaf600)),
            const SizedBox(width: 10), Expanded(child: _kpi('$lowN', 'Low stock', C.petal)),
            const SizedBox(width: 10), Expanded(child: _kpi('${list.where((p) => p.out).length}', 'Out', C.marigoldDeep)),
          ]);
        }
        final p = list[i - 1];
        final level = (p.stock / (p.lowStockAt * 4)).clamp(0.0, 1.0);
        return Panel(
          child: Column(children: [
            Row(children: [
              PhotoThumb(p.image ?? '', size: 44, radius: 13, emoji: p.emoji), const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.name, style: body(14.5, w: FontWeight.w800)),
                Text(p.out ? 'Out of stock' : '${qtyText(p.stock)} ${p.unit} in stock', style: body(12.5, w: FontWeight.w700, color: p.low ? C.petal : C.soft)),
              ])),
              if (p.low) const Pill('LOW', bg: Color(0x22F0476B), fg: C.petal),
            ]),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(9),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: level), duration: const Duration(milliseconds: 700), curve: Curves.easeOutCubic,
                builder: (_, v, __) => LinearProgressIndicator(value: v, minHeight: 8, backgroundColor: C.leaf100, color: p.low ? C.petal : C.leaf500),
              ),
            ),
            if (can) ...[
              const SizedBox(height: 10),
              Row(children: [
                for (final d in const [-1.0, 1.0, 10.0])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Press(
                      onTap: () => s.adjustStock(p.id, d),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(color: d < 0 ? C.petal.withOpacity(.1) : C.leaf100, borderRadius: BorderRadius.circular(12)),
                        child: Text(d > 0 ? '+${d.toInt()}' : '${d.toInt()}', style: body(13, w: FontWeight.w900, color: d < 0 ? C.petal : C.leaf700)),
                      ),
                    ),
                  ),
                const Spacer(),
                Press(onTap: () => _set(context, s, p), child: Text('Set exact', style: body(12.5, w: FontWeight.w800, color: C.leaf600))),
              ]),
            ],
          ]),
        ).rise(i);
      },
    );
    if (embedded) return SafeArea(child: Column(children: [Padding(padding: const EdgeInsets.fromLTRB(18, 18, 18, 8), child: Row(children: [Text('Inventory', style: display(32))])), Expanded(child: body0)]));
    return Scaffold(appBar: AppBar(title: const Text('Inventory')), body: body0);
  }

  void _set(BuildContext context, AppState s, Product p) {
    final c = TextEditingController(text: qtyText(p.stock));
    showSheet(context, 'Set stock · ${p.name}', (ctx) => Column(children: [
      Field('Stock (${p.unit})', ctrl: c, type: const TextInputType.numberWithOptions(decimal: true)),
      GButton('Save', icon: Icons.check_rounded, onTap: () {
        final v = double.tryParse(c.text);
        if (v != null) s.adjustStock(p.id, v - p.stock);
        Navigator.pop(ctx);
      }),
    ]));
  }

  Widget _kpi(String v, String l, Color c) => Panel(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Column(children: [Text(v, style: display(26, color: c)), Text(l, style: body(11.5, color: C.soft))]),
      );
}
