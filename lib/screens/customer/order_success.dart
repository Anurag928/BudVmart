import 'package:flutter/material.dart';
import '../../core/lang.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../widgets/common.dart';
import '../../widgets/role_shell.dart';
import 'orders.dart';

class OrderSuccessScreen extends StatelessWidget {
  final String orderId;
  const OrderSuccessScreen(this.orderId, {super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final o = s.orders.where((x) => x.id == orderId).firstOrNull;
    return Scaffold(
      body: Stack(children: [
        Container(decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [C.leaf100, C.cream]))),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(
                width: 130, height: 130,
                decoration: BoxDecoration(gradient: C.brand, shape: BoxShape.circle, boxShadow: [BoxShadow(color: C.leaf500.withOpacity(.5), blurRadius: 40, spreadRadius: -4)]),
                child: const Icon(Icons.check_rounded, color: Colors.white, size: 76),
              ).animate().scale(duration: 700.ms, curve: Curves.elasticOut).then().shimmer(duration: 1200.ms, color: Colors.white54),
              const SizedBox(height: 28),
              Text(tr('Order placed!'), style: display(38)).animate().fadeIn(delay: 300.ms).slideY(begin: .3),
              const SizedBox(height: 8),
              Text(tr('Your fresh picks are being prepared.'), style: body(15, color: C.soft)).animate().fadeIn(delay: 450.ms),
              const SizedBox(height: 26),
              if (o != null)
                Panel(
                  child: Column(children: [
                    _r('Order ID', '#${o.id}'), _r(tr('Items'), '${o.itemCount}'), _r(tr('Total'), inr(o.total)),
                    _r(tr('Payment'), o.payMethod == 'cod' ? 'Cash on delivery' : 'Paid online'), _r('Arrival', o.slot),
                  ]),
                ).animate().fadeIn(delay: 600.ms).slideY(begin: .2),
              const SizedBox(height: 26),
              GButton(tr('Track order'), icon: Icons.local_shipping_rounded, onTap: () {
                final nav = Navigator.of(context);
                nav.popUntil((r) => r.isFirst);
                shellTab.value = 2;
                if (o != null) nav.push(fadeSlide(OrderDetailScreen(o.id)));
              }).animate().fadeIn(delay: 800.ms),
              const SizedBox(height: 10),
              SoftButton(tr('Continue shopping'), onTap: () { Navigator.of(context).popUntil((r) => r.isFirst); shellTab.value = 0; }).animate().fadeIn(delay: 900.ms),
            ]),
          ),
        ),
        const Positioned.fill(child: Confetti()),
      ]),
    );
  }

  Widget _r(String a, String b) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(a, style: body(13.5, color: C.soft)), Text(b, style: body(14, w: FontWeight.w800)),
        ]),
      );
}
