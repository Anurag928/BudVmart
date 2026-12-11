import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../widgets/common.dart';

/// Shown to a staff member or delivery partner until the owner approves the account.
/// It updates by itself: when the owner approves, the router swaps in the real app.
class PendingApprovalScreen extends StatelessWidget {
  const PendingApprovalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final me = s.session!;
    final state = s.approval;
    final rider = me.role == 'delivery';
    final (icon, title, text) = switch (state) {
      'rejected' => (Icons.block_rounded, 'Request not approved', 'The owner did not approve this request. Please contact the store if you think this is a mistake.'),
      'removed' => (Icons.person_off_rounded, 'Account removed', 'This account was removed by the owner. Please contact the store.'),
      _ => (Icons.hourglass_top_rounded, 'Please wait for admin approval', 'Your ${rider ? 'delivery partner' : 'staff'} request has been sent to the store owner. You can use the app as soon as it is approved. This page updates by itself.'),
    };
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [C.leaf50, Colors.white])),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(
                width: 108, height: 108,
                decoration: BoxDecoration(gradient: C.brand, shape: BoxShape.circle, boxShadow: [BoxShadow(color: C.leaf600.withOpacity(.35), blurRadius: 30, offset: const Offset(0, 14), spreadRadius: -6)]),
                child: Icon(icon, size: 52, color: Colors.white),
              ).animate(onPlay: (c) => state == 'pending' ? c.repeat(reverse: true) : null).scale(begin: const Offset(.94, .94), end: const Offset(1.04, 1.04), duration: 1400.ms, curve: Curves.easeInOut),
              const SizedBox(height: 26),
              Text(title, textAlign: TextAlign.center, style: display(26)),
              const SizedBox(height: 10),
              Text(text, textAlign: TextAlign.center, style: body(14, color: C.soft)),
              const SizedBox(height: 22),
              Panel(
                padding: const EdgeInsets.all(16),
                child: Column(children: [
                  _row('Name', me.name),
                  if (!rider) _row('Employee ID', me.id),
                  if ((me.phone ?? '').isNotEmpty) _row('Mobile', '+91 ${me.phone}'),
                  _row('Status', state == 'pending' ? 'Waiting for approval' : state == 'rejected' ? 'Not approved' : 'Removed'),
                ]),
              ),
              if (!rider && state == 'pending') ...[
                const SizedBox(height: 10),
                Text('Keep your Employee ID and PIN. You will sign in with them.', textAlign: TextAlign.center, style: body(12.5, color: C.mute)),
              ],
              const SizedBox(height: 26),
              SoftButton('Sign out', icon: Icons.logout_rounded, onTap: () => s.signOut()),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _row(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(children: [Expanded(child: Text(k, style: body(13, color: C.soft))), Text(v, style: body(13.5, w: FontWeight.w800))]),
      );
}
