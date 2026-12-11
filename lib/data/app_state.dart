import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/config.dart';
import '../models/models.dart';
import '../services/firebase_service.dart';
import 'seed.dart';

class CartLineView {
  final CartLine line; final Product product; final Tier tier;
  CartLineView(this.line, this.product, this.tier);
  int get total => tier.price * line.count;
}

class CartTotals {
  final List<CartLineView> lines; final int subtotal, discount, deliveryFee, total; final bool free;
  CartTotals(this.lines, this.subtotal, this.discount, this.deliveryFee, this.total, this.free);
}

class AppState extends ChangeNotifier {
  bool ready = false;
  Session? session;
  List<Product> products = [];
  List<ShopCategory> categories = [];
  List<Order> orders = [];
  List<Staff> staff = [];
  List<Partner> partners = [];
  List<PromoBanner> banners = [];
  Settings settings = Settings();
  List<Notice> notices = [];
  List<CartLine> cart = [];
  Address address = Address();
  List<String> wishlist = [];
  String customerName = 'Guest';

  SharedPreferences? _sp;
  final _rand = Random();
  String _uid(String p) => '${p}_${_rand.nextInt(1 << 30).toRadixString(36)}';

  // ------------------------------------------------------------------ boot
  Future<void> init() async {
    _sp = await SharedPreferences.getInstance();
    final raw = _sp!.getString('budvmart_db_v1');
    if (raw != null) {
      try { _load(jsonDecode(raw)); } catch (_) { _seed(); }
    } else {
      _seed();
    }
    await FirebaseService.init();
    if (FirebaseService.enabled) _startSync();
    ready = true;
    notifyListeners();
  }

  void _seed() {
    products = seedProducts(); categories = seedCategories(); banners = seedBanners();
    staff = seedStaff(); partners = seedPartners(); orders = seedOrders(products);
  }

  void _load(Map m) {
    List<T> l<T>(String k, T Function(Map) f) => ((m[k] ?? []) as List).map((e) => f(e as Map)).toList();
    products = l('products', Product.fromMap); categories = l('categories', ShopCategory.fromMap);
    orders = l('orders', Order.fromMap); staff = l('staff', Staff.fromMap); partners = l('partners', Partner.fromMap);
    banners = l('banners', PromoBanner.fromMap); notices = l('notices', Notice.fromMap); cart = l('cart', CartLine.fromMap);
    if (m['settings'] != null) settings = Settings.fromMap(m['settings']);
    if (m['address'] != null) address = Address.fromMap(m['address']);
    if (m['session'] != null) session = Session.fromMap(m['session']);
    wishlist = ((m['wishlist'] ?? []) as List).cast<String>();
    customerName = m['customerName'] ?? 'Guest';
  }

  void _save() {
    _sp?.setString('budvmart_db_v1', jsonEncode({
      'products': products.map((e) => e.toMap()).toList(), 'categories': categories.map((e) => e.toMap()).toList(),
      'orders': orders.map((e) => e.toMap()).toList(), 'staff': staff.map((e) => e.toMap()).toList(),
      'partners': partners.map((e) => e.toMap()).toList(), 'banners': banners.map((e) => e.toMap()).toList(),
      'notices': notices.map((e) => e.toMap()).toList(), 'cart': cart.map((e) => e.toMap()).toList(),
      'settings': settings.toMap(), 'address': address.toMap(), 'wishlist': wishlist, 'customerName': customerName,
      'session': session?.toMap(),
    }));
  }

  void _changed() { _save(); notifyListeners(); }

