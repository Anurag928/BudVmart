import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../widgets/common.dart';

/// Owner writes one message and every customer gets it as a phone notification.
class BroadcastScreen extends StatefulWidget {
  const BroadcastScreen({super.key});
  @override
  State<BroadcastScreen> createState() => _BroadcastScreenState();
}

class _BroadcastScreenState extends State<BroadcastScreen> {
  final title = TextEditingController(), msg = TextEditingController();
  static const ideas = [
    ('Fresh mangoes are in 🥭', 'Alphonso mangoes just arrived. Order before they sell out!'),
    ('Weekend sale 🛒', '20% off on fruits this Saturday and Sunday.'),
    ('Free delivery today 🛵', 'No delivery fee on every order until 9 PM.'),
  ];

  @override
  void dispose() { title.dispose(); msg.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    final sent = context.watch<AppState>().notices.where((n) => n.audience == 'customers' && n.kind == 'offer').take(10).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Send an offer')),
      body: ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 30), children: [
        Panel(
          color: C.leaf50,
          child: Row(children: [
            const Icon(Icons.campaign_rounded, color: C.leaf600), const SizedBox(width: 10),
            Expanded(child: Text('Every customer gets this as a notification on their phone, even when the app is closed.', style: body(12.5, color: C.soft))),
          ]),
        ).rise(0),
        const SizedBox(height: 16),
        TextField(controller: title, maxLength: 60, decoration: const InputDecoration(labelText: 'Title', hintText: 'Weekend sale 🛒')),
        const SizedBox(height: 8),
        TextField(controller: msg, maxLength: 200, maxLines: 3, decoration: const InputDecoration(labelText: 'Message', hintText: '20% off on fruits this weekend')),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final i in ideas)
            ActionChip(
              label: Text(i.$1, style: body(12.5, w: FontWeight.w700)),
              onPressed: () => setState(() { title.text = i.$1; msg.text = i.$2; }),
            ),
        ]),
        const SizedBox(height: 18),
        GButton('Send to all customers', icon: Icons.send_rounded, onTap: () async {
          if (title.text.trim().isEmpty || msg.text.trim().isEmpty) { toast(context, 'Write a title and a message', error: true); return; }
          if (!await confirm(context, 'Send to every customer?', '"${title.text.trim()}"', yes: 'Send')) return;
          s.broadcast(title.text, msg.text);
          title.clear(); msg.clear();
          if (context.mounted) toast(context, 'Offer sent 🎉');
        }),
        if (sent.isNotEmpty) ...[
          const SectionTitle('Recently sent'),
          for (final (i, n) in sent.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(n.title, style: body(14, w: FontWeight.w800)),
                Text(n.body, style: body(12.5, color: C.soft)),
                Text(ago(n.at), style: body(11.5, color: C.mute)),
              ])).rise(i),
            ),
        ],
      ]),
    );
  }
}
