import 'package:flutter/material.dart';
import '../../core/lang.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';
import '../../widgets/role_shell.dart';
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
    final inCart = s.countFor(p.id, t.label);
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
                  child: Center(child: Text(tr('Out of stock'), style: body(13, w: FontWeight.w800, color: C.petal))),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 8),
        Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: body(14, w: FontWeight.w800)),
        Row(children: [
          Flexible(child: Text(s.category(p.category)?.name ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: body(11.5, color: C.mute))),
          if (p.ratingCount > 0) ...[
            const SizedBox(width: 6),
            const Icon(Icons.star_rounded, size: 13, color: C.marigold),
            Text(' ${p.rating.toStringAsFixed(1)}', style: body(11.5, w: FontWeight.w800, color: C.soft)),
          ],
        ]),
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
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            transitionBuilder: (c, a) => ScaleTransition(scale: a, child: FadeTransition(opacity: a, child: c)),
            child: inCart > 0
                ? MiniStepper(
                    key: const ValueKey('step'), value: inCart,
                    onChanged: (n) => s.setCount(p.id, t.label, n),
                  )
                : Press(
                    key: const ValueKey('add'),
                    onTap: p.out ? null : () => s.addToCart(p.id, t.label),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                      decoration: BoxDecoration(gradient: C.brand, borderRadius: BorderRadius.circular(14)),
                      child: Text(p.out ? 'Sold out' : tr('Add'), style: body(13, w: FontWeight.w900, color: Colors.white)),
                    ),
                  ),
          ),
        ]),
      ]),
    ).rise(widget.index);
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


/// Compact − count + control used on product cards once an item is in the cart.
class MiniStepper extends StatelessWidget {
  final int value; final ValueChanged<int> onChanged;
  const MiniStepper({super.key, required this.value, required this.onChanged});
  @override
  Widget build(BuildContext context) {
    Widget b(IconData i, int n) => Press(
          onTap: () => onChanged(n),
          child: SizedBox(width: 30, height: 34, child: Icon(i, color: Colors.white, size: 18)),
        );
    return Container(
      decoration: BoxDecoration(gradient: C.brand, borderRadius: BorderRadius.circular(14)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        b(Icons.remove_rounded, value - 1),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          transitionBuilder: (c, a) => SlideTransition(
            position: Tween(begin: const Offset(0, .5), end: Offset.zero).animate(a),
            child: FadeTransition(opacity: a, child: c),
          ),
          child: SizedBox(
            key: ValueKey(value), width: 22,
            child: Text('$value', textAlign: TextAlign.center, style: body(14, w: FontWeight.w900, color: Colors.white)),
          ),
        ),
        b(Icons.add_rounded, value + 1),
      ]),
    );
  }
}

/// Floating "N items · ₹X  View cart" bar shown on any shopping screen while the cart has items.
class CartBar extends StatelessWidget {
  const CartBar({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final show = s.cartCount > 0;
    return AnimatedSlide(
      offset: show ? Offset.zero : const Offset(0, 1.6),
      duration: const Duration(milliseconds: 380), curve: show ? Curves.easeOutBack : Curves.easeIn,
      child: AnimatedOpacity(
        opacity: show ? 1 : 0, duration: const Duration(milliseconds: 250),
        child: IgnorePointer(
          ignoring: !show,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Press(
              onTap: () {
                Navigator.of(context).popUntil((r) => r.isFirst);
                shellTab.value = 3;
              },
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 10, 16, 10),
                decoration: BoxDecoration(
                  gradient: C.brand, borderRadius: BorderRadius.circular(20),
                  boxShadow: [BoxShadow(color: C.leaf600.withOpacity(.45), blurRadius: 24, offset: const Offset(0, 10), spreadRadius: -6)],
                ),
                child: Row(children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: Colors.white.withOpacity(.18), borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.shopping_bag_rounded, color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                      Text('${s.cartCount} item${s.cartCount == 1 ? '' : 's'}', style: body(12, w: FontWeight.w700, color: Colors.white.withOpacity(.85))),
                      Text(inr(s.totals().subtotal), style: body(16, w: FontWeight.w900, color: Colors.white)),
                    ]),
                  ),
                  Text(tr('View cart'), style: body(14, w: FontWeight.w800, color: Colors.white)),
                  const SizedBox(width: 6),
                  const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 18),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