  void _startSync() {
    void bind<T>(String col, List<T> seedRows, String Function(T) idOf, Map<String, dynamic> Function(T) toMap,
        T Function(Map) from, void Function(List<T>) assign) {
      FirebaseService.listen(col, (rows) {
        if (rows.isEmpty) {
          for (final r in seedRows) { FirebaseService.set(col, idOf(r), toMap(r)); }
        } else {
          assign(rows.map(from).toList());
          _changed();
        }
      });
    }
    bind<Product>('products', products, (e) => e.id, (e) => e.toMap(), Product.fromMap, (v) => products = v);
    bind<ShopCategory>('categories', categories, (e) => e.slug, (e) => e.toMap(), ShopCategory.fromMap, (v) => categories = v);
    bind<PromoBanner>('banners', banners, (e) => e.id, (e) => e.toMap(), PromoBanner.fromMap, (v) => banners = v);
    bind<Staff>('staff', staff, (e) => e.id, (e) => e.toMap(), Staff.fromMap, (v) => staff = v);
    bind<Partner>('partners', partners, (e) => e.id, (e) => e.toMap(), Partner.fromMap, (v) => partners = v);
    FirebaseService.listen('orders', (rows) {
      orders = rows.map(Order.fromMap).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      _changed();
    });
    FirebaseService.listen('notices', (rows) {
      notices = rows.map(Notice.fromMap).toList()..sort((a, b) => b.at.compareTo(a.at));
      _changed();
    });
    FirebaseService.listen('settings', (rows) {
      if (rows.isNotEmpty) { settings = Settings.fromMap(rows.first); _changed(); }
    });
  }

  // ------------------------------------------------------------------ auth
  /// Returns an error message, or null on success.
  Future<String?> signInCustomer(String phone, String otp, {String? name}) async {
    try {
      if (FirebaseService.enabled) {
        await FirebaseService.verifyOtp(otp);
      } else if (otp != Config.demoOtp) {
        return 'Wrong OTP. In demo mode use ${Config.demoOtp}';
      }
    } catch (e) { return e.toString(); }
    if (name != null && name.trim().isNotEmpty) customerName = name.trim();
    session = Session('customer', phone, customerName, phone);
    _changed();
    return null;
  }

  Future<String?> signInOwner(String email, String password) async {
    try {
      if (FirebaseService.enabled) {
        await FirebaseService.emailLogin(email, password);
      } else if (email.trim().toLowerCase() != Config.demoOwnerEmail || password != Config.demoOwnerPassword) {
        return 'Invalid owner credentials';
      }
    } catch (e) { return e.toString(); }
    session = Session('owner', email, 'Store Owner');
    _changed();
    return null;
  }

  String? signInStaff(String id, String pin) {
    final s = staff.where((e) => e.id.toLowerCase() == id.trim().toLowerCase()).firstOrNull;
    if (s == null || s.pin != pin) return 'Invalid employee ID or PIN';
    if (!s.active) return 'This account is deactivated. Contact the owner';
    session = Session('staff', s.id, s.name);
    _changed();
    return null;
  }

  String? signInPartner(String phone, String pin) {
    final p = partners.where((e) => e.phone == phone.trim()).firstOrNull;
    if (p == null || p.pin != pin) return 'Invalid mobile number or PIN';
    if (!p.active) return 'This account is deactivated. Contact the owner';
    session = Session('delivery', p.id, p.name, p.phone);
    _changed();
    return null;
  }

  Future<void> signOut() async {
    await FirebaseService.signOut();
    session = null;
    _changed();
  }

  Staff? get me => session?.role == 'staff' ? staff.where((s) => s.id == session!.id).firstOrNull : null;
  Partner? get meP => session?.role == 'delivery' ? partners.where((s) => s.id == session!.id).firstOrNull : null;

  // ------------------------------------------------------------------ catalog queries
  Product? product(String id) => products.where((p) => p.id == id).firstOrNull;
  ShopCategory? category(String slug) => categories.where((c) => c.slug == slug).firstOrNull;
  List<Product> get shelf => products.where((p) => p.available).toList();
  List<Product> inCategory(String slug) => shelf.where((p) => p.category == slug).toList();
  List<Product> get lowStock => products.where((p) => p.low).toList()..sort((a, b) => a.stock.compareTo(b.stock));
  List<Order> get myOrders => orders.where((o) => o.customerPhone == session?.id).toList();

  // ------------------------------------------------------------------ cart
  int get cartCount => cart.fold(0, (a, l) => a + l.count);

  void addToCart(String productId, String tier, [int n = 1]) {
    final f = cart.where((l) => l.productId == productId && l.tier == tier).firstOrNull;
    if (f != null) { f.count += n; } else { cart.add(CartLine(productId, tier, n)); }
    _changed();
  }

  void setCount(String productId, String tier, int count) {
    final f = cart.where((l) => l.productId == productId && l.tier == tier).firstOrNull;
    if (f == null) return;
    if (count <= 0) { cart.remove(f); } else { f.count = count; }
    _changed();
  }

