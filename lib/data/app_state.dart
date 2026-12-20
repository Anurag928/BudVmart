import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:firebase_auth/firebase_auth.dart' show User, FirebaseAuthException;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/config.dart';
import '../core/lang.dart';
import '../models/models.dart';
import '../services/firebase_service.dart';
import '../services/location_service.dart';
import '../services/notification_service.dart';
import '../services/push_service.dart';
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

class AppState extends ChangeNotifier with WidgetsBindingObserver {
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
  List<Subscription> subscriptions = [];
  List<String> recentSearches = [];
  Address address = Address();
  List<String> wishlist = [];
  String customerName = 'Guest';
  Set<String> readIds = {};
  Set<String> notifiedIds = {};
  Set<String> onboarded = {};
  int installedAt = 0, signedInAt = 0;
  bool notificationsAsked = false;

  final List<StreamSubscription> _privateSubs = [];
  final Map<String, void Function()> _seeders = {};
  bool _crewDocSeen = false, _crewFull = false;

  bool _foreground = true;
  int _bootAt = DateTime.now().millisecondsSinceEpoch;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) { _foreground = state == AppLifecycleState.resumed; }

  SharedPreferences? _sp;
  final _rand = Random();
  String _uid(String p) => '${p}_${_rand.nextInt(1 << 30).toRadixString(36)}';

  // ------------------------------------------------------------------ boot
  Future<void> init() async {
    WidgetsBinding.instance.addObserver(this);
    _sp = await SharedPreferences.getInstance();
    final raw = _sp!.getString('budvmart_db_v1');
    if (raw != null) {
      try { _load(jsonDecode(raw)); } catch (_) { _seed(); }
    } else {
      _seed();
    }
    if (installedAt == 0) installedAt = DateTime.now().millisecondsSinceEpoch;
    // Refresh bundled photos for seeded items saved by an older version of the app.
    _backfillImages();
    await NotificationService.init();
    await FirebaseService.init();
    if (FirebaseService.enabled) {
      // With Firebase, private data comes only from the server, for the person who is signed in.
      orders = []; staff = []; partners = []; notices = []; subscriptions = [];
      // Stay signed in: the Firebase login on the phone decides, even if the app's own copy was lost.
      final user = await FirebaseService.restoredUser();
      session = user == null ? null : (session ?? _sessionFor(user));
      _startPublicSync();
      if (session != null) _startPrivateSync();
    }
    ready = true;
    _save();
    notifyListeners();
  }

  Session? _sessionFor(User u) {
    final mail = (u.email ?? '').toLowerCase();
    if (mail.endsWith('@staff.budvmart.app')) {
      final id = mail.split('@').first.toUpperCase();
      return Session('staff', id, id);
    }
    if (mail.endsWith('@rider.budvmart.app')) {
      final id = mail.split('@').first;
      return Session('delivery', id, id.substring(1), id.substring(1));
    }
    if (u.providerData.any((p) => p.providerId == 'password')) return Session('owner', mail, 'Store Owner');
    return Session('customer', u.uid, customerName, u.phoneNumber);
  }

  /// True while a restored staff / rider login is still fetching its approval status.
  bool get crewLoading => FirebaseService.enabled && !_crewDocSeen && (session?.role == 'staff' || session?.role == 'delivery');

  void _seed() {
    products = seedProducts(); categories = seedCategories(); banners = seedBanners();
    staff = seedStaff(); partners = seedPartners(); orders = seedOrders(products);
  }

  void _backfillImages() {
    final sp = {for (final p in seedProducts()) p.id: p.image};
    for (final p in products) {
      if ((p.image == null || p.image!.isEmpty) && sp[p.id] != null) p.image = sp[p.id];
    }
    final sc = {for (final c in seedCategories()) c.slug: c.image};
    for (final c in categories) {
      if (c.image.isEmpty && sc[c.slug] != null) c.image = sc[c.slug]!;
    }
    final sb = {for (final b in seedBanners()) b.id: b.image};
    for (final b in banners) {
      if (b.image.isEmpty && sb[b.id] != null) b.image = sb[b.id]!;
    }
  }

  void _load(Map m) {
    List<T> l<T>(String k, T Function(Map) f) => ((m[k] ?? []) as List).map((e) => f(e as Map)).toList();
    if (m['session'] != null) session = Session.fromMap(m['session']);
    signedInAt = (m['signedInAt'] as num?)?.toInt() ?? 0;
    products = l('products', Product.fromMap); categories = l('categories', ShopCategory.fromMap);
    orders = l('orders', Order.fromMap); staff = l('staff', Staff.fromMap); partners = l('partners', Partner.fromMap);
    banners = l('banners', PromoBanner.fromMap); notices = l('notices', Notice.fromMap); cart = l('cart', CartLine.fromMap);
    if (m['settings'] != null) settings = Settings.fromMap(m['settings']);
    if (m['address'] != null) address = Address.fromMap(m['address']);
    wishlist = ((m['wishlist'] ?? []) as List).cast<String>();
    readIds = ((m['readIds'] ?? []) as List).cast<String>().toSet();
    notifiedIds = ((m['notifiedIds'] ?? []) as List).cast<String>().toSet();
    onboarded = ((m['onboarded'] ?? []) as List).cast<String>().toSet();
    installedAt = (m['installedAt'] as num?)?.toInt() ?? 0;
    customerName = m['customerName'] ?? 'Guest';
    notificationsAsked = m['notificationsAsked'] == true;
    recentSearches = ((m['recentSearches'] ?? []) as List).cast<String>();
    Lang.code = m['lang'] ?? 'en';
    subscriptions = l('subscriptions', Subscription.fromMap);
  }

  void _save() {
    final ni = notifiedIds.toList();
    _sp?.setString('budvmart_db_v1', jsonEncode({
      'products': products.map((e) => e.toMap()).toList(), 'categories': categories.map((e) => e.toMap()).toList(),
      'orders': orders.map((e) => e.toMap()).toList(), 'staff': staff.map((e) => e.toMap()).toList(),
      'partners': partners.map((e) => e.toMap()).toList(), 'banners': banners.map((e) => e.toMap()).toList(),
      'notices': notices.take(300).map((e) => e.toMap()).toList(), 'cart': cart.map((e) => e.toMap()).toList(),
      'settings': settings.toMap(), 'address': address.toMap(), 'wishlist': wishlist, 'customerName': customerName,
      'session': session?.toMap(), 'readIds': readIds.toList(), 'onboarded': onboarded.toList(), 'installedAt': installedAt, 'signedInAt': signedInAt, 'notificationsAsked': notificationsAsked,
      'recentSearches': recentSearches, 'lang': Lang.code, 'subscriptions': subscriptions.map((e) => e.toMap()).toList(),
      'notifiedIds': ni.length > 400 ? ni.sublist(ni.length - 400) : ni,
    }));
  }

  void _changed() {
    _fireNotifications();
    _save();
    // keep the device subscribed to exactly the push topics this person should receive
    if (!crewLoading) PushService.setAudiences(session == null ? {} : audiences);
    notifyListeners();
  }

  /// Shows a phone notification for each new notice addressed to the signed-in user.
  void _fireNotifications() {
    if (session == null) return;
    final auds = audiences;
    final fresh = notices.where((n) => auds.contains(n.audience) && !notifiedIds.contains(n.id) && n.at >= installedAt && n.at >= signedInAt).toList()
      ..sort((a, b) => a.at.compareTo(b.at));
    for (final n in fresh) {
      notifiedIds.add(n.id);
      // With push on, anything that happened while the app was closed or in the background was already
      // shown by Firebase, so only show the ones that arrive while the app is open.
      if (PushService.ready && (!_foreground || n.at < _bootAt)) continue;
      NotificationService.show(n.id, n.title, n.body);
    }
  }

  /// Shop data everyone may read: products, categories, banners and settings.
  void _startPublicSync() {
    void bind<T>(String col, List<T> seedRows, String Function(T) idOf, Map<String, dynamic> Function(T) toMap,
        T Function(Map) from, void Function(List<T>) assign) {
      FirebaseService.listen(col, (rows) {
        if (rows.isEmpty) {
          // Only the owner may fill an empty shop with the starter catalogue.
          _seeders[col] = () { for (final r in seedRows) { FirebaseService.set(col, idOf(r), toMap(r)); } };
          _runSeeders();
        } else {
          _seeders.remove(col);
          assign(rows.map(from).toList());
          _changed();
        }
      });
    }
    bind<Product>('products', products, (e) => e.id, (e) => e.toMap(), Product.fromMap, (v) => products = v);
    bind<ShopCategory>('categories', categories, (e) => e.slug, (e) => e.toMap(), ShopCategory.fromMap, (v) => categories = v);
    bind<PromoBanner>('banners', banners, (e) => e.id, (e) => e.toMap(), PromoBanner.fromMap, (v) => banners = v);
    FirebaseService.listen('settings', (rows) {
      if (rows.isEmpty) {
        _seeders['settings'] = () => FirebaseService.set('settings', 'main', settings.toMap());
        _runSeeders();
      } else {
        settings = Settings.fromMap(rows.first);
        _changed();
      }
    });
  }

  void _runSeeders() {
    if (session?.role != 'owner' || _seeders.isEmpty) return;
    for (final f in _seeders.values.toList()) { f(); }
    _seeders.clear();
  }

  void _stopPrivateSync() {
    for (final sub in _privateSubs) { sub.cancel(); }
    _privateSubs.clear();
    _crewDocSeen = false; _crewFull = false;
  }

  /// Orders, notices, partners and staff, limited to what this person's role may read.
  void _startPrivateSync() {
    final me = session;
    if (!FirebaseService.enabled || me == null) return;
    _stopPrivateSync();
    void add(StreamSubscription? sub) { if (sub != null) _privateSubs.add(sub); }
    void ordersFrom(List<Map<String, dynamic>> rows) {
      orders = rows.map(Order.fromMap).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      _changed();
    }
    void noticesFrom(List<Map<String, dynamic>> rows) {
      notices = rows.map(Notice.fromMap).toList()..sort((a, b) => b.at.compareTo(a.at));
      _changed();
    }
    void partnersFrom(List<Map<String, dynamic>> rows) { partners = rows.map(Partner.fromMap).toList(); _changed(); }
    void subsFrom(List<Map<String, dynamic>> rows) { subscriptions = rows.map(Subscription.fromMap).toList(); _changed(); }

    void crewStreams(List<Object> noticeAudiences) {
      add(FirebaseService.listen('orders', ordersFrom));
      add(FirebaseService.listen('notices', noticesFrom, field: 'audience', whereIn: noticeAudiences));
      add(FirebaseService.listen('partners', partnersFrom));
      if (me.role == 'staff') add(FirebaseService.listen('subscriptions', subsFrom));
    }

    switch (me.role) {
      case 'customer':
        add(FirebaseService.listen('orders', ordersFrom, field: 'customerPhone', equals: me.id));
        add(FirebaseService.listen('notices', noticesFrom, field: 'audience', whereIn: [me.id, 'customers']));
        add(FirebaseService.listen('subscriptions', subsFrom, field: 'customerId', equals: me.id));
        add(FirebaseService.listen('partners', partnersFrom));
      case 'owner':
        add(FirebaseService.listen('orders', ordersFrom));
        add(FirebaseService.listen('notices', noticesFrom, field: 'audience', whereIn: ['staff', 'owner', 'customers']));
        add(FirebaseService.listen('partners', partnersFrom));
        add(FirebaseService.listen('staff', (rows) { staff = rows.map(Staff.fromMap).toList(); _changed(); }));
        add(FirebaseService.listen('subscriptions', subsFrom));
        _runSeeders();
      case 'staff':
        add(FirebaseService.listenDoc('staff', me.id.toLowerCase(), (m) {
          _crewDocSeen = true;
          staff = m == null ? [] : [Staff.fromMap(m)];
          if (m != null) { me.name = m['name'] ?? me.name; me.phone = m['phone'] ?? me.phone; }
          if (m != null && m['status'] == 'approved' && !_crewFull) { _crewFull = true; crewStreams(['staff']); }
          _changed();
        }));
      case 'delivery':
        add(FirebaseService.listenDoc('partners', me.id, (m) {
          _crewDocSeen = true;
          if (m != null) {
            final p = Partner.fromMap(m);
            partners = [p];
            me.name = p.name; me.phone = p.phone;
            if (p.status == 'approved' && !_crewFull) { _crewFull = true; crewStreams(['delivery', 'delivery:${me.id}']); }
          } else {
            partners = [];
          }
          _changed();
        }));
    }
  }

  // ------------------------------------------------------------------ auth
  void _signedIn(Session s) {
    session = s;
    signedInAt = DateTime.now().millisecondsSinceEpoch;
    _startPrivateSync();
    _runSeeders();
    _changed();
  }

  /// Returns an error message, or null on success.
  Future<String?> signInCustomer(String phone, String otp, {String? name}) async {
    var accountId = phone;
    try {
      if (FirebaseService.enabled) {
        accountId = await FirebaseService.verifyOtp(otp);
      } else if (otp != Config.demoOtp) {
        return 'Wrong OTP. In demo mode use ${Config.demoOtp}';
      }
    } catch (e) { return e.toString(); }
    if (name != null && name.trim().isNotEmpty) customerName = name.trim();
    _signedIn(Session('customer', accountId, customerName, phone));
    return null;
  }

  /// Google sign-in (Firebase). A first-time Google user then goes through onboarding.
  Future<String?> signInGoogle() async {
    try {
      final u = await FirebaseService.googleSignIn();
      if (u == null) return 'Sign-in cancelled';
      if (u.name.isNotEmpty && customerName == 'Guest') customerName = u.name;
      _signedIn(Session('customer', u.uid, customerName, null));
      return null;
    } catch (e) {
      final m = e.toString().toLowerCase();
      if (m.contains('network')) return 'No internet connection. Check your network and try again';
      if (m.contains('apiexception: 10') || m.contains('developer_error')) return 'Google sign-in is not set up for this app build. Please install the latest version';
      if (m.contains('audience')) return 'Google sign-in is not set up for this app build. Please install the latest version';
      if (m.contains('cancel')) return 'Sign-in cancelled';
      final code = e is FirebaseAuthException ? e.code : e.toString().replaceAll(RegExp(r'\s+'), ' ');
      return 'Google sign-in failed (${code.length > 90 ? code.substring(0, 90) : code}). Please try again';
    }
  }

  /// Saves the mobile number a Google user gives, so riders can call them.
  void setContactPhone(String phone) {
    if (session == null) return;
    session!.phone = phone;
    _changed();
  }

  Future<String?> signInOwner(String email, String password) async {
    try {
      if (FirebaseService.enabled) {
        await FirebaseService.emailLogin(email, password);
      } else if (email.trim().toLowerCase() != Config.demoOwnerEmail || password != Config.demoOwnerPassword) {
        return 'Invalid owner credentials';
      }
    } catch (e) { return e.toString(); }
    _signedIn(Session('owner', email, 'Store Owner'));
    return null;
  }

  Future<String?> signInStaff(String id, String pin) async {
    if (FirebaseService.enabled) {
      try {
        await FirebaseService.crewSignIn(FirebaseService.staffEmail(id), pin, 'Invalid employee ID or PIN');
      } catch (e) { return e.toString(); }
      _signedIn(Session('staff', id.trim().toUpperCase(), id.trim().toUpperCase()));
      return null;
    }
    final s = staff.where((e) => e.id.toLowerCase() == id.trim().toLowerCase()).firstOrNull;
    if (s == null || s.pin != pin) return 'Invalid employee ID or PIN';
    if (!s.active) return 'This account is deactivated. Contact the owner';
    _signedIn(Session('staff', s.id, s.name));
    return null;
  }

  Future<String?> signInPartner(String phone, String pin) async {
    if (FirebaseService.enabled) {
      try {
        await FirebaseService.crewSignIn(FirebaseService.riderEmail(phone), pin, 'Invalid mobile number or PIN');
      } catch (e) { return e.toString(); }
      _signedIn(Session('delivery', FirebaseService.riderId(phone), phone.trim(), phone.trim()));
      return null;
    }
    final p = partners.where((e) => e.phone == phone.trim()).firstOrNull;
    if (p == null || p.pin != pin) return 'Invalid mobile number or PIN';
    if (!p.active) return 'This account is deactivated. Contact the owner';
    _signedIn(Session('delivery', p.id, p.name, p.phone));
    return null;
  }

  // ---- staff / rider sign-up with owner approval
  /// 'approved', 'pending', 'rejected' or 'removed' for the signed-in staff member or rider.
  String get approval {
    final s = session;
    if (s == null) return 'approved';
    final notFound = FirebaseService.enabled && !_crewDocSeen ? 'pending' : 'removed';
    if (s.role == 'staff') return staff.where((e) => e.id.toLowerCase() == s.id.toLowerCase()).firstOrNull?.status ?? notFound;
    if (s.role == 'delivery') return partners.where((e) => e.id == s.id).firstOrNull?.status ?? notFound;
    return 'approved';
  }

  int get pendingStaff => staff.where((e) => e.status == 'pending').length;
  int get pendingPartners => partners.where((e) => e.status == 'pending').length;

  Future<({String? error, String id})> signUpStaff(String name, String phone, String pin) async {
    var id = '';
    if (FirebaseService.enabled) {
      // Pick a free Employee ID: Firebase refuses an email that is already taken, so just retry.
      String? failure;
      for (var i = 0; i < 8 && id.isEmpty; i++) {
        final tryId = 'BM-STF-${1000 + _rand.nextInt(9000)}';
        try {
          await FirebaseService.crewSignUp(FirebaseService.staffEmail(tryId), pin);
          id = tryId;
        } catch (e) {
          failure = e.toString();
          if (!failure.contains('already registered')) break;
        }
      }
      if (id.isEmpty) return (error: failure ?? 'Could not create the account', id: '');
    } else {
      if (staff.length >= 10) return (error: 'Staff requests are full. Ask the owner', id: '');
      if (staff.any((e) => e.phone.isNotEmpty && e.phone == phone)) return (error: 'This mobile number is already registered', id: '');
      var n = staff.length + 1;
      do { id = 'BM-STF-${n.toString().padLeft(2, '0')}'; n++; } while (staff.any((e) => e.id == id));
    }
    final st = Staff(id: id, name: name.trim(), pin: pin, phone: phone, status: 'pending');
    saveStaff(st);
    _notify('owner', 'New staff request', '${st.name} (${st.id}) is waiting for your approval', kind: 'system');
    _signedIn(Session('staff', id, st.name, phone));
    return (error: null, id: id);
  }

  Future<String?> signUpPartner(String name, String phone, String pin, String vehicle) async {
    final id = FirebaseService.enabled ? FirebaseService.riderId(phone) : 'd${DateTime.now().millisecondsSinceEpoch}';
    if (FirebaseService.enabled) {
      try { await FirebaseService.crewSignUp(FirebaseService.riderEmail(phone), pin); } catch (e) { return e.toString(); }
    } else if (partners.any((e) => e.phone == phone)) {
      return 'This mobile number is already registered';
    }
    final p = Partner(id: id, name: name.trim(), phone: phone, pin: pin, vehicle: vehicle.trim(), status: 'pending');
    savePartner(p);
    _notify('owner', 'New delivery partner request', '${p.name} (${p.phone}) is waiting for your approval', kind: 'system');
    _signedIn(Session('delivery', p.id, p.name, p.phone));
    return null;
  }

  void setStaffStatus(String id, String status) {
    final st = staff.where((e) => e.id == id).firstOrNull;
    if (st == null) return;
    st.status = status;
    if (status == 'approved') st.active = true;
    saveStaff(st);
  }

  void setPartnerStatus(String id, String status) {
    final p = partners.where((e) => e.id == id).firstOrNull;
    if (p == null) return;
    p.status = status;
    if (status == 'approved') {
      p.active = true;
      _notify('delivery:$id', 'You are approved', 'You can now receive delivery requests.', kind: 'system');
    }
    savePartner(p);
  }

  Future<void> signOut() async {
    // Change the screen first; anything that needs the network finishes in the background.
    _stopPrivateSync();
    session = null;
    if (FirebaseService.enabled) { orders = []; staff = []; partners = []; notices = []; subscriptions = []; }
    _changed(); // also drops every push topic
    NotificationService.cancelAll();
    await FirebaseService.signOut();
  }

  /// The notification explanation screen is shown once per phone, right after the first sign-in.
  bool get needsNotificationPrompt => session != null && !notificationsAsked && !needsOnboarding;

  void markNotificationsAsked() {
    notificationsAsked = true;
    _changed();
  }

  /// A customer who has just signed up for the first time still has to give name + location.
  bool get needsOnboarding => session?.role == 'customer' && !onboarded.contains(session!.id);

  void completeOnboarding() {
    if (session == null) return;
    onboarded.add(session!.id);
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
  String imageOf(OrderItem i) => product(i.productId)?.image ?? i.image ?? '';
  Partner? partner(String? id) => id == null ? null : partners.where((p) => p.id == id).firstOrNull;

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

  int countFor(String productId, String tier) => cart.where((l) => l.productId == productId && l.tier == tier).fold(0, (a, l) => a + l.count);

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
  /// Saves a product. A new (or newly visible) product, or a bigger offer, also notifies every customer.
  void saveProduct(Product p) {
    final i = products.indexWhere((x) => x.id == p.id);
    final old = i >= 0 ? products[i] : null;
    i >= 0 ? products[i] = p : products.insert(0, p);
    FirebaseService.set('products', p.id, p.toMap());
    if (p.available && (old == null || !old.available)) {
      _notify('customers', old == null ? 'New arrival 🌿' : 'Back on the shelf 🛒',
          '${p.name} is now available · from ₹${p.fromPrice}', kind: 'offer');
    } else if (old != null && p.available && p.offerPercent > old.offerPercent) {
      _notify('customers', 'Offer alert 🏷️', '${p.offerPercent}% off on ${p.name}', kind: 'offer');
    }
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
    FirebaseService.set('staff', s.id.toLowerCase(), {...s.toMap(), if (FirebaseService.enabled) 'pin': ''});
    _changed();
  }

  void deleteStaff(String id) {
    staff.removeWhere((s) => s.id == id);
    FirebaseService.delete('staff', id.toLowerCase());
    _changed();
  }

  void deletePartner(String id) {
    partners.removeWhere((p) => p.id == id);
    FirebaseService.delete('partners', id);
    _changed();
  }

  void savePartner(Partner p) {
    final i = partners.indexWhere((x) => x.id == p.id);
    i >= 0 ? partners[i] = p : partners.add(p);
    FirebaseService.set('partners', p.id, {...p.toMap(), if (FirebaseService.enabled) 'pin': ''});
    _changed();
  }

  // ------------------------------------------------------------------ orders
  void _notify(String audience, String title, String body, {String kind = 'order'}) {
    final n = Notice(id: _uid('n'), audience: audience, title: title, body: body, kind: kind, at: DateTime.now().millisecondsSinceEpoch);
    notices.insert(0, n);
    FirebaseService.set('notices', n.id, n.toMap());
    PushService.send(audience, title, body);
  }

  /// Delivery windows that can still be picked: the next two hours-plus slots today, then tomorrow's.
  List<String> get slotChoices {
    final now = DateTime.now();
    const windows = [(7, 9), (11, 13), (17, 19), (19, 21)];
    String f(int h) => h == 12 ? '12 PM' : h > 12 ? '${h - 12} PM' : '$h AM';
    return [
      'Now · ~45 min',
      for (final w in windows) if (w.$1 > now.hour + 1) 'Today · ${f(w.$1)} – ${f(w.$2)}',
      for (final w in windows) 'Tomorrow · ${f(w.$1)} – ${f(w.$2)}',
    ];
  }

  /// Why the cart cannot be ordered right now, or null if it can.
  String? orderBlocker(CartTotals t) {
    if (!settings.storeOpen) return 'Store is closed right now';
    if (settings.minOrder > 0 && t.subtotal < settings.minOrder) return 'Minimum order is ₹${settings.minOrder}. Add ₹${settings.minOrder - t.subtotal} more';
    if (address.pincode.isNotEmpty && !settings.deliversTo(address.pincode)) return 'Sorry, we do not deliver to ${address.pincode} yet';
    if (address.distanceKm > settings.maxRadiusKm) return 'Sorry, we deliver within ${settings.maxRadiusKm.toStringAsFixed(0)} km only';
    return null;
  }

  Order placeOrder({required String payMethod, required String payStatus, required String slot, String? paymentId}) {
    final t = totals();
    final now = DateTime.now().millisecondsSinceEpoch;
    final order = Order(
      id: 'BM${100000 + _rand.nextInt(899999)}', customerPhone: session?.id ?? '', customerName: customerName,
      items: t.lines.map((l) => OrderItem(productId: l.product.id, name: l.product.name, emoji: l.product.emoji,
          image: l.product.image, tier: l.tier.label, qty: l.tier.qty, price: l.tier.price, count: l.line.count)).toList(),
      address: Address.fromMap(address.toMap()), subtotal: t.subtotal, deliveryFee: t.deliveryFee, discount: t.discount,
      total: t.total, contact: session?.phone ?? '', payMethod: payMethod, payStatus: payStatus, slot: slot, paymentId: paymentId,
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
    if (status == OS.packed && o.partnerId == null) {
      // Admin pressed "Packed": broadcast to every delivery partner who is signed in.
      _notify('delivery', 'New delivery request 🛵', 'Order #${o.id} · ${o.address.area} · ${o.address.distanceKm.toStringAsFixed(1)} km · earn ₹${settings.partnerPayout}');
    }
    _changed();
  }

  // ------------------------------------------------------------------ delivery requests
  /// Packed orders nobody has taken yet that this partner has not declined.
  List<Order> requestsFor(String partnerId) =>
      orders.where((o) => o.status == OS.packed && o.partnerId == null && !o.declinedBy.contains(partnerId)).toList();

  /// First partner to accept wins. Returns false if someone else already took it.
  bool acceptDelivery(String orderId, String partnerId) {
    final o = orders.where((x) => x.id == orderId).firstOrNull;
    final p = partner(partnerId);
    if (o == null || p == null || o.partnerId != null || o.status != OS.packed) return false;
    o.partnerId = partnerId;
    FirebaseService.set('orders', o.id, o.toMap());
    _notify(o.customerPhone, 'Delivery partner assigned 🛵', '${p.name} accepted your order #${o.id} and will pick it up shortly.');
    _notify('staff', 'Rider accepted', '${p.name} accepted #${o.id}');
    _changed();
    return true;
  }

  void declineDelivery(String orderId, String partnerId) {
    final o = orders.where((x) => x.id == orderId).firstOrNull;
    final p = partner(partnerId);
    if (o == null || p == null || o.partnerId != null) return;
    if (!o.declinedBy.contains(partnerId)) o.declinedBy.add(partnerId);
    FirebaseService.set('orders', o.id, o.toMap());
    _notify('staff', 'Rider declined', '${p.name} declined #${o.id}');
    final active = partners.where((x) => x.active && x.status == 'approved').map((x) => x.id);
    if (active.isNotEmpty && active.every(o.declinedBy.contains)) {
      _notify('staff', 'All riders declined #${o.id}', 'Open the order and assign a rider manually.');
    }
    _changed();
  }

  /// Owner/staff fallback when every rider declined.
  void assignPartner(String orderId, String partnerId) {
    final o = orders.where((x) => x.id == orderId).firstOrNull;
    if (o == null) return;
    o.partnerId = partnerId;
    FirebaseService.set('orders', o.id, o.toMap());
    _notify('delivery:$partnerId', 'Delivery assigned to you', 'Order #${o.id} → ${o.address.area}');
    _notify(o.customerPhone, 'Delivery partner assigned 🛵', '${partner(partnerId)?.name ?? 'A rider'} will deliver your order #${o.id}.');
    _changed();
  }

  DateTime _lastRiderWrite = DateTime.fromMillisecondsSinceEpoch(0);

  /// Rider's live position (written at most every ~12 s).
  void updateRiderLocation(String orderId, double lat, double lng) {
    final o = orders.where((x) => x.id == orderId).firstOrNull;
    if (o == null) return;
    o.riderLat = lat; o.riderLng = lng; o.riderAt = DateTime.now().millisecondsSinceEpoch;
    if (DateTime.now().difference(_lastRiderWrite).inSeconds < 12) { notifyListeners(); return; }
    _lastRiderWrite = DateTime.now();
    FirebaseService.set('orders', o.id, o.toMap());
    _save();
    notifyListeners();
  }

  /// Distance in km between two points, or null if either is unknown.
  double? kmBetween(double? aLat, double? aLng, double? bLat, double? bLng) =>
      (aLat == null || aLng == null || bLat == null || bLng == null) ? null : LocationService.km(aLat, aLng, bLat, bLng);

  // ------------------------------------------------------------------ notices
  Set<String> get audiences {
    final s = session;
    if (s == null) return {};
    return switch (s.role) {
      'owner' => {'staff', 'owner'},
      'staff' => approval == 'approved' ? {'staff'} : {},
      'delivery' => approval == 'approved' ? {'delivery:${s.id}', 'delivery'} : {},
      _ => {s.id, 'customers'},
    };
  }

  List<Notice> get myNotices => (notices.where((n) => audiences.contains(n.audience)).toList()..sort((a, b) => b.at.compareTo(a.at)));
  bool isRead(Notice n) => n.read || readIds.contains(n.id);
  int get unread => myNotices.where((n) => !isRead(n)).length;

  void markAllRead() {
    for (final n in myNotices) { readIds.add(n.id); }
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

  List<int> ordersByHour() {
    final h = List.filled(24, 0);
    for (final o in orders.where((o) => o.status != OS.cancelled)) { h[DateTime.fromMillisecondsSinceEpoch(o.createdAt).hour]++; }
    return h;
  }

  // ------------------------------------------------------------------ reorder & usuals
  /// Puts every still-available item of a past order back in the cart. Returns how many lines were added.
  int reorder(Order o) {
    var n = 0;
    for (final i in o.items) {
      final p = product(i.productId);
      if (p == null || !p.available || p.out || !p.tiers.any((t) => t.label == i.tier)) continue;
      final f = cart.where((l) => l.productId == i.productId && l.tier == i.tier).firstOrNull;
      if (f != null) { f.count += i.count; } else { cart.add(CartLine(i.productId, i.tier, i.count)); }
      n++;
    }
    _changed();
    return n;
  }

  /// Products this customer orders most, newest favourites first.
  List<Product> get usuals {
    final c = <String, int>{};
    for (final o in myOrders.where((o) => o.status != OS.cancelled)) {
      for (final i in o.items) { c[i.productId] = (c[i.productId] ?? 0) + i.count; }
    }
    final ids = c.keys.toList()..sort((a, b) => c[b]!.compareTo(c[a]!));
    return ids.map(product).whereType<Product>().where((p) => p.available).take(10).toList();
  }

  // ------------------------------------------------------------------ search
  void rememberSearch(String q) {
    q = q.trim();
    if (q.length < 2) return;
    recentSearches.remove(q);
    recentSearches.insert(0, q);
    if (recentSearches.length > 8) recentSearches = recentSearches.sublist(0, 8);
    _save();
    notifyListeners();
  }

  void setLanguage(String code) {
    Lang.code = code;
    _save();
    notifyListeners();
  }

  void clearSearches() { recentSearches.clear(); _save(); notifyListeners(); }

  /// Best sellers across all orders this phone can see, falling back to featured items.
  List<Product> get popular {
    final c = <String, int>{};
    for (final o in orders) { for (final i in o.items) { c[i.productId] = (c[i.productId] ?? 0) + i.count; } }
    final list = shelf.toList()..sort((a, b) => (c[b.id] ?? (b.featured ? 1 : 0)).compareTo(c[a.id] ?? (a.featured ? 1 : 0)));
    return list.take(8).toList();
  }

  /// Search that forgives small spelling mistakes ("tamato", "spinch").
  List<Product> search(String q, {String cat = ''}) {
    final words = q.toLowerCase().trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final pool = shelf.where((p) => cat.isEmpty || p.category == cat).toList();
    if (words.isEmpty) return pool;
    int score(Product p) {
      final hay = '${p.name} ${p.category} ${p.description}'.toLowerCase();
      final tokens = hay.split(RegExp(r'[^a-z0-9]+')).where((t) => t.isNotEmpty).toList();
      var total = 0;
      for (final w in words) {
        if (p.name.toLowerCase().contains(w)) { total += 3; continue; }
        if (hay.contains(w)) { total += 2; continue; }
        final allowed = w.length <= 4 ? 1 : 2;
        if (tokens.any((t) => _near(w, t.length > w.length + 1 ? t.substring(0, w.length) : t, allowed))) { total += 1; continue; }
        return 0;
      }
      return total;
    }
    final scored = [for (final p in pool) (p, score(p))].where((e) => e.$2 > 0).toList()..sort((a, b) => b.$2.compareTo(a.$2));
    return scored.map((e) => e.$1).toList();
  }

  static bool _near(String a, String b, int max) {
    if ((a.length - b.length).abs() > max) return false;
    var prev = List.generate(b.length + 1, (i) => i);
    for (var i = 1; i <= a.length; i++) {
      final cur = [i, ...List.filled(b.length, 0)];
      for (var j = 1; j <= b.length; j++) {
        cur[j] = [prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1)].reduce(min);
      }
      prev = cur;
    }
    return prev[b.length] <= max;
  }

  // ------------------------------------------------------------------ ratings
  /// Customer rates a delivered order (and its rider). Each order can be rated once.
  void rateOrder(String orderId, int stars, int riderStars, String review) {
    final o = orders.where((x) => x.id == orderId).firstOrNull;
    if (o == null || o.rating > 0 || o.status != OS.delivered) return;
    o.rating = stars.clamp(1, 5); o.riderRating = riderStars.clamp(0, 5); o.review = review.trim();
    FirebaseService.set('orders', o.id, o.toMap());
    for (final id in o.items.map((i) => i.productId).toSet()) {
      final p = product(id);
      if (p == null) continue;
      p.ratingSum += o.rating; p.ratingCount++;
      FirebaseService.addRating('products', p.id, 'ratingSum', 'ratingCount', o.rating);
    }
    final r = partner(o.partnerId);
    if (r != null && o.riderRating > 0) {
      r.ratingSum += o.riderRating; r.ratingCount++;
      FirebaseService.addRating('partners', r.id, 'ratingSum', 'ratingCount', o.riderRating);
    }
    if (o.rating <= 2) _notify('owner', 'Low rating ⭐${o.rating}', '#${o.id}${o.review.isEmpty ? '' : ': "${o.review}"'}', kind: 'system');
    _changed();
  }

  // ------------------------------------------------------------------ owner broadcast
  void broadcast(String title, String body) {
    _notify('customers', title.trim(), body.trim(), kind: 'offer');
    _changed();
  }

  // ------------------------------------------------------------------ subscriptions
  List<Subscription> get mySubscriptions => subscriptions.where((x) => x.customerId == session?.id).toList();

  void saveSubscription(Subscription x) {
    final i = subscriptions.indexWhere((e) => e.id == x.id);
    i >= 0 ? subscriptions[i] = x : subscriptions.add(x);
    FirebaseService.set('subscriptions', x.id, x.toMap());
    _changed();
  }

  Subscription newSubscription(String productId, String tier, int count, String frequency) => Subscription(
        id: _uid('sub'), customerId: session?.id ?? '', customerName: customerName, contact: session?.phone ?? '',
        productId: productId, tier: tier, count: count, frequency: frequency,
        startAt: DateTime.now().add(const Duration(days: 1)).millisecondsSinceEpoch, address: Address.fromMap(address.toMap()));

  void deleteSubscription(String id) {
    subscriptions.removeWhere((e) => e.id == id);
    FirebaseService.delete('subscriptions', id);
    _changed();
  }

  void toggleSkip(Subscription x, DateTime d) {
    final k = Subscription.day(d);
    x.skips.contains(k) ? x.skips.remove(k) : x.skips.add(k);
    x.skips.removeWhere((e) => e.compareTo(Subscription.day(DateTime.now())) < 0);
    saveSubscription(x);
  }

  /// Subscriptions due on [d] that have no order yet.
  List<Subscription> dueOn(DateTime d) =>
      subscriptions.where((x) => x.dueOn(d) && x.lastMadeFor != Subscription.day(d) && product(x.productId) != null).toList();

  /// Owner / staff: turn the day's subscriptions into normal cash-on-delivery orders.
  int makeSubscriptionOrders(DateTime d) {
    var n = 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final x in dueOn(d)) {
      final p = product(x.productId)!;
      final t = p.tiers.where((e) => e.label == x.tier).firstOrNull ?? p.tiers.first;
      final sub = t.price * x.count;
      final o = Order(
        id: 'BM${100000 + _rand.nextInt(899999)}', customerPhone: x.customerId, customerName: x.customerName,
        items: [OrderItem(productId: p.id, name: p.name, emoji: p.emoji, image: p.image, tier: t.label, qty: t.qty, price: t.price, count: x.count)],
        address: x.address, subtotal: sub, deliveryFee: 0, discount: 0, total: sub, contact: x.contact,
        payMethod: 'cod', payStatus: 'pending', slot: 'Subscription · ${Subscription.day(d)} · 6 – 8 AM', subscriptionId: x.id,
        status: OS.confirmed, timeline: [TimelineEntry(OS.placed, now), TimelineEntry(OS.confirmed, now)], createdAt: now,
      );
      orders.insert(0, o);
      FirebaseService.set('orders', o.id, o.toMap());
      p.stock = max(0, double.parse((p.stock - t.qty * x.count).toStringAsFixed(2)));
      FirebaseService.set('products', p.id, p.toMap());
      x.lastMadeFor = Subscription.day(d);
      FirebaseService.set('subscriptions', x.id, x.toMap());
      _notify(x.customerId, 'Subscription order 🥛', '${p.name} × ${x.count} is scheduled for ${Subscription.day(d)} morning.');
      n++;
    }
    _changed();
    return n;
  }
}
