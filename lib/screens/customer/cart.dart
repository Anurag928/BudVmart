import 'package:flutter/material.dart';
import '../../core/lang.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../widgets/common.dart';
import '../../widgets/role_shell.dart';
import 'checkout.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final t = s.totals();
    return Scaffold(
      body: SafeArea(
        child: t.lines.isEmpty
            ? EmptyState('', 'Your basket is empty', image: 'assets/img/hero.jpg', hint: 'Add something fresh and it will show up here.',
                action: GButton(tr('Start shopping'), expand: false, icon: Icons.storefront_rounded, onTap: () => shellTab.value = 0))
            : Column(children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 6),
                  child: Row(children: [
                    Text(tr('My cart'), style: display(32)),
                    const Spacer(),
                    Pill('${s.cartCount} items', icon: Icons.shopping_bag_rounded),
                  ]),
                ),
                Expanded(
                  child: ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 16), children: [
                    for (var i = 0; i < t.lines.length; i++)
                      Dismissible(
                        key: ValueKey('${t.lines[i].line.productId}${t.lines[i].line.tier}'),
                        direction: DismissDirection.endToStart,
                        onDismissed: (_) => s.setCount(t.lines[i].line.productId, t.lines[i].line.tier, 0),
                        background: Container(
                          margin: const EdgeInsets.only(bottom: 12), alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 24),
                          decoration: BoxDecoration(color: C.petal.withOpacity(.15), borderRadius: BorderRadius.circular(24)),
                          child: const Icon(Icons.delete_outline_rounded, color: C.petal),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Panel(
                            padding: const EdgeInsets.all(10),
                            child: Row(children: [
                              SizedBox(width: 72, height: 72, child: ProductVisual(t.lines[i].product, radius: 18, float: false)),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(t.lines[i].product.name, style: body(15, w: FontWeight.w800), maxLines: 1, overflow: TextOverflow.ellipsis),
                                  Text(t.lines[i].tier.label, style: body(12, color: C.soft)),
                                  const SizedBox(height: 6),
                                  Text(inr(t.lines[i].total), style: body(16, w: FontWeight.w900, color: C.leaf800)),
                                ]),
                              ),
                              QtyStepper(compact: true, value: t.lines[i].line.count, onChanged: (v) => s.setCount(t.lines[i].line.productId, t.lines[i].line.tier, v)),
                            ]),
                          ),
                        ).rise(i),
                      ),
                    const SizedBox(height: 4),
                    _freeBar(t, s),
                    const SizedBox(height: 12),
                    Panel(
                      child: Column(children: [
                        _row(tr('Subtotal'), inr(t.subtotal)),
                        if (t.discount > 0) _row(tr('You save'), '− ${inr(t.discount)}', color: C.leaf600),
                        _row(tr('Delivery'), t.free ? 'FREE' : inr(t.deliveryFee), color: t.free ? C.leaf600 : null),
                        const Divider(height: 22),
                        _row(tr('Total'), inr(t.total), big: true),
                      ]),
                    ),
                  ]),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
                  decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: C.leaf900.withOpacity(.08), blurRadius: 20, offset: const Offset(0, -6))]),
                  child: GButton('Checkout · ${inr(t.total)}', icon: Icons.arrow_forward_rounded, onTap: () => go(context, const CheckoutScreen())),
                ),
              ]),
      ),
    );
  }

  Widget _freeBar(CartTotals t, AppState s) {
    final need = s.settings.freeAbove - t.subtotal;
    final pct = (t.subtotal / s.settings.freeAbove).clamp(0.0, 1.0);
    return Panel(
      color: C.leaf50,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Text('🛵', style: TextStyle(fontSize: 20)), const SizedBox(width: 8),
          Expanded(child: Text(need > 0 ? 'Add ${inr(need)} more for free delivery' : 'You unlocked free delivery 🎉', style: body(13, w: FontWeight.w800, color: C.leaf800))),
        ]),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(9),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: pct), duration: const Duration(milliseconds: 600), curve: Curves.easeOutCubic,
            builder: (_, v, __) => LinearProgressIndicator(value: v, minHeight: 8, backgroundColor: C.leaf200.withOpacity(.5), color: C.leaf500),
          ),
        ),
      ]),
    );
  }

  Widget _row(String a, String b, {bool big = false, Color? color}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(a, style: big ? body(16, w: FontWeight.w800) : body(13.5, color: C.soft)),
          Text(b, style: big ? display(24, color: C.leaf800) : body(14, w: FontWeight.w800, color: color ?? C.ink)),
        ]),
      );
}