  int countOf(String productId) => cart.where((l) => l.productId == productId).fold(0, (a, l) => a + l.count);

  void toggleWish(String id) {
    wishlist.contains(id) ? wishlist.remove(id) : wishlist.add(id);
    _changed();
  }

  void setAddress(Address a, {String? name}) {
    address = a;
    if (name != null && name.trim().isNotEmpty) customerName = name.trim();
    _changed();
  }

  CartTotals totals() {
    final lines = <CartLineView>[];
    for (final l in cart) {
      final p = product(l.productId);
      final t = p?.tiers.where((x) => x.label == l.tier).firstOrNull;
      if (p != null && t != null) lines.add(CartLineView(l, p, t));
    }
    final sub = lines.fold<int>(0, (a, l) => a + l.total);
    final mrp = lines.fold<int>(0, (a, l) => a + (l.tier.mrp ?? l.tier.price) * l.line.count);
    final free = sub >= settings.freeAbove;
    final fee = lines.isEmpty || free
        ? 0
        : settings.baseFee + (max(0, address.distanceKm - 2) * settings.perKmFee).round();
    return CartTotals(lines, sub, mrp - sub, fee, sub + fee, free);
  }

  // ------------------------------------------------------------------ catalog writes
  void saveProduct(Product p) {
    final i = products.indexWhere((x) => x.id == p.id);
    i >= 0 ? products[i] = p : products.insert(0, p);
    FirebaseService.set('products', p.id, p.toMap());
    _changed();
  }

  void deleteProduct(String id) {
    products.removeWhere((p) => p.id == id);
    FirebaseService.delete('products', id);
    _changed();
  }

  void adjustStock(String id, double delta) {
    final p = product(id);
    if (p == null) return;
    p.stock = max(0, double.parse((p.stock + delta).toStringAsFixed(2)));
    FirebaseService.set('products', p.id, p.toMap());
    _changed();
  }

  void saveCategory(ShopCategory c) {
    final i = categories.indexWhere((x) => x.slug == c.slug);
    i >= 0 ? categories[i] = c : categories.add(c);
    FirebaseService.set('categories', c.slug, c.toMap());
    _changed();
  }

  void deleteCategory(String slug) {
    categories.removeWhere((c) => c.slug == slug);
    FirebaseService.delete('categories', slug);
    _changed();
  }

  void saveBanner(PromoBanner b) {
    final i = banners.indexWhere((x) => x.id == b.id);
    i >= 0 ? banners[i] = b : banners.add(b);
    FirebaseService.set('banners', b.id, b.toMap());
    _changed();
  }

  void deleteBanner(String id) {
    banners.removeWhere((b) => b.id == id);
    FirebaseService.delete('banners', id);
    _changed();
  }

  void saveSettings() { FirebaseService.set('settings', 'main', settings.toMap()); _changed(); }

  void saveStaff(Staff s) {
    final i = staff.indexWhere((x) => x.id == s.id);
    i >= 0 ? staff[i] = s : staff.add(s);
    FirebaseService.set('staff', s.id, s.toMap());
    _changed();
  }

  void deleteStaff(String id) {
    staff.removeWhere((s) => s.id == id);
    FirebaseService.delete('staff', id);
    _changed();
  }

  void savePartner(Partner p) {
    final i = partners.indexWhere((x) => x.id == p.id);
    i >= 0 ? partners[i] = p : partners.add(p);
    FirebaseService.set('partners', p.id, p.toMap());
    _changed();
  }

  // ------------------------------------------------------------------ orders
  void _notify(String audience, String title, String body, {String kind = 'order'}) {
    final n = Notice(id: _uid('n'), audience: audience, title: title, body: body, kind: kind, at: DateTime.now().millisecondsSinceEpoch);
    notices.insert(0, n);
    FirebaseService.set('notices', n.id, n.toMap());
  }

