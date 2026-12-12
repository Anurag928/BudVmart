import 'package:flutter/material.dart';
import '../../core/lang.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';

/// Bottom sheet to start a repeating delivery for one product.
Future<void> showSubscribeSheet(BuildContext context, Product p, Tier t) => showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (_) => _SubscribeSheet(p, t),
    );

class _SubscribeSheet extends StatefulWidget {
  final Product p; final Tier t;
  const _SubscribeSheet(this.p, this.t);
  @override
  State<_SubscribeSheet> createState() => _SubscribeSheetState();
}

class _SubscribeSheetState extends State<_SubscribeSheet> {
  String freq = 'daily';
  int count = 1;

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    final p = widget.p, t = widget.t;
    final perMonth = t.price * count * (freq == 'daily' ? 30 : 15);
    return Container(
      padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + MediaQuery.of(context).viewInsets.bottom + MediaQuery.of(context).padding.bottom),
      decoration: const BoxDecoration(color: C.cream, borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Center(child: Container(width: 44, height: 5, decoration: BoxDecoration(color: C.leaf900.withOpacity(.15), borderRadius: BorderRadius.circular(9)))),
        const SizedBox(height: 16),
        Row(children: [
          PhotoThumb(p.image ?? '', size: 56, radius: 16, emoji: p.emoji), const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(tr('Subscribe'), style: display(24)),
            Text('${p.name} · ${t.label} · ${inr(t.price)}', style: body(13, color: C.soft)),
          ])),
        ]),
        const SizedBox(height: 18),
        Text(tr('How often?'), style: body(14, w: FontWeight.w800)),
        SizedBox(height: 8),
        Row(children: [
          for (final f in [('daily', tr('Every day')), ('alternate', tr('Every other day'))])
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: f.$1 == 'daily' ? 8 : 0),
                child: Press(
                  onTap: () => setState(() => freq = f.$1),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200), padding: const EdgeInsets.symmetric(vertical: 13), alignment: Alignment.center,
                    decoration: BoxDecoration(color: freq == f.$1 ? C.leaf600 : Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: C.leaf900.withOpacity(.08))),
                    child: Text(f.$2, style: body(13.5, w: FontWeight.w800, color: freq == f.$1 ? Colors.white : C.soft)),
                  ),
                ),
              ),
            ),
        ]),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: Text(tr('Quantity each delivery'), style: body(14, w: FontWeight.w800))),
          QtyStepper(value: count, onChanged: (v) => setState(() => count = v.clamp(1, 10))),
        ]),
        const SizedBox(height: 16),
        Panel(
          color: C.leaf50,
          child: Row(children: [
            const Icon(Icons.wb_twilight_rounded, color: C.leaf600), const SizedBox(width: 10),
            Expanded(child: Text('Delivered 6 – 8 AM, starting tomorrow. Pay cash on delivery. Skip or pause any day.', style: body(12.5, color: C.soft))),
          ]),
        ),
        const SizedBox(height: 10),
        Text('About ${inr(perMonth)} a month', style: body(13, w: FontWeight.w800, color: C.leaf800)),
        const SizedBox(height: 14),
        GButton(tr('Start subscription'), icon: Icons.event_repeat_rounded, onTap: () {
          if (s.address.line1.trim().isEmpty) { toast(context, 'Add your delivery address first', error: true); return; }
          s.saveSubscription(s.newSubscription(p.id, t.label, count, freq));
          Navigator.pop(context);
          toast(context, 'Subscribed! First delivery tomorrow morning 🥛');
        }),
      ]),
    );
  }
}

