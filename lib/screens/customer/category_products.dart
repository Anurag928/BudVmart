import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../widgets/common.dart';
import 'product_card.dart';

class CategoryProductsScreen extends StatefulWidget {
  final String slug;
  const CategoryProductsScreen(this.slug, {super.key});
  @override
  State<CategoryProductsScreen> createState() => _CategoryProductsScreenState();
}

class _CategoryProductsScreenState extends State<CategoryProductsScreen> {
  String sort = 'popular';
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final c = s.category(widget.slug);
    final items = s.inCategory(widget.slug);
    if (sort == 'low') items.sort((a, b) => a.fromPrice.compareTo(b.fromPrice));
    if (sort == 'high') items.sort((a, b) => b.fromPrice.compareTo(a.fromPrice));
    if (sort == 'offers') items.sort((a, b) => b.offerPercent.compareTo(a.offerPercent));
    return Scaffold(
      body: CustomScrollView(slivers: [
        SliverAppBar(
          pinned: true, expandedHeight: 150, backgroundColor: c == null ? C.leaf600 : Color(c.to),
          leading: IconButton(icon: const Icon(Icons.arrow_back_rounded, color: Colors.white), onPressed: () => Navigator.pop(context)),
          flexibleSpace: FlexibleSpaceBar(
            titlePadding: const EdgeInsets.fromLTRB(56, 0, 16, 14),
            title: Text(c?.name ?? 'Category', style: display(24, color: Colors.white)),
            background: Stack(fit: StackFit.expand, children: [
              Container(decoration: BoxDecoration(gradient: LinearGradient(colors: [Color(c?.from ?? 0xFFA9EABC), Color(c?.to ?? 0xFF3FC070)]))),
              if (c != null && c.image.isNotEmpty) AppImage(c.image),
              const Scrim(strength: .85),
            ]),
          ),
        ),
        SliverToBoxAdapter(
          child: SizedBox(
            height: 52,
            child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10), children: [
              for (final o in const [('popular', 'Popular'), ('low', 'Price: low'), ('high', 'Price: high'), ('offers', 'Best offers')])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Press(
                    onTap: () => setState(() => sort = o.$1),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200), padding: const EdgeInsets.symmetric(horizontal: 14), alignment: Alignment.center,
                      decoration: BoxDecoration(color: sort == o.$1 ? C.leaf600 : Colors.white, borderRadius: BorderRadius.circular(99), border: Border.all(color: C.leaf900.withOpacity(.08))),
                      child: Text(o.$2, style: body(12.5, w: FontWeight.w800, color: sort == o.$1 ? Colors.white : C.soft)),
                    ),
                  ),
                ),
            ]),
          ),
        ),
        if (items.isEmpty)
          const SliverFillRemaining(hasScrollBody: false, child: EmptyState('', 'Restocking soon', image: 'assets/img/cat_vegetables.jpg', hint: 'Nothing available in this category right now.'))
        else
          SliverPadding(padding: const EdgeInsets.fromLTRB(18, 4, 18, 110), sliver: ProductGrid(items)),
      ]),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: const CartBar(),
    );
  }
}
