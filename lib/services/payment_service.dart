import 'dart:async';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import '../core/config.dart';

class PayResult {
  final bool ok; final String? paymentId; final String? error;
  PayResult(this.ok, {this.paymentId, this.error});
}

/// Razorpay checkout. Without a key it simulates a successful payment so the whole flow is testable.
/// Production note: for verified payments create the Razorpay order + verify the signature on a
/// server (e.g. a Firebase Cloud Function) using the key SECRET, which must never be inside the app.
class PaymentService {
  static Future<PayResult> pay({required int amountRupees, required String name, required String phone, required String orderRef}) async {
    if (!Config.razorpayReady) {
      await Future.delayed(const Duration(milliseconds: 1500));
      return PayResult(true, paymentId: 'pay_demo_${DateTime.now().millisecondsSinceEpoch}');
    }
    final rz = Razorpay();
    final done = Completer<PayResult>();
    rz.on(Razorpay.EVENT_PAYMENT_SUCCESS, (PaymentSuccessResponse r) {
      if (!done.isCompleted) done.complete(PayResult(true, paymentId: r.paymentId));
    });
    rz.on(Razorpay.EVENT_PAYMENT_ERROR, (PaymentFailureResponse r) {
      if (!done.isCompleted) done.complete(PayResult(false, error: r.message ?? 'Payment failed'));
    });
    rz.on(Razorpay.EVENT_EXTERNAL_WALLET, (_) {});
    rz.open({
      'key': Config.razorpayKey,
      'amount': amountRupees * 100,
      'currency': 'INR',
      'name': 'BudvMart',
      'description': 'Order $orderRef',
      'prefill': {'contact': phone, 'name': name},
      'theme': {'color': '#15803D'},
    });
    final r = await done.future;
    rz.clear();
    return r;
  }
}
