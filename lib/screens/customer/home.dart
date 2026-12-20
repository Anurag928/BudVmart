import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/lang.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';
import '../../widgets/notifications_screen.dart';
import 'category_products.dart';
import 'product_card.dart';
import 'product_detail.dart';
import 'profile.dart';
import 'search.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final featured = s.shelf.where((p) => p.featured).toList();
    final offers = s.shelf.where((p) => p.offerPercent > 0).toList();
    final first = s.customerName.split(' ').first;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(physics: const BouncingScrollPhysics(), slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  ClipRRect(borderRadius: BorderRadius.circular(9), child: Image.asset('assets/logo/logo.png', width: 30, height: 30, filterQuality: FilterQuality.high)),
                  const SizedBox(width: 8),
                  Text.rich(TextSpan(children: [
                    TextSpan(text: 'Budv', style: display(21, color: C.leaf800, w: FontWeight.w800)),
                    TextSpan(text: 'Mart', style: display(21, color: const Color(0xFFFF6A13), w: FontWeight.w800)),
                  ])),
                ]).animate().fadeIn(duration: 400.ms).slideX(begin: -.06),
                const SizedBox(height: 12),
                Row(children: [
                Press(
                  onTap: () => go(context, const ProfileScreen()),
                  child: Container(
                    width: 46, height: 46, alignment: Alignment.center,
                    decoration: const BoxDecoration(gradient: C.brand, shape: BoxShape.circle),
                    child: Text(first.isEmpty ? 'G' : first[0].toUpperCase(), style: display(20, color: Colors.white)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Hello, $first 👋', style: body(12.5, color: C.soft)),
                    Row(children: [
                      const Icon(Icons.location_on_rounded, size: 16, color: C.leaf600),
                      const SizedBox(width: 2),
                      Flexible(child: Text('${s.address.area}, ${s.address.pincode}', overflow: TextOverflow.ellipsis, style: body(15, w: FontWeight.w800))),
                      const Icon(Icons.expand_more_rounded, size: 18),
                    ]),
                  ]),
                ),
                Press(
                  onTap: () => go(context, const NotificationsScreen()),
                  child: Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: softShadow(.12)),
                    child: Badge(isLabelVisible: s.unread > 0, label: Text('${s.unread}'), backgroundColor: C.petal,
                        child: const Icon(Icons.notifications_none_rounded, size: 22)),
                  ),
                ),
                ]),
              ]),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
              child: Press(
                onTap: () => go(context, const SearchScreen()),
                scale: .98,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: softShadow(.14)),
                  child: Row(children: [
                    const Icon(Icons.search_rounded, color: C.leaf600),
                    const SizedBox(width: 10),
                    Expanded(child: Text(tr('Search tomatoes, mangoes, roses…'), maxLines: 1, overflow: TextOverflow.ellipsis, style: body(14, color: C.mute))),
                  ]),
                ),
              ),
            ).rise(1),
          ),
          if (!s.settings.storeOpen)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 8),
                child: Panel(color: C.petal.withOpacity(.1), child: Row(children: [
                  const Icon(Icons.nightlight_round, color: C.petal), const SizedBox(width: 10),
                  Expanded(child: Text('The store is closed right now. You can browse, but orders open soon.', style: body(13, w: FontWeight.w700, color: C.petal))),
                ])),
              ),
            ),
          SliverToBoxAdapter(child: BannerCarousel(banners: s.banners.where((b) => b.active).toList()).rise(2)),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
              child: SectionTitle(tr('Shop by category'), trailing: Text('${s.categories.length} categories', style: body(12, color: C.mute))),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 112,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 18), scrollDirection: Axis.horizontal,
                itemCount: s.categories.length, separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (_, i) => CategoryTile(s.categories[i]).rise(i),
              ),
            ),
          ),
          if (s.usuals.isNotEmpty) ...[
            SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.fromLTRB(18, 18, 18, 0), child: SectionTitle(tr('Your usuals'), trailing: Pill(tr('Buy again'), icon: Icons.replay_rounded)))),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 232,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 18), scrollDirection: Axis.horizontal,
                  itemCount: s.usuals.length, separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, i) => SizedBox(width: 168, child: FeaturedCard(s.usuals[i])).rise(i),
                ),
              ),
            ),
          ],
          if (featured.isNotEmpty) ...[
            SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.fromLTRB(18, 18, 18, 0), child: SectionTitle(tr('Bestsellers today')))),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 232,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 18), scrollDirection: Axis.horizontal,
                  itemCount: featured.length, separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, i) => SizedBox(width: 168, child: FeaturedCard(featured[i])).rise(i),
                ),
              ),
            ),
          ],
          if (offers.isNotEmpty) ...[
            SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.fromLTRB(18, 18, 18, 0), child: SectionTitle(tr('Fresh picks & pantry'), trailing: Pill(tr('Updated live'), icon: Icons.bolt_rounded)))),
            SliverPadding(padding: const EdgeInsets.symmetric(horizontal: 18), sliver: ProductGrid(offers)),
          ],
          SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.fromLTRB(18, 18, 18, 0), child: SectionTitle(tr('Everything fresh')))),
          SliverPadding(padding: const EdgeInsets.fromLTRB(18, 0, 18, 110), sliver: ProductGrid(s.shelf)),
        ]),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: const CartBar(),
    );
  }
}