class MySubscriptionsScreen extends StatelessWidget {
  const MySubscriptionsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final list = s.mySubscriptions;
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    return Scaffold(
      appBar: AppBar(title: Text(tr('My subscriptions'))),
      body: list.isEmpty
          ? const EmptyState('', 'No subscriptions yet', image: 'assets/img/cat_dairy.jpg',
              hint: 'Open milk or any daily item and tap "Subscribe" to get it every morning.')
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 30), itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, i) {
                final x = list[i];
                final p = s.product(x.productId);
                final skipped = x.skips.contains(Subscription.day(tomorrow));
                return Panel(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      PhotoThumb(p?.image ?? '', size: 52, radius: 15, emoji: p?.emoji ?? '🥛'), const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(p?.name ?? 'Item no longer sold', style: body(15, w: FontWeight.w800)),
                        Text('${x.tier} × ${x.count} · ${x.frequency == 'daily' ? 'every day' : 'every other day'}', style: body(12.5, color: C.soft)),
                      ])),
                      Switch(value: x.active, onChanged: (v) { x.active = v; s.saveSubscription(x); toast(context, v ? 'Subscription resumed' : 'Subscription paused'); }),
                    ]),
                    const SizedBox(height: 10),
                    Row(children: [
                      Expanded(
                        child: Text(
                          !x.active ? 'Paused' : x.dueOn(tomorrow) ? 'Next delivery: tomorrow 6 – 8 AM' : skipped ? 'Tomorrow skipped' : 'No delivery tomorrow',
                          style: body(12.5, w: FontWeight.w700, color: x.active && !skipped ? C.leaf700 : C.petal),
                        ),
                      ),
                      if (x.active && (x.dueOn(tomorrow) || skipped))
                        TextButton(
                          onPressed: () => s.toggleSkip(x, tomorrow),
                          child: Text(skipped ? 'Undo skip' : 'Skip tomorrow', style: body(13, w: FontWeight.w800, color: C.leaf700)),
                        ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded, color: C.petal),
                        onPressed: () async {
                          if (await confirm(context, 'Cancel subscription?', 'You will stop getting ${p?.name ?? 'this item'}.', yes: 'Cancel it')) {
                            s.deleteSubscription(x.id);
                          }
                        },
                      ),
                    ]),
                  ]),
                ).rise(i);
              },
            ),
    );
  }
}

/// Owner / staff: who gets what tomorrow, and a button that turns it into orders.
class SubscriptionsAdminScreen extends StatelessWidget {
  const SubscriptionsAdminScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final today = DateTime.now();
    final tomorrow = today.add(const Duration(days: 1));
    final dueToday = s.dueOn(today), dueTomorrow = s.dueOn(tomorrow);
    final totals = <String, int>{};
    for (final x in s.subscriptions.where((x) => x.dueOn(tomorrow))) {
      final k = '${s.product(x.productId)?.name ?? x.productId} · ${x.tier}';
      totals[k] = (totals[k] ?? 0) + x.count;
    }
    Widget make(String label, DateTime d, int n) => GButton(
          n == 0 ? '$label orders created' : 'Create $n order${n == 1 ? '' : 's'} for $label',
          icon: Icons.playlist_add_check_rounded,
          onTap: n == 0 ? null : () {
            final made = s.makeSubscriptionOrders(d);
            toast(context, '$made order${made == 1 ? '' : 's'} created');
          },
        );
    return Scaffold(
      appBar: AppBar(title: const Text('Subscriptions')),
      body: ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 30), children: [
        Row(children: [
          Expanded(child: Panel(child: Column(children: [Text('${s.subscriptions.where((x) => x.active).length}', style: display(28, color: C.leaf800)), Text('Active', style: body(12, color: C.soft))]))),
          const SizedBox(width: 12),
          Expanded(child: Panel(child: Column(children: [Text('${s.subscriptions.where((x) => x.dueOn(tomorrow)).length}', style: display(28, color: C.leaf800)), Text('Due tomorrow', style: body(12, color: C.soft))]))),
        ]).rise(0),
        const SectionTitle('Pack for tomorrow morning'),
        Panel(
          child: totals.isEmpty
              ? Text('Nothing due tomorrow', style: body(13, color: C.soft))
              : Column(children: [
                  for (final e in totals.entries)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(children: [Expanded(child: Text(e.key, style: body(14, w: FontWeight.w700))), Text('× ${e.value}', style: body(14, w: FontWeight.w900, color: C.leaf800))]),
                    ),
                ]),
        ).rise(1),
        const SizedBox(height: 14),
        if (dueToday.isNotEmpty) ...[make('today', today, dueToday.length), const SizedBox(height: 10)],
        make('tomorrow', tomorrow, dueTomorrow.length),
        const SizedBox(height: 6),
        Text('Orders appear in Orders as "Confirmed", ready to pack and assign to a rider.', style: body(12, color: C.mute)),
        const SectionTitle('All subscribers'),
        for (final (i, x) in s.subscriptions.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Panel(
              child: Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(x.customerName, style: body(14.5, w: FontWeight.w800)),
                  Text('${s.product(x.productId)?.name ?? '?'} · ${x.tier} × ${x.count} · ${x.frequency == 'daily' ? 'daily' : 'alternate days'}', style: body(12.5, color: C.soft)),
                  Text(x.address.full, maxLines: 1, overflow: TextOverflow.ellipsis, style: body(12, color: C.mute)),
                ])),
                Pill(x.active ? 'Active' : 'Paused', bg: x.active ? C.leaf100 : C.petal.withOpacity(.12), fg: x.active ? C.leaf800 : C.petal),
              ]),
            ).rise(i),
          ),
      ]),
    );
  }
}