  Order placeOrder({required String payMethod, required String payStatus, required String slot, String? paymentId}) {
    final t = totals();
    final now = DateTime.now().millisecondsSinceEpoch;
    final order = Order(
      id: 'BM${100000 + _rand.nextInt(899999)}', customerPhone: session?.id ?? '', customerName: customerName,
      items: t.lines.map((l) => OrderItem(productId: l.product.id, name: l.product.name, emoji: l.product.emoji,
          image: l.product.image, tier: l.tier.label, qty: l.tier.qty, price: l.tier.price, count: l.line.count)).toList(),
      address: Address.fromMap(address.toMap()), subtotal: t.subtotal, deliveryFee: t.deliveryFee, discount: t.discount,
      total: t.total, payMethod: payMethod, payStatus: payStatus, slot: slot, paymentId: paymentId,
      timeline: [TimelineEntry(OS.placed, now)], createdAt: now,
    );
    for (final i in order.items) {
      final p = product(i.productId);
      if (p == null) continue;
      final wasLow = p.low;
      p.stock = max(0, double.parse((p.stock - i.qty * i.count).toStringAsFixed(2)));
      FirebaseService.set('products', p.id, p.toMap());
      if (!wasLow && p.low) _notify('staff', 'Low stock', '${p.name} is down to ${p.stock} ${p.unit}', kind: 'stock');
    }
    orders.insert(0, order);
    cart.clear();
    FirebaseService.set('orders', order.id, order.toMap());
    _notify(order.customerPhone, 'Order placed 🎉', 'Order #${order.id} is in. We are getting it ready.');
    _notify('staff', 'New order', '#${order.id} · ₹${order.total} · ${order.itemCount} items');
    _changed();
    return order;
  }

  static const _msgs = {
    OS.confirmed: 'Order confirmed ✅', OS.packed: 'Packed fresh 📦', OS.out: 'On the way 🛵',
    OS.delivered: 'Delivered 🎉', OS.cancelled: 'Order cancelled',
  };

  void setStatus(String orderId, String status, {String? by}) {
    final o = orders.where((x) => x.id == orderId).firstOrNull;
    if (o == null || o.status == status) return;
    if (status == OS.cancelled) {
      for (final i in o.items) {
        final p = product(i.productId);
        if (p == null) continue;
        p.stock = double.parse((p.stock + i.qty * i.count).toStringAsFixed(2));
        FirebaseService.set('products', p.id, p.toMap());
      }
    }
    o.status = status;
    o.handledBy = by ?? o.handledBy;
    o.timeline.add(TimelineEntry(status, DateTime.now().millisecondsSinceEpoch));
    if (status == OS.delivered && o.payMethod == 'cod') o.payStatus = 'paid';
    FirebaseService.set('orders', o.id, o.toMap());
    _notify(o.customerPhone, _msgs[status] ?? 'Order update', 'Order #${o.id} is now ${OS.labels[status]!.toLowerCase()}.');
    _changed();
  }

  void assignPartner(String orderId, String partnerId) {
    final o = orders.where((x) => x.id == orderId).firstOrNull;
    if (o == null) return;
    o.partnerId = partnerId;
    FirebaseService.set('orders', o.id, o.toMap());
    _notify('delivery:$partnerId', 'New delivery assigned', 'Order #${o.id} → ${o.address.area}');
    _changed();
  }

  // ------------------------------------------------------------------ notices
  String get audience {
    final s = session;
    if (s == null) return '';
    if (s.role == 'owner' || s.role == 'staff') return 'staff';
    if (s.role == 'delivery') return 'delivery:${s.id}';
    return s.id;
  }

  List<Notice> get myNotices => notices.where((n) => n.audience == audience).toList();
  int get unread => myNotices.where((n) => !n.read).length;

  void markAllRead() {
    for (final n in myNotices) { n.read = true; }
    _changed();
  }

  // ------------------------------------------------------------------ analytics
  List<Order> get delivered => orders.where((o) => o.status == OS.delivered).toList();
  int revenueOn(DateTime day) => delivered
      .where((o) {
        final d = DateTime.fromMillisecondsSinceEpoch(o.createdAt);
        return d.year == day.year && d.month == day.month && d.day == day.day;
      })
      .fold(0, (a, o) => a + o.total);
  List<Order> ordersOn(DateTime day) => orders.where((o) {
        final d = DateTime.fromMillisecondsSinceEpoch(o.createdAt);
        return d.year == day.year && d.month == day.month && d.day == day.day;
      }).toList();
}