class BannerCarousel extends StatefulWidget {
  final List<PromoBanner> banners;
  const BannerCarousel({super.key, required this.banners});
  @override
  State<BannerCarousel> createState() => _BannerCarouselState();
}

class _BannerCarouselState extends State<BannerCarousel> {
  final ctrl = PageController(viewportFraction: .92);
  int page = 0;
  Timer? timer;
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!ctrl.hasClients || widget.banners.length < 2) return;
      ctrl.animateToPage((page + 1) % widget.banners.length, duration: const Duration(milliseconds: 600), curve: Curves.easeInOutCubic);
    });
  }
  @override
  void dispose() { timer?.cancel(); ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final bs = widget.banners;
    if (bs.isEmpty) return const SizedBox.shrink();
    return Column(children: [
      SizedBox(
        height: 156,
        child: PageView.builder(
          controller: ctrl, itemCount: bs.length, onPageChanged: (i) => setState(() => page = i),
          itemBuilder: (_, i) {
            final b = bs[i];
            return AnimatedBuilder(
              animation: ctrl,
              builder: (_, child) {
                double v = 1;
                if (ctrl.position.haveDimensions) v = (1 - ((ctrl.page ?? 0) - i).abs() * .06).clamp(.9, 1.0);
                return Transform.scale(scale: v, child: child);
              },
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 5),
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(b.from), Color(b.to)]),
                  boxShadow: [BoxShadow(color: Color(b.to).withOpacity(.4), blurRadius: 24, offset: const Offset(0, 12), spreadRadius: -8)],
                ),
                child: Stack(fit: StackFit.expand, children: [
                  if (b.image.isNotEmpty) AppImage(b.image),
                  DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.centerLeft, end: Alignment.centerRight,
                      colors: [C.leaf950.withOpacity(.82), C.leaf950.withOpacity(.15)]))),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text(b.title, style: display(26, color: Colors.white)),
                      const SizedBox(height: 6),
                      SizedBox(width: 190, child: Text(b.subtitle, style: body(13, color: Colors.white.withOpacity(.92)))),
                    ]),
                  ),
                ]),
              ),
            );
          },
        ),
      ),
      const SizedBox(height: 10),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var i = 0; i < bs.length; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 250), margin: const EdgeInsets.symmetric(horizontal: 3),
            width: i == page ? 22 : 7, height: 7,
            decoration: BoxDecoration(color: i == page ? C.leaf600 : C.leaf200, borderRadius: BorderRadius.circular(9)),
          ),
      ]),
    ]);
  }
}

class CategoryTile extends StatelessWidget {
  final ShopCategory c;
  const CategoryTile(this.c, {super.key});
  @override
  Widget build(BuildContext context) => Press(
        onTap: () => go(context, CategoryProductsScreen(c.slug)),
        child: Container(
          width: 104,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(c.from), Color(c.to)]),
            boxShadow: softShadow(.18),
          ),
          child: Stack(fit: StackFit.expand, children: [
            if (c.image.isNotEmpty) AppImage(c.image),
            const Scrim(strength: .78),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(mainAxisAlignment: MainAxisAlignment.end, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(c.name, style: body(13, w: FontWeight.w800, color: Colors.white), maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(c.blurb, style: body(10, color: Colors.white70), maxLines: 1, overflow: TextOverflow.ellipsis),
              ]),
            ),
          ]),
        ),
      );
}

class FeaturedCard extends StatelessWidget {
  final Product p;
  const FeaturedCard(this.p, {super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final t = p.tiers.first;
    final inCart = s.countFor(p.id, t.label);
    return Panel(
      padding: const EdgeInsets.all(10),
      onTap: () => go(context, ProductDetailScreen(p.id)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: SizedBox(width: double.infinity, child: ProductVisual(p, radius: 18))),
        const SizedBox(height: 8),
        Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: body(14, w: FontWeight.w800)),
        Row(children: [
          Expanded(child: Text(inCart > 0 ? inr(t.price) : '${inr(t.price)} · ${t.label}', maxLines: 1, overflow: TextOverflow.ellipsis, style: body(12.5, w: FontWeight.w700, color: C.leaf700))),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            transitionBuilder: (c, a) => ScaleTransition(scale: a, child: FadeTransition(opacity: a, child: c)),
            child: inCart > 0
                ? MiniStepper(key: const ValueKey('step'), value: inCart, onChanged: (n) => s.setCount(p.id, t.label, n))
                : Press(
                    key: const ValueKey('add'),
                    onTap: p.out ? null : () => s.addToCart(p.id, t.label),
                    child: Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(gradient: C.brand, borderRadius: BorderRadius.circular(11)),
                      child: const Icon(Icons.add_rounded, color: Colors.white, size: 18),
                    ),
                  ),
          ),
        ]),
      ]),
    );
  }
}
