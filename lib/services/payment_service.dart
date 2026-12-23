import 'dart:async';
import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:razorpay_flutter/razorpay_flutter.dart';
import '../core/config.dart';

class PayResult {
  final bool ok; final String? paymentId; final String? error;
  PayResult(this.ok, {this.paymentId, this.error});
}

/// Razorpay checkout with server-side checks.
/// 1. The BudvMart worker (push-worker/worker.js) creates the Razorpay order with the Key SECRET,
///    which never ships inside the app.
/// 2. Razorpay's checkout takes the payment (UPI, cards, netbanking, wallets).
/// 3. The worker verifies Razorpay's signature and asks Razorpay how much was really paid.
/// The order is only marked paid when all three pass.
class PaymentService {
  static Uri _route(String path) {
    final base = Uri.parse(Config.pushUrl);
    final root = base.path.endsWith('/') ? base.path.substring(0, base.path.length - 1) : base.path;
    return base.replace(path: '$root$path');
  }

  static Future<Map<String, dynamic>> _post(String path, Map<String, dynamic> body) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw 'Please sign in again to pay online';
    final token = await user.getIdToken();
    final res = await http
        .post(_route(path), headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'}, body: jsonEncode(body))
        .timeout(const Duration(seconds: 20));
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode != 200 || data['ok'] != true) throw (data['error'] ?? 'Payment service error').toString();
    return data;
  }

  static Future<PayResult> pay({required int amountRupees, required String name, required String phone, required String orderRef}) async {
    if (!Config.razorpayReady) return PayResult(false, error: 'Online payment is not available yet. Please choose Cash on delivery');

    // 1. server creates the order, so the amount is fixed on Razorpay's side
    final Map<String, dynamic> order;
    try {
      order = await _post('/pay/order', {'amount': amountRupees});
    } catch (e) {
      return PayResult(false, error: 'Could not start the payment. Check your internet and try again');
    }

    // 2. Razorpay checkout
    final rz = Razorpay();
    final done = Completer<PaymentSuccessResponse?>();
    String? failure;
    rz.on(Razorpay.EVENT_PAYMENT_SUCCESS, (PaymentSuccessResponse r) { if (!done.isCompleted) done.complete(r); });
    rz.on(Razorpay.EVENT_PAYMENT_ERROR, (PaymentFailureResponse r) {
      failure = r.message;
      if (!done.isCompleted) done.complete(null);
    });
    rz.on(Razorpay.EVENT_EXTERNAL_WALLET, (_) {});
    rz.open({
      'key': order['key'] ?? Config.razorpayKey,
      'order_id': order['order_id'],
      'amount': amountRupees * 100,
      'currency': 'INR',
      'name': 'BudvMart',
      'description': 'Order $orderRef',
      'prefill': {'contact': phone, 'name': name},
      'theme': {'color': '#15803D'},
    });
    final r = await done.future;
    rz.clear();
    if (r == null) return PayResult(false, error: failure ?? 'Payment cancelled');

    // 3. server checks the signature and the amount really paid
    try {
      final v = await _post('/pay/verify', {'order_id': r.orderId, 'payment_id': r.paymentId, 'signature': r.signature});
      if (v['amount'] != amountRupees) {
        return PayResult(false, error: 'Payment amount did not match. Contact the store with payment ID ${r.paymentId}');
      }
      return PayResult(true, paymentId: r.paymentId);
    } catch (e) {
      return PayResult(false, error: 'We could not confirm your payment. If money was deducted, contact the store with payment ID ${r.paymentId}');
    }
  }
}
