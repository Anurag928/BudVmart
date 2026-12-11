import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';
import 'product_detail.dart';

class ProductCard extends StatefulWidget {
  final Product product; final int index;
  const ProductCard(this.product, {super.key, this.index = 0});
  @override
  State<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard> {
  int sel = 0;
  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final s = context.watch<AppState>();
    if (p.tiers.isEmpty) return const SizedBox.shrink();
    final t = p.tiers[sel.clamp(0, p.tiers.length - 1)];
    final inCart = s.countOf(p.id);
    return Panel(
      padding: const EdgeInsets.all(10),
      onTap: () => go(context, ProductDetailScreen(p.id)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Stack(children: [
            Positioned.fill(child: ProductVisual(p, radius: 18)),
            if (p.offerPercent > 0)
              Positioned(left: 8, top: 8, child: Pill('${p.offerPercent}% OFF', bg: C.petal, fg: Colors.white)),
            Positioned(
              right: 6, top: 6,
              child: Press(
                onTap: () => s.toggleWish(p.id),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(.85), shape: BoxShape.circle),
                  child: Icon(s.wishlist.contains(p.id) ? Icons.favorite_rounded : Icons.favorite_border_rounded, size: 16,
                      color: s.wishlist.contains(p.id) ? C.petal : C.soft),
                ),
              ),
            ),
            if (p.out)
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(color: Colors.white.withOpacity(.7), borderRadius: BorderRadius.circular(18)),
                  child: Center(child: Text('Out of stock', style: body(13, w: FontWeight.w800, color: C.petal))),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 8),
        Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: body(14, w: FontWeight.w800)),
        Text(s.category(p.category)?.name ?? '', style: body(11.5, color: C.mute)),
        const SizedBox(height: 6),
        SizedBox(
          height: 26,
          child: ListView.separated(
            scrollDirection: Axis.horizontal, itemCount: p.tiers.length, separatorBuilder: (_, __) => const SizedBox(width: 5),
            itemBuilder: (_, i) => GestureDetector(
              onTap: () => setState(() => sel = i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(horizontal: 9), alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: i == sel ? C.leaf600 : C.leaf50, borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: i == sel ? C.leaf600 : C.leaf900.withOpacity(.1)),
                ),
                child: Text(p.tiers[i].label, style: body(10.5, w: FontWeight.w800, color: i == sel ? Colors.white : C.soft)),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (t.mrp != null) Text(inr(t.mrp!), style: body(11, color: C.mute).copyWith(decoration: TextDecoration.lineThrough)),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                transitionBuilder: (c, a) => FadeTransition(opacity: a, child: SlideTransition(position: Tween(begin: const Offset(0, .4), end: Offset.zero).animate(a), child: c)),
                child: Text(inr(t.price), key: ValueKey(t.price), style: body(17, w: FontWeight.w900, color: C.leaf800)),
              ),
            ]),
          ),
          Press(
            onTap: p.out ? null : () { s.addToCart(p.id, t.label); toast(context, '${p.name} · ${t.label} added'); },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(gradient: C.brand, borderRadius: BorderRadius.circular(14)),
              child: inCart > 0
                  ? Text('+ $inCart', style: body(13, w: FontWeight.w900, color: Colors.white))
                  : Text('Add', style: body(13, w: FontWeight.w900, color: Colors.white)),
            ),
          ),
        ]),
      ]),
    ).rise(widget.index % 8);
  }
}

class ProductGrid extends StatelessWidget {
  final List<Product> items;
  const ProductGrid(this.items, {super.key});
  @override
  Widget build(BuildContext context) => SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: .66),
        delegate: SliverChildBuilderDelegate((_, i) => ProductCard(items[i], index: i), childCount: items.length),
      );
}
