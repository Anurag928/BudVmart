import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

/// Plain-language privacy policy. The same text is in PRIVACY_POLICY.md for the Play Store listing.
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});
  static const updated = '12 December 2026';
  static const sections = [
    ('Who we are', 'BudvMart is a local grocery, fruit, flower and dairy delivery store. This policy explains what the BudvMart app collects and why. Contact: budvmart8@gmail.com.'),
    ('What we collect', '• Your name, email (if you sign in with Google) and mobile number.\n• Your delivery address and, only if you allow it, your phone\'s location so the rider can find your door.\n• Your orders, subscriptions, ratings and reviews.\n• For delivery partners: live location only while a delivery is on the way.\n• A notification token so we can send order updates.'),
    ('How we use it', 'Only to run the store: take and deliver orders, show order status, calculate delivery fees, send order updates and offers, and improve our service. We never sell your data.'),
    ('Who we share it with', '• Our staff and delivery partners see the details they need to pack and deliver your order.\n• Google Firebase stores the data and sends notifications.\n• Razorpay processes online payments. We never see or store your card or UPI details.\n• OpenStreetMap shows map tiles for live tracking.'),
    ('Payments', 'Online payments are handled entirely by Razorpay under their own privacy policy. Cash on delivery collects nothing extra.'),
    ('How long we keep it', 'Order records are kept for accounting. You can ask us to delete your account and personal data at any time by emailing budvmart8@gmail.com; we do this within 30 days, keeping only what the law requires.'),
    ('Your choices', 'You can turn off notifications and location in your phone settings, pause or cancel subscriptions, and sign out at any time.'),
    ('Children', 'BudvMart is not meant for children under 13 and we do not knowingly collect their data.'),
    ('Changes', 'If we change this policy we will update the date below and show it in the app.'),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Privacy policy')),
        body: ListView(padding: const EdgeInsets.fromLTRB(18, 4, 18, 30), children: [
          Text('Last updated $updated', style: body(12.5, color: C.mute)),
          const SizedBox(height: 8),
          for (final (i, s) in sections.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.$1, style: body(15, w: FontWeight.w800)),
                const SizedBox(height: 6),
                Text(s.$2, style: body(13.5, color: C.soft).copyWith(height: 1.5)),
              ])).rise(i),
            ),
        ]),
      );
}
