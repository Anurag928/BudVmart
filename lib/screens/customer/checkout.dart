import 'package:flutter/material.dart';
import '../../core/lang.dart';
import 'package:provider/provider.dart';
import '../../core/config.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../models/models.dart';
import '../../services/location_service.dart';
import '../../services/payment_service.dart';
import '../../widgets/common.dart';
import 'order_success.dart';
import 'profile.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});
  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  // Online payment is offered only once a real Razorpay key is built into the app.
  String pay = Config.razorpayReady ? 'razorpay' : 'cod', slot = 'Now · ~45 min';
  bool busy = false, askedLocation = false;

  Future<void> place() async {
    final s = context.read<AppState>();
    final t = s.totals();
    if (s.address.line1.trim().isEmpty) { toast(context, 'Add your delivery address first', error: true); return; }
    final blocker = s.orderBlocker(t);
    if (blocker != null) { toast(context, blocker, error: true); return; }
    if (!s.slotChoices.contains(slot)) { toast(context, 'That slot has passed. Pick another', error: true); setState(() => slot = s.slotChoices.first); return; }
    if (pay == 'razorpay' && !Config.razorpayReady) { setState(() => pay = 'cod'); return; }
    // Offer to share the exact location once, so the rider can find the door.
    if (s.address.lat == null && !askedLocation) {
      askedLocation = true;
      final share = await confirm(context, 'Share your location?', 'Allow location so the delivery partner can find your exact spot and you can follow your order.', yes: 'Allow');
      if (share) {
        final err = await LocationService.ensure();
        if (err == null) {
          final p = await LocationService.current();
          if (p != null) {
            final a = s.address;
            s.setAddress(Address(label: a.label, line1: a.line1, area: a.area, pincode: a.pincode, distanceKm: a.distanceKm, lat: p.latitude, lng: p.longitude));
          }
        } else if (mounted) {
          toast(context, err, error: true);
        }
      }
    }
    if (!mounted) return;
    setState(() => busy = true);
    String? paymentId;
    if (pay == 'razorpay') {
      final r = await PaymentService.pay(amountRupees: t.total, name: s.customerName, phone: s.session?.phone ?? '', orderRef: 'BM');
      if (!r.ok) {
        if (mounted) { setState(() => busy = false); toast(context, r.error ?? 'Payment failed', error: true); }
        return;
      }
      paymentId = r.paymentId;
    }
    final o = s.placeOrder(payMethod: pay, payStatus: pay == 'razorpay' ? 'paid' : 'pending', slot: slot, paymentId: paymentId);
    if (mounted) goReplace(context, OrderSuccessScreen(o.id));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final t = s.totals();
    final a = s.address;
    return Scaffold(
      appBar: AppBar(title: Text(tr('Checkout'))),
      body: Column(children: [
        Expanded(
          child: ListView(padding: const EdgeInsets.fromLTRB(18, 4, 18, 18), children: [
            SectionTitle(tr('Deliver to')),
            Panel(
              onTap: () async { await go(context, const AddressScreen()); },
              child: Row(children: [
                Container(padding: const EdgeInsets.all(11), decoration: BoxDecoration(color: C.leaf100, borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.location_on_rounded, color: C.leaf700)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${a.label} · ${s.customerName}', style: body(14.5, w: FontWeight.w800)),
                    Text(a.line1.isEmpty ? 'Tap to add your address' : a.full, style: body(12.5, color: a.line1.isEmpty ? C.petal : C.soft)),
                    Text('${a.distanceKm.toStringAsFixed(1)} km from store', style: body(11.5, color: C.mute)),
                  ]),
                ),
                const Icon(Icons.chevron_right_rounded, color: C.mute),
              ]),
            ).rise(0),
            SectionTitle(tr('Delivery slot')),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final x in s.slotChoices)
                Press(
                  onTap: () => setState(() => slot = x),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200), padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                    decoration: BoxDecoration(color: slot == x ? C.leaf600 : Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: C.leaf900.withOpacity(.08))),
                    child: Text(x, style: body(12.5, w: FontWeight.w800, color: slot == x ? Colors.white : C.soft)),
                  ),
                ),
            ]).rise(1),
            SectionTitle(tr('Payment')),
            if (Config.razorpayReady) ...[
              _payTile('razorpay', Icons.bolt_rounded, tr('Pay online'), 'UPI · Cards · Netbanking via Razorpay'),
              const SizedBox(height: 10),
            ],
            _payTile('cod', Icons.payments_rounded, tr('Cash on delivery'), tr('Pay when your order arrives')),
            SectionTitle(tr('Order summary')),
            Panel(
              child: Column(children: [
                for (final l in t.lines)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(children: [
                      PhotoThumb(l.product.image ?? '', size: 38, radius: 11, emoji: l.product.emoji), const SizedBox(width: 10),
                      Expanded(child: Text('${l.product.name} · ${l.tier.label} × ${l.line.count}', style: body(13.5, w: FontWeight.w600))),
                      Text(inr(l.total), style: body(13.5, w: FontWeight.w800)),
                    ]),
                  ),
                const Divider(height: 22),
                _r(tr('Subtotal'), inr(t.subtotal)),
                if (t.discount > 0) _r(tr('You save'), '− ${inr(t.discount)}', c: C.leaf600),
                _r(tr('Delivery'), t.free ? 'FREE' : inr(t.deliveryFee), c: t.free ? C.leaf600 : null),
                const Divider(height: 22),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text(tr('To pay'), style: body(16, w: FontWeight.w800)), Text(inr(t.total), style: display(26, color: C.leaf800)),
                ]),
              ]),
            ).rise(3),
          ]),
        ),
        if (s.orderBlocker(t) case final String why)
          Container(
            width: double.infinity, color: C.petal.withOpacity(.1), padding: const EdgeInsets.fromLTRB(18, 10, 18, 10),
            child: Row(children: [
              const Icon(Icons.info_outline_rounded, color: C.petal, size: 18), const SizedBox(width: 8),
              Expanded(child: Text(why, style: body(13, w: FontWeight.w700, color: C.petal))),
            ]),
          ),
        Container(
          padding: EdgeInsets.fromLTRB(18, 12, 18, 12 + MediaQuery.of(context).padding.bottom),
          decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: C.leaf900.withOpacity(.08), blurRadius: 20, offset: const Offset(0, -6))]),
          child: GButton(pay == 'razorpay' ? 'Pay ${inr(t.total)}' : 'Place order · ${inr(t.total)}',
              icon: pay == 'razorpay' ? Icons.lock_rounded : Icons.check_rounded, loading: busy, onTap: t.lines.isEmpty ? null : place),
        ),
      ]),
    );
  }

  Widget _r(String a, String b, {Color? c}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(a, style: body(13.5, color: C.soft)), Text(b, style: body(13.5, w: FontWeight.w800, color: c ?? C.ink)),
        ]),
      );

  Widget _payTile(String id, IconData icon, String title, String sub) {
    final on = pay == id;
    return Press(
      onTap: () => setState(() => pay = id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220), padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: on ? C.leaf50 : Colors.white, borderRadius: BorderRadius.circular(22),
          border: Border.all(color: on ? C.leaf500 : C.leaf900.withOpacity(.08), width: on ? 1.6 : 1),
        ),
        child: Row(children: [
          Icon(icon, color: on ? C.leaf600 : C.mute), const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: body(14.5, w: FontWeight.w800)), Text(sub, style: body(12, color: C.soft)),
          ])),
          AnimatedScale(scale: on ? 1 : 0, duration: const Duration(milliseconds: 220), curve: Curves.easeOutBack, child: const Icon(Icons.check_circle_rounded, color: C.leaf600)),
        ]),
      ),
    );
  }
}
