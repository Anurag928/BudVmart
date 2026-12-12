import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../widgets/common.dart';
import 'product_card.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final ctrl = TextEditingController();
  String q = '', cat = '';
  @override
  void dispose() { ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final res = s.shelf.where((p) {
      final m = p.name.toLowerCase().contains(q.toLowerCase()) || p.description.toLowerCase().contains(q.toLowerCase());
      return m && (cat.isEmpty || p.category == cat);
    }).toList();
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 18, 4),
            child: Row(children: [
              IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_rounded)),
              Expanded(
                child: TextField(
                  controller: ctrl, autofocus: true, onChanged: (v) => setState(() => q = v),
                  decoration: InputDecoration(
                    hintText: 'Search products', prefixIcon: const Icon(Icons.search_rounded, color: C.leaf600),
                    suffixIcon: q.isEmpty ? null : IconButton(icon: const Icon(Icons.close_rounded), onPressed: () { ctrl.clear(); setState(() => q = ''); }),
                  ),
                ),
              ),
            ]),
          ),
          SizedBox(
            height: 46,
            child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6), children: [
              _chip('All', cat.isEmpty, () => setState(() => cat = '')),
              for (final c in s.categories) _chip('${c.emoji} ${c.name}', cat == c.slug, () => setState(() => cat = c.slug)),
            ]),
          ),
          Expanded(
            child: res.isEmpty
                ? EmptyState('', 'Nothing found', image: 'assets/img/cat_groceries.jpg', hint: q.isEmpty ? 'Try a product or category' : 'No match for "$q". Try another word.')
                : CustomScrollView(slivers: [
                    SliverPadding(padding: const EdgeInsets.fromLTRB(18, 8, 18, 110), sliver: ProductGrid(res)),
                  ]),
          ),
        ]),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: const CartBar(),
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
