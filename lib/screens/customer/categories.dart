import 'package:flutter/material.dart';
import '../../core/lang.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../widgets/common.dart';
import 'category_products.dart';

class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(18, 18, 18, 24), children: [
          Text(tr('Categories'), style: display(32)).rise(0),
          const SizedBox(height: 4),
          Text(tr('Everything picked fresh, sorted for you'), style: body(13.5, color: C.soft)).rise(1),
          const SizedBox(height: 18),
          GridView.builder(
            shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), itemCount: s.categories.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 14, crossAxisSpacing: 14, childAspectRatio: .95),
            itemBuilder: (_, i) {
              final c = s.categories[i];
              final n = s.inCategory(c.slug).length;
              return Press(
                onTap: () => go(context, CategoryProductsScreen(c.slug)),
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(c.from), Color(c.to)]),
                    boxShadow: [BoxShadow(color: Color(c.to).withOpacity(.35), blurRadius: 22, offset: const Offset(0, 10), spreadRadius: -8)],
                  ),
                  child: Stack(fit: StackFit.expand, children: [
                    if (c.image.isNotEmpty) AppImage(c.image),
                    const Scrim(strength: .8),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.end, children: [
                        Text(c.name, style: display(21, color: Colors.white)),
                        const SizedBox(height: 2),
                        Text('$n items · ${c.blurb}', style: body(11.5, color: Colors.white70)),
                      ]),
                    ),
                  ]),
                ),
              ).rise(i + 2);
            },
          ),
        ]),
      ),
    );
  }
}
