import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';

class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key});
  static const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final now = DateTime.now();
    final week = [for (var i = 6; i >= 0; i--) DateTime(now.year, now.month, now.day - i)];
    final rev = [for (final d in week) s.revenueOn(d)];
    final maxRev = rev.fold(1, (a, b) => b > a ? b : a);
    final del = s.delivered;
    final total = del.fold(0, (a, o) => a + o.total);
    final aov = del.isEmpty ? 0 : total ~/ del.length;
    final online = del.where((o) => o.payMethod == 'razorpay').fold(0, (a, o) => a + o.total);
    final cod = total - online;

    final qty = <String, double>{}; final names = <String, String>{};
    final cat = <String, int>{};
    for (final o in del) {
      for (final i in o.items) {
        qty[i.productId] = (qty[i.productId] ?? 0) + i.count;
        names[i.productId] = '${i.emoji} ${i.name}';
        final c = s.product(i.productId)?.category ?? 'other';
        cat[c] = (cat[c] ?? 0) + i.price * i.count;
      }
    }
    final top = qty.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final catTotal = cat.values.fold(0, (a, b) => a + b);

    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(18, 18, 18, 24), children: [
          Text('Analytics', style: display(32)).rise(0),
          Text('Delivered orders · last 7 days', style: body(13, color: C.soft)).rise(1),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: _kpi('Revenue', total, Icons.currency_rupee_rounded, prefix: '₹')),
            const SizedBox(width: 10), Expanded(child: _kpi('Orders', del.length, Icons.receipt_long_rounded)),
            const SizedBox(width: 10), Expanded(child: _kpi('Avg order', aov, Icons.shopping_basket_rounded, prefix: '₹')),
          ]).rise(2),
          const SectionTitle('Revenue by day'),
          Panel(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 14),
            child: SizedBox(
              height: 190,
              child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                      Text(rev[i] == 0 ? '' : '${(rev[i] / 100).round() / 10}k', style: body(10, w: FontWeight.w700, color: C.soft)),
                      const SizedBox(height: 4),
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: rev[i] / maxRev), duration: Duration(milliseconds: 700 + i * 90), curve: Curves.easeOutCubic,
                        builder: (_, v, __) => Container(
                          height: 130 * v + 4, margin: const EdgeInsets.symmetric(horizontal: 6),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: i == 6 ? const [C.leaf600, C.leaf300] : [C.leaf200, C.leaf100]),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(days[week[i].weekday - 1], style: body(11, w: FontWeight.w800, color: i == 6 ? C.leaf700 : C.mute)),
                    ]),
                  ),
              ]),
            ),
          ).rise(3),
          const SectionTitle('Payments'),
          Panel(
            child: Column(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(height: 14, child: Row(children: [
                  Expanded(flex: online == 0 ? 1 : online, child: Container(color: C.leaf500)),
                  Expanded(flex: cod == 0 ? 1 : cod, child: Container(color: C.marigold)),
                ])),
              ),
              const SizedBox(height: 12),
              Row(children: [
                _dot(C.leaf500, 'Online · ${inr(online)}'), const Spacer(), _dot(C.marigold, 'Cash · ${inr(cod)}'),
              ]),
            ]),
          ).rise(4),
          const SectionTitle('Top products'),
          Panel(
            child: top.isEmpty
                ? Text('No sales yet', style: body(13, color: C.soft))
                : Column(children: [
                    for (var i = 0; i < top.take(5).length; i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(children: [
                          Container(width: 26, height: 26, alignment: Alignment.center, decoration: BoxDecoration(color: i == 0 ? C.marigold : C.leaf100, shape: BoxShape.circle), child: Text('${i + 1}', style: body(12, w: FontWeight.w900))),
                          const SizedBox(width: 10),
                          Expanded(child: Text(names[top[i].key] ?? '', style: body(13.5, w: FontWeight.w700))),
                          Text('${top[i].value.round()} sold', style: body(12.5, w: FontWeight.w800, color: C.leaf700)),
                        ]),
                      ),
                  ]),
          ).rise(5),
          const SectionTitle('Sales by category'),
          Panel(
            child: Column(children: [
              for (final e in cat.entries)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(children: [
                    Row(children: [
                      Text(s.category(e.key)?.name ?? e.key, style: body(13, w: FontWeight.w700)), const Spacer(),
                      Text('${inr(e.value)} · ${catTotal == 0 ? 0 : (e.value * 100 / catTotal).round()}%', style: body(12, color: C.soft)),
                    ]),
                    const SizedBox(height: 6),
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: catTotal == 0 ? 0 : e.value / catTotal), duration: const Duration(milliseconds: 800), curve: Curves.easeOutCubic,
                      builder: (_, v, __) => ClipRRect(borderRadius: BorderRadius.circular(9), child: LinearProgressIndicator(value: v, minHeight: 8, backgroundColor: C.leaf100, color: C.leaf500)),
                    ),
                  ]),
                ),
            ]),
          ).rise(6),
        ]),
      ),
    );
  }

  Widget _dot(Color c, String t) => Row(children: [Container(width: 10, height: 10, decoration: BoxDecoration(color: c, shape: BoxShape.circle)), const SizedBox(width: 6), Text(t, style: body(12.5, w: FontWeight.w700))]);

  Widget _kpi(String l, int v, IconData i, {String prefix = ''}) => Panel(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(i, size: 18, color: C.leaf600), const SizedBox(height: 8),
          FittedBox(fit: BoxFit.scaleDown, child: AnimatedNumber(v, prefix: prefix, style: display(22, color: C.leaf800))),
          Text(l, style: body(11.5, color: C.soft)),
        ]),
      );
}
