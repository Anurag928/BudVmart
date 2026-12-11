import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../widgets/common.dart';
import 'product_form.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});
  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  String q = '', cat = '';
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final can = s.session?.role == 'owner' || (s.me?.products ?? false);
    final list = s.products.where((p) => p.name.toLowerCase().contains(q.toLowerCase()) && (cat.isEmpty || p.category == cat)).toList();
    return Scaffold(
      floatingActionButton: can
          ? Press(
              onTap: () => go(context, const ProductForm()),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                decoration: BoxDecoration(gradient: C.brand, borderRadius: BorderRadius.circular(22), boxShadow: [BoxShadow(color: C.leaf600.withOpacity(.4), blurRadius: 22, offset: const Offset(0, 10), spreadRadius: -6)]),
                child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.add_rounded, color: Colors.white), const SizedBox(width: 6), Text('Add product', style: body(14, w: FontWeight.w800, color: Colors.white))]),
              ),
            )
          : null,
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [Text('Products', style: display(32)), const Spacer(), Pill('${s.products.length} items')]),
              const SizedBox(height: 12),
              TextField(onChanged: (v) => setState(() => q = v), decoration: const InputDecoration(hintText: 'Search products', prefixIcon: Icon(Icons.search_rounded, color: C.leaf600))),
            ]),
          ),
          SizedBox(
            height: 46,
            child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4), children: [
              _chip('All', cat.isEmpty, () => setState(() => cat = '')),
              for (final c in s.categories) _chip('${c.emoji} ${c.name}', cat == c.slug, () => setState(() => cat = c.slug)),
            ]),
          ),
          Expanded(
            child: list.isEmpty
                ? const EmptyState('🌱', 'No products found')
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(18, 10, 18, 90), itemCount: list.length, separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final p = list[i];
                      return Panel(
                        padding: const EdgeInsets.all(10),
                        onTap: can ? () => go(context, ProductForm(editId: p.id)) : null,
                        child: Row(children: [
                          SizedBox(width: 62, height: 62, child: ProductVisual(p, radius: 18, float: false)), const SizedBox(width: 12),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(p.name, style: body(14.5, w: FontWeight.w800), maxLines: 1, overflow: TextOverflow.ellipsis),
                            Text('${s.category(p.category)?.name ?? ''} · from ${inr(p.fromPrice)}', style: body(12, color: C.soft)),
                            const SizedBox(height: 4),
                            Row(children: [
                              Pill(p.out ? 'Out' : '${qtyText(p.stock)} ${p.unit}', bg: p.low ? C.petal.withOpacity(.12) : C.leaf100, fg: p.low ? C.petal : C.leaf800),
                              if (p.featured) ...[const SizedBox(width: 6), const Pill('Featured', bg: Color(0x33FFBE3B), fg: Color(0xFF8A5A00))],
                            ]),
                          ])),
                          Column(children: [
                            Switch(value: p.available, onChanged: can ? (v) { p.available = v; s.saveProduct(p); } : null),
                            Text(p.available ? 'Live' : 'Hidden', style: body(10.5, w: FontWeight.w800, color: p.available ? C.leaf600 : C.mute)),
                          ]),
                        ]),
                      ).rise(i);
                    },
                  ),
          ),
        ]),
      ),
    );
  }

  Widget _chip(String t, bool on, VoidCallback f) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Press(
          onTap: f,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200), padding: const EdgeInsets.symmetric(horizontal: 14), alignment: Alignment.center,
            decoration: BoxDecoration(color: on ? C.leaf600 : Colors.white, borderRadius: BorderRadius.circular(99), border: Border.all(color: C.leaf900.withOpacity(.08))),
            child: Text(t, style: body(12.5, w: FontWeight.w800, color: on ? Colors.white : C.soft)),
          ),
        ),
      );
}
