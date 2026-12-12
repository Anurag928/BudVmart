import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../services/notification_service.dart';
import '../../widgets/common.dart';
import 'role_sign_in.dart';

/// Asked once after signing in: explains what notifications this person will get, then shows Android's prompt.
class NotificationPermissionScreen extends StatefulWidget {
  const NotificationPermissionScreen({super.key});
  @override
  State<NotificationPermissionScreen> createState() => _NotificationPermissionScreenState();
}

class _NotificationPermissionScreenState extends State<NotificationPermissionScreen> {
  bool busy = false;

  static const _perks = {
    'customer': [
      (Icons.receipt_long_rounded, 'Order updates', 'Confirmed, packed and delivered'),
      (Icons.delivery_dining_rounded, 'Rider on the way', 'Know when your order leaves the store'),
      (Icons.local_offer_rounded, 'New arrivals & offers', 'Fresh stock and price drops'),
    ],
    'owner': [
      (Icons.shopping_bag_rounded, 'New orders', 'The moment a customer orders'),
      (Icons.how_to_reg_rounded, 'Join requests', 'Staff and riders waiting for approval'),
      (Icons.inventory_rounded, 'Low stock', 'Before a product runs out'),
    ],
    'staff': [
      (Icons.shopping_bag_rounded, 'New orders', 'Start packing right away'),
      (Icons.inventory_rounded, 'Low stock', 'Know what to restock'),
      (Icons.delivery_dining_rounded, 'Rider updates', 'Accepted or declined deliveries'),
    ],
    'delivery': [
      (Icons.notifications_active_rounded, 'New delivery requests', 'Accept before another rider does'),
      (Icons.assignment_turned_in_rounded, 'Assigned orders', 'When the store gives you a delivery'),
      (Icons.verified_rounded, 'Approval', 'When the owner approves your account'),
    ],
  };

  Future<void> allow() async {
    final s = context.read<AppState>();
    setState(() => busy = true);
    final ok = await NotificationService.requestPermission();
    if (!mounted) return;
    if (!ok) toast(context, 'Notifications are off. You can turn them on later in your phone Settings.', error: true);
    s.markNotificationsAsked();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final role = s.session?.role ?? 'customer';
    final colors = role == 'customer' ? const [C.leaf400, C.leaf700] : RoleLook.of(role).colors;
    final grad = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
          child: Column(children: [
            const Spacer(),
            // ringing bell with ripples
            SizedBox(
              width: 190, height: 190,
              child: Stack(alignment: Alignment.center, children: [
                for (var i = 0; i < 3; i++)
                  Container(width: 120, height: 120, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: colors.first.withOpacity(.5), width: 2)))
                      .animate(onPlay: (c) => c.repeat())
                      .scale(delay: (i * 600).ms, begin: const Offset(.8, .8), end: const Offset(1.6, 1.6), duration: 1800.ms, curve: Curves.easeOut)
                      .fadeOut(delay: (i * 600).ms, duration: 1800.ms),
                Container(
                  width: 112, height: 112,
                  decoration: BoxDecoration(gradient: grad, shape: BoxShape.circle, boxShadow: [BoxShadow(color: colors.first.withOpacity(.45), blurRadius: 30, offset: const Offset(0, 12))]),
                  child: const Icon(Icons.notifications_active_rounded, size: 54, color: Colors.white)
                      .animate(onPlay: (c) => c.repeat(period: 2400.ms))
                      .rotate(begin: 0, end: .05, duration: 90.ms).then().rotate(begin: .05, end: -.05, duration: 120.ms)
                      .then().rotate(begin: -.05, end: .03, duration: 110.ms).then().rotate(begin: .03, end: 0, duration: 100.ms),
                ).animate().scale(begin: const Offset(.4, .4), duration: 700.ms, curve: Curves.elasticOut),
              ]),
            ),
            const SizedBox(height: 26),
            Text('Stay in the loop', style: display(30, w: FontWeight.w800), textAlign: TextAlign.center).rise(1),
            const SizedBox(height: 8),
            Text('Turn on notifications so you never miss what matters.', style: body(14.5, color: C.soft), textAlign: TextAlign.center).rise(2),
            const SizedBox(height: 26),
            for (final (i, p) in (_perks[role] ?? _perks['customer']!).indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Panel(
                  padding: const EdgeInsets.all(14),
                  child: Row(children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: colors.first.withOpacity(.14), borderRadius: BorderRadius.circular(14)),
                      child: Icon(p.$1, color: colors.last, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(p.$2, style: body(14.5, w: FontWeight.w800)),
                      Text(p.$3, style: body(12.5, color: C.soft)),
                    ])),
                  ]),
                ).rise(3 + i),
              ),
            const Spacer(),
            GButton('Allow notifications', icon: Icons.notifications_rounded, gradient: grad, loading: busy, onTap: allow).rise(6),
            TextButton(
              onPressed: busy ? null : () => s.markNotificationsAsked(),
              child: Text('Not now', style: body(13.5, w: FontWeight.w700, color: C.soft)),
            ),
          ]),
        ),
      ),
    );
  }
}
