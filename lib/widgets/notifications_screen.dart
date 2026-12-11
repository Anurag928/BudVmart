import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../data/app_state.dart';
import 'common.dart';

/// Shared by all four roles; shows notices addressed to the signed-in user.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void dispose() {
    // mark as read when leaving
    WidgetsBinding.instance.addPostFrameCallback((_) {});
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final list = s.myNotices;
    const icons = {'order': ('📦', C.leaf100), 'offer': ('🏷️', Color(0x33FFBE3B)), 'stock': ('⚠️', Color(0x33F0476B)), 'system': ('🔔', C.leaf100)};
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications'), actions: [
        if (s.unread > 0) TextButton(onPressed: s.markAllRead, child: Text('Mark all read', style: body(13, w: FontWeight.w800, color: C.leaf700))),
      ]),
      body: list.isEmpty
          ? const EmptyState('🔔', 'All caught up', hint: 'Order updates and offers will appear here.')
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 24), itemCount: list.length, separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final n = list[i];
                final ic = icons[n.kind] ?? icons['system']!;
                return Panel(
                  color: n.read ? Colors.white : C.leaf50,
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(width: 42, height: 42, alignment: Alignment.center, decoration: BoxDecoration(color: ic.$2, borderRadius: BorderRadius.circular(14)), child: Text(ic.$1, style: const TextStyle(fontSize: 20))),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Expanded(child: Text(n.title, style: body(14.5, w: FontWeight.w800))),
                        if (!n.read) Container(width: 8, height: 8, decoration: const BoxDecoration(color: C.petal, shape: BoxShape.circle)),
                      ]),
                      Text(n.body, style: body(13, color: C.soft)),
                      const SizedBox(height: 4),
                      Text(ago(n.at), style: body(11.5, color: C.mute)),
                    ])),
                  ]),
                ).rise(i);
              },
            ),
    );
  }
}
