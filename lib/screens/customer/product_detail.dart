import 'package:flutter/material.dart';
import '../../core/lang.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../widgets/common.dart';
import '../../widgets/role_shell.dart';
import 'product_card.dart';
import 'subscriptions.dart';

class ProductDetailScreen extends StatefulWidget {
  final String id;
  const ProductDetailScreen(this.id, {super.key});
  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  int sel = 0, count = 1;
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final p = s.product(widget.id);
    if (p == null || p.tiers.isEmpty) return Scaffold(appBar: AppBar(), body: const EmptyState('🕵️', 'Product not found'));
    final t = p.tiers[sel.clamp(0, p.tiers.length - 1)];
    final related = s.inCategory(p.category).where((x) => x.id != p.id).take(6).toList();
    return Scaffold(
      body: Stack(children: [
        CustomScrollView(slivers: [
          SliverToBoxAdapter(
            child: Stack(children: [
              SizedBox(
                height: 340, width: double.infinity,
                child: ProductVisual(p, radius: 0, float: true),
              ),
              Positioned(
                top: 0, left: 0, right: 0,
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(children: [
                      _round(Icons.arrow_back_rounded, () => Navigator.pop(context)),
                      const Spacer(),
                      _round(s.wishlist.contains(p.id) ? Icons.favorite_rounded : Icons.favorite_border_rounded, () => s.toggleWish(p.id),
                          color: s.wishlist.contains(p.id) ? C.petal : C.ink),
                    ]),
                  ),
                ),
              ),
            ]),
          ),
          SliverToBoxAdapter(
            child: Transform.translate(
              offset: const Offset(0, -28),
              child: Container(
                padding: const EdgeInsets.fromLTRB(22, 24, 22, 30),
                decoration: const BoxDecoration(color: C.cream, borderRadius: BorderRadius.vertical(top: Radius.circular(36))),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Pill(s.category(p.category)?.name ?? p.category),
                    const SizedBox(width: 8),
                    if (p.offerPercent > 0) Pill('${p.offerPercent}% OFF', bg: C.petal, fg: Colors.white),
                    const Spacer(),
                    if (p.out) Pill(tr('Out of stock'), bg: Color(0x22F0476B), fg: C.petal)
                    else if (p.low) Pill('Only ${qtyText(p.stock)} ${p.unit} left', bg: C.marigold.withOpacity(.3), fg: const Color(0xFF8A5A00), icon: Icons.local_fire_department_rounded),
                  ]).rise(0),
                  const SizedBox(height: 12),
                  Text(p.name, style: display(32)).rise(1),
                  if (p.ratingCount > 0)
                    Row(children: [
                      for (var i = 1; i <= 5; i++) Icon(i <= p.rating.round() ? Icons.star_rounded : Icons.star_outline_rounded, size: 18, color: C.marigold),
                      const SizedBox(width: 6),
                      Text('${p.rating.toStringAsFixed(1)} · ${p.ratingCount} rating${p.ratingCount == 1 ? '' : 's'}', style: body(12.5, w: FontWeight.w700, color: C.soft)),
                    ]).rise(1),
                  const SizedBox(height: 8),
                  Text(p.description, style: body(14.5, color: C.soft)).rise(2),
                  const SizedBox(height: 22),
                  Text(tr('CHOOSE QUANTITY'), style: body(11, w: FontWeight.w800, color: C.soft)),
                  const SizedBox(height: 10),
                  Wrap(spacing: 10, runSpacing: 10, children: [
                    for (var i = 0; i < p.tiers.length; i++)
                      Press(
                        onTap: () => setState(() => sel = i),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220), curve: Curves.easeOutCubic,
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                          decoration: BoxDecoration(
                            color: i == sel ? C.leaf600 : Colors.white, borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: i == sel ? C.leaf600 : C.leaf900.withOpacity(.1)),
                            boxShadow: i == sel ? [BoxShadow(color: C.leaf600.withOpacity(.35), blurRadius: 16, offset: const Offset(0, 8), spreadRadius: -6)] : null,
                          ),
                          child: Column(children: [
                            Text(p.tiers[i].label, style: body(13.5, w: FontWeight.w800, color: i == sel ? Colors.white : C.ink)),
                            Text(inr(p.tiers[i].price), style: body(12, w: FontWeight.w700, color: i == sel ? Colors.white70 : C.leaf700)),
                          ]),
                        ),
                      ),
                  ]).rise(3),
                  const SizedBox(height: 22),
                  Row(children: [
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(tr('Total'), style: body(12, color: C.soft)),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        child: Text(inr(t.price * count), key: ValueKey(t.price * count), style: display(34, color: C.leaf800)),
                      ),
                      if (t.mrp != null) Text(inr(t.mrp! * count), style: body(12, color: C.mute).copyWith(decoration: TextDecoration.lineThrough)),
                    ]),
                    const Spacer(),
                    QtyStepper(value: count, onChanged: (v) => setState(() => count = v < 1 ? 1 : v)),
                  ]).rise(4),
                  if (const ['dairy', 'flowers'].contains(p.category) && !p.out) ...[
                    const SizedBox(height: 16),
                    Panel(
                      color: C.leaf50,
                      onTap: () => showSubscribeSheet(context, p, t),
                      child: Row(children: [
                        Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(gradient: C.brand, borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.event_repeat_rounded, color: Colors.white, size: 20)),
                        const SizedBox(width: 12),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(tr('Subscribe & get it every morning'), style: body(14, w: FontWeight.w800)),
                          Text(tr('Daily or alternate days · skip anytime'), style: body(12, color: C.soft)),
                        ])),
                        const Icon(Icons.chevron_right_rounded, color: C.leaf700),
                      ]),
                    ).rise(5),
                  ],
                  if (related.isNotEmpty) ...[
                    const SizedBox(height: 28),
                    SectionTitle(tr('You may also like')),
                    SizedBox(
                      height: 232,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal, clipBehavior: Clip.none, itemCount: related.length, separatorBuilder: (_, __) => const SizedBox(width: 12),
                        itemBuilder: (_, i) => SizedBox(width: 160, child: ProductCard(related[i], index: i)),
                      ),
                    ),
                  ],
                  const SizedBox(height: 90),
                ]),
              ),
            ),
          ),
        ]),
        Positioned(
          left: 0, right: 0, bottom: 0,
          child: Container(
            padding: EdgeInsets.fromLTRB(18, 12, 18, 12 + MediaQuery.of(context).padding.bottom),
            decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: C.leaf900.withOpacity(.1), blurRadius: 24, offset: const Offset(0, -6))]),
            child: Row(children: [
              if (s.countOf(p.id) > 0) ...[
                Expanded(child: SoftButton('Cart · ${s.countOf(p.id)}', icon: Icons.shopping_bag_rounded, onTap: () { Navigator.of(context).popUntil((r) => r.isFirst); shellTab.value = 3; })),
                const SizedBox(width: 10),
              ],
              Expanded(
                flex: 2,
                child: GButton(p.out ? 'Out of stock' : tr('Add to cart'), icon: Icons.add_shopping_cart_rounded,
                    onTap: p.out ? null : () { s.addToCart(p.id, t.label, count); toast(context, '$count × ${p.name} · ${t.label} added'); setState(() => count = 1); }),
              ),
            ]),
          ),
        ).animate().slideY(begin: 1, duration: 450.ms, curve: Curves.easeOutCubic),
      ]),
    );
  }

  Widget _round(IconData i, VoidCallback f, {Color color = C.ink}) => Press(
        onTap: f,
        child: Container(padding: const EdgeInsets.all(11), decoration: BoxDecoration(color: Colors.white.withOpacity(.9), shape: BoxShape.circle), child: Icon(i, size: 21, color: color)),
      );
}
