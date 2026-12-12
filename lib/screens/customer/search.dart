import 'package:flutter/material.dart';
import '../../core/lang.dart';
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
    final res = s.search(q, cat: cat);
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
                  textInputAction: TextInputAction.search, onSubmitted: s.rememberSearch,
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
            child: q.trim().isEmpty && cat.isEmpty
                ? _discover(s)
                : res.isEmpty
                    ? EmptyState('', 'Nothing found', image: 'assets/img/cat_groceries.jpg', hint: 'No match for "$q". Try another word.')
                    : NotificationListener<ScrollStartNotification>(
                        onNotification: (_) { s.rememberSearch(q); FocusScope.of(context).unfocus(); return false; },
                        child: CustomScrollView(slivers: [
                          SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.fromLTRB(20, 6, 20, 4), child: Text('${res.length} result${res.length == 1 ? '' : 's'}', style: body(12.5, w: FontWeight.w700, color: C.soft)))),
                          SliverPadding(padding: const EdgeInsets.fromLTRB(18, 8, 18, 110), sliver: ProductGrid(res)),
                        ]),
                      ),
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

  void _use(String v) {
    ctrl.text = v;
    ctrl.selection = TextSelection.collapsed(offset: v.length);
    setState(() => q = v);
    context.read<AppState>().rememberSearch(v);
  }

  Widget _discover(AppState s) => ListView(padding: const EdgeInsets.fromLTRB(18, 10, 18, 110), children: [
        if (s.recentSearches.isNotEmpty) ...[
          Row(children: [
            Text(tr('Recent searches'), style: body(15, w: FontWeight.w800)), const Spacer(),
            TextButton(onPressed: s.clearSearches, child: Text(tr('Clear'), style: body(13, w: FontWeight.w800, color: C.leaf700))),
          ]),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final r in s.recentSearches)
              Press(
                onTap: () => _use(r),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(99), border: Border.all(color: C.leaf900.withOpacity(.08))),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.history_rounded, size: 16, color: C.mute), const SizedBox(width: 6), Text(r, style: body(13, w: FontWeight.w700)),
                  ]),
                ),
              ),
          ]),
          const SizedBox(height: 22),
        ],
        Text(tr('Popular right now'), style: body(15, w: FontWeight.w800)),
        const SizedBox(height: 10),
        for (final (i, p) in s.popular.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Panel(
              padding: const EdgeInsets.all(8),
              onTap: () => _use(p.name),
              child: Row(children: [
                PhotoThumb(p.image ?? '', size: 44, radius: 12, emoji: p.emoji), const SizedBox(width: 12),
                Expanded(child: Text(p.name, style: body(14, w: FontWeight.w800))),
                const Icon(Icons.trending_up_rounded, color: C.leaf600, size: 20), const SizedBox(width: 6),
              ]),
            ).rise(i),
          ),
      ]);
}
