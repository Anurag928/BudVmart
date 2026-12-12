T _n<T extends num>(dynamic v, T d) => v is num ? (d is int ? v.toInt() as T : v.toDouble() as T) : d;

class OS {
  static const placed = 'placed', confirmed = 'confirmed', packed = 'packed',
      out = 'out_for_delivery', delivered = 'delivered', cancelled = 'cancelled';
  static const flow = [placed, confirmed, packed, out, delivered];
  static const labels = {
    placed: 'Placed', confirmed: 'Confirmed', packed: 'Packed', out: 'Out for delivery',
    delivered: 'Delivered', cancelled: 'Cancelled',
  };
}

class Tier {
  String label; double qty; int price; int? mrp;
  Tier(this.label, this.qty, this.price, [this.mrp]);
  Map<String, dynamic> toMap() => {'label': label, 'qty': qty, 'price': price, if (mrp != null) 'mrp': mrp};
  factory Tier.fromMap(Map m) => Tier(m['label'], _n(m['qty'], 1.0), _n(m['price'], 0), m['mrp'] == null ? null : _n(m['mrp'], 0));
}

class Product {
  String id, name, category, emoji, description, unit;
  String? image;
  List<Tier> tiers;
  double stock, lowStockAt;
  bool available, featured;
  int offerPercent;
  int createdAt;
  int ratingSum, ratingCount;
  Product({
    required this.id, required this.name, required this.category, required this.emoji,
    this.description = '', this.unit = 'kg', this.image, required this.tiers, this.stock = 0,
    this.lowStockAt = 8, this.available = true, this.featured = false, this.offerPercent = 0, int? createdAt, this.ratingSum = 0, this.ratingCount = 0,
  }) : createdAt = createdAt ?? DateTime.now().millisecondsSinceEpoch;

  double get rating => ratingCount == 0 ? 0 : ratingSum / ratingCount;
  bool get low => stock <= lowStockAt;
  bool get out => stock <= 0;
  int get fromPrice => tiers.isEmpty ? 0 : tiers.map((t) => t.price).reduce((a, b) => a < b ? a : b);

  Product copy() => Product.fromMap(toMap());
  Map<String, dynamic> toMap() => {
        'id': id, 'name': name, 'category': category, 'emoji': emoji, 'description': description, 'unit': unit,
        if (image != null) 'image': image, 'tiers': tiers.map((t) => t.toMap()).toList(), 'stock': stock,
        'lowStockAt': lowStockAt, 'available': available, 'featured': featured, 'offerPercent': offerPercent,
        'createdAt': createdAt, 'ratingSum': ratingSum, 'ratingCount': ratingCount,
      };
  factory Product.fromMap(Map m) => Product(
        id: m['id'], name: m['name'], category: m['category'], emoji: m['emoji'] ?? '🛒',
        description: m['description'] ?? '', unit: m['unit'] ?? 'kg', image: m['image'],
        tiers: ((m['tiers'] ?? []) as List).map((e) => Tier.fromMap(e)).toList(),
        stock: _n(m['stock'], 0.0), lowStockAt: _n(m['lowStockAt'], 8.0), available: m['available'] ?? true,
        featured: m['featured'] ?? false, offerPercent: _n(m['offerPercent'], 0), createdAt: _n(m['createdAt'], 0),
        ratingSum: _n(m['ratingSum'], 0), ratingCount: _n(m['ratingCount'], 0),
      );
}

class ShopCategory {
  String slug, name, emoji, blurb, image;
  int from, to;
  ShopCategory(this.slug, this.name, this.emoji, this.blurb, this.from, this.to, {this.image = ''});
  Map<String, dynamic> toMap() => {'slug': slug, 'name': name, 'emoji': emoji, 'blurb': blurb, 'from': from, 'to': to, 'image': image};
  factory ShopCategory.fromMap(Map m) => ShopCategory(m['slug'], m['name'], m['emoji'], m['blurb'] ?? '',
      _n(m['from'], 0xFFA9EABC), _n(m['to'], 0xFF3FC070), image: m['image'] ?? '');
}

class CartLine {
  String productId, tier; int count;
  CartLine(this.productId, this.tier, this.count);
  Map<String, dynamic> toMap() => {'productId': productId, 'tier': tier, 'count': count};
  factory CartLine.fromMap(Map m) => CartLine(m['productId'], m['tier'], _n(m['count'], 1));
}

class OrderItem {
  String productId, name, emoji, tier; String? image; double qty; int price, count;
  OrderItem({required this.productId, required this.name, required this.emoji, this.image, required this.tier,
      required this.qty, required this.price, required this.count});
  Map<String, dynamic> toMap() => {'productId': productId, 'name': name, 'emoji': emoji, if (image != null) 'image': image,
        'tier': tier, 'qty': qty, 'price': price, 'count': count};
  factory OrderItem.fromMap(Map m) => OrderItem(productId: m['productId'], name: m['name'], emoji: m['emoji'] ?? '🛒',
      image: m['image'], tier: m['tier'], qty: _n(m['qty'], 1.0), price: _n(m['price'], 0), count: _n(m['count'], 1));
}

class Address {
  String label, line1, area, pincode; double distanceKm; double? lat, lng;
  Address({this.label = 'Home', this.line1 = '', this.area = 'Indiranagar', this.pincode = '560038', this.distanceKm = 3.2, this.lat, this.lng});
  String get full => [if (line1.isNotEmpty) line1, area, pincode].join(', ');
  Map<String, dynamic> toMap() => {'label': label, 'line1': line1, 'area': area, 'pincode': pincode, 'distanceKm': distanceKm, if (lat != null) 'lat': lat, if (lng != null) 'lng': lng};
  factory Address.fromMap(Map m) => Address(label: m['label'] ?? 'Home', line1: m['line1'] ?? '', area: m['area'] ?? '',
      pincode: m['pincode'] ?? '', distanceKm: _n(m['distanceKm'], 3.0),
      lat: m['lat'] == null ? null : _n(m['lat'], 0.0), lng: m['lng'] == null ? null : _n(m['lng'], 0.0));
}

class TimelineEntry {
  String status; int at;
  TimelineEntry(this.status, this.at);
  Map<String, dynamic> toMap() => {'status': status, 'at': at};
  factory TimelineEntry.fromMap(Map m) => TimelineEntry(m['status'], _n(m['at'], 0));
}

class Order {
  String id, customerPhone, customerName, status, payMethod, payStatus, slot;
  String? paymentId, partnerId, handledBy;
  List<OrderItem> items; Address address;
  int subtotal, deliveryFee, discount, total, createdAt;
  List<TimelineEntry> timeline;
  List<String> declinedBy;
  double? riderLat, riderLng; int riderAt; String contact;
  int rating, riderRating; String review; String? subscriptionId;
  Order({required this.id, required this.customerPhone, required this.customerName, required this.items,
      required this.address, required this.subtotal, required this.deliveryFee, required this.discount,
      required this.total, this.status = OS.placed, this.payMethod = 'cod', this.payStatus = 'pending',
      this.slot = 'Now · 45 min', this.paymentId, this.partnerId, this.handledBy, required this.timeline, required this.createdAt,
      List<String>? declinedBy, this.riderLat, this.riderLng, this.riderAt = 0, this.contact = '', this.rating = 0, this.riderRating = 0, this.review = '', this.subscriptionId}) : declinedBy = declinedBy ?? [];

  int at(String s) => timeline.where((t) => t.status == s).map((t) => t.at).firstOrNull ?? 0;
  bool get active => status != OS.delivered && status != OS.cancelled;
  int get itemCount => items.fold(0, (a, i) => a + i.count);

  Map<String, dynamic> toMap() => {
        'id': id, 'customerPhone': customerPhone, 'customerName': customerName, 'status': status,
        'payMethod': payMethod, 'payStatus': payStatus, 'slot': slot,
        if (paymentId != null) 'paymentId': paymentId, if (partnerId != null) 'partnerId': partnerId,
        if (handledBy != null) 'handledBy': handledBy, 'items': items.map((e) => e.toMap()).toList(),
        'address': address.toMap(), 'subtotal': subtotal, 'deliveryFee': deliveryFee, 'discount': discount,
        'total': total, 'timeline': timeline.map((e) => e.toMap()).toList(), 'createdAt': createdAt,
        'declinedBy': declinedBy, 'contact': contact, if (riderLat != null) 'riderLat': riderLat, if (riderLng != null) 'riderLng': riderLng, 'riderAt': riderAt,
        'rating': rating, 'riderRating': riderRating, 'review': review, if (subscriptionId != null) 'subscriptionId': subscriptionId,
      };
  factory Order.fromMap(Map m) => Order(
        id: m['id'], customerPhone: m['customerPhone'] ?? '', customerName: m['customerName'] ?? 'Customer',
        status: m['status'], payMethod: m['payMethod'] ?? 'cod', payStatus: m['payStatus'] ?? 'pending',
        slot: m['slot'] ?? '', paymentId: m['paymentId'], partnerId: m['partnerId'], handledBy: m['handledBy'],
        items: ((m['items'] ?? []) as List).map((e) => OrderItem.fromMap(e)).toList(),
        address: Address.fromMap(m['address'] ?? {}), subtotal: _n(m['subtotal'], 0), deliveryFee: _n(m['deliveryFee'], 0),
        discount: _n(m['discount'], 0), total: _n(m['total'], 0),
        timeline: ((m['timeline'] ?? []) as List).map((e) => TimelineEntry.fromMap(e)).toList(),
        createdAt: _n(m['createdAt'], 0), declinedBy: ((m['declinedBy'] ?? []) as List).cast<String>(),
        riderLat: m['riderLat'] == null ? null : _n(m['riderLat'], 0.0), riderLng: m['riderLng'] == null ? null : _n(m['riderLng'], 0.0),
        riderAt: _n(m['riderAt'], 0), contact: m['contact'] ?? '',
        rating: _n(m['rating'], 0), riderRating: _n(m['riderRating'], 0), review: m['review'] ?? '', subscriptionId: m['subscriptionId'],
      );
}

class Staff {
  String id, name, pin, phone, status; bool active, products, prices, inventory, orders;
  Staff({required this.id, required this.name, required this.pin, this.phone = '', this.status = 'approved', this.active = true,
      this.products = false, this.prices = false, this.inventory = true, this.orders = true});
  Map<String, dynamic> toMap() => {'id': id, 'name': name, 'pin': pin, 'phone': phone, 'status': status, 'active': active, 'products': products,
        'prices': prices, 'inventory': inventory, 'orders': orders};
  factory Staff.fromMap(Map m) => Staff(id: m['id'], name: m['name'], pin: m['pin'], phone: m['phone'] ?? '', status: m['status'] ?? 'approved', active: m['active'] ?? true,
      products: m['products'] ?? false, prices: m['prices'] ?? false, inventory: m['inventory'] ?? true, orders: m['orders'] ?? true);
}

class Partner {
  String id, name, phone, pin, vehicle, status; bool active; int ratingSum, ratingCount;
  Partner({required this.id, required this.name, required this.phone, required this.pin, this.vehicle = '', this.status = 'approved', this.active = true, this.ratingSum = 0, this.ratingCount = 0});
  /// Average of customer ratings; new riders show 5.0 until rated.
  double get rating => ratingCount == 0 ? 5.0 : ratingSum / ratingCount;
  Map<String, dynamic> toMap() => {'id': id, 'name': name, 'phone': phone, 'pin': pin, 'vehicle': vehicle, 'status': status, 'active': active, 'ratingSum': ratingSum, 'ratingCount': ratingCount};
  factory Partner.fromMap(Map m) => Partner(id: m['id'], name: m['name'], phone: m['phone'], pin: m['pin'], status: m['status'] ?? 'approved',
      vehicle: m['vehicle'] ?? '', active: m['active'] ?? true, ratingSum: _n(m['ratingSum'], 0), ratingCount: _n(m['ratingCount'], 0));
}

class PromoBanner {
  String id, title, subtitle, emoji, image; int from, to; bool active;
  PromoBanner({required this.id, required this.title, required this.subtitle, required this.emoji, required this.from, required this.to, this.active = true, this.image = ''});
  Map<String, dynamic> toMap() => {'id': id, 'title': title, 'subtitle': subtitle, 'emoji': emoji, 'from': from, 'to': to, 'active': active, 'image': image};
  factory PromoBanner.fromMap(Map m) => PromoBanner(id: m['id'], title: m['title'], subtitle: m['subtitle'] ?? '', emoji: m['emoji'] ?? '🥬',
      from: _n(m['from'], 0xFF0F4F2D), to: _n(m['to'], 0xFF1FA352), active: m['active'] ?? true, image: m['image'] ?? '');
}

class Settings {
  bool storeOpen; int freeAbove, baseFee, perKmFee, partnerPayout, minOrder; double maxRadiusKm; String storeName; double? storeLat, storeLng;
  /// Pincodes the store delivers to. Empty means every pincode inside the radius.
  List<String> pincodes;
  Settings({this.storeLat, this.storeLng, this.storeOpen = true, this.minOrder = 0, List<String>? pincodes, this.freeAbove = 200, this.baseFee = 25, this.perKmFee = 5, this.partnerPayout = 30,
      this.maxRadiusKm = 12, this.storeName = 'BudvMart'}) : pincodes = pincodes ?? [];
  bool deliversTo(String pin) => pincodes.isEmpty || pincodes.contains(pin.trim());
  Map<String, dynamic> toMap() => {'id': 'main', 'storeOpen': storeOpen, 'freeAbove': freeAbove, 'baseFee': baseFee,
        'perKmFee': perKmFee, 'partnerPayout': partnerPayout, 'maxRadiusKm': maxRadiusKm, 'storeName': storeName, 'minOrder': minOrder, 'pincodes': pincodes,
        if (storeLat != null) 'storeLat': storeLat, if (storeLng != null) 'storeLng': storeLng};
  factory Settings.fromMap(Map m) => Settings(storeOpen: m['storeOpen'] ?? true, freeAbove: _n(m['freeAbove'], 200),
      baseFee: _n(m['baseFee'], 25), perKmFee: _n(m['perKmFee'], 5), partnerPayout: _n(m['partnerPayout'], 30),
      maxRadiusKm: _n(m['maxRadiusKm'], 12.0), storeName: m['storeName'] ?? 'BudvMart', minOrder: _n(m['minOrder'], 0),
      pincodes: ((m['pincodes'] ?? []) as List).map((e) => '$e').toList(),
      storeLat: m['storeLat'] == null ? null : _n(m['storeLat'], 0.0), storeLng: m['storeLng'] == null ? null : _n(m['storeLng'], 0.0));
}

class Notice {
  String id, audience, title, body, kind; int at; bool read;
  Notice({required this.id, required this.audience, required this.title, required this.body, this.kind = 'order', required this.at, this.read = false});
  Map<String, dynamic> toMap() => {'id': id, 'audience': audience, 'title': title, 'body': body, 'kind': kind, 'at': at, 'read': read};
  factory Notice.fromMap(Map m) => Notice(id: m['id'], audience: m['audience'], title: m['title'], body: m['body'],
      kind: m['kind'] ?? 'order', at: _n(m['at'], 0), read: m['read'] ?? false);
}

class Session {
  String role, id, name; String? phone;
  Session(this.role, this.id, this.name, [this.phone]);
  Map<String, dynamic> toMap() => {'role': role, 'id': id, 'name': name, if (phone != null) 'phone': phone};
  factory Session.fromMap(Map m) => Session(m['role'], m['id'], m['name'], m['phone']);
}

/// A repeating delivery, e.g. 1 litre of milk every morning.
class Subscription {
  String id, customerId, customerName, contact, productId, tier, frequency; // frequency: daily | alternate
  int count, startAt; bool active; Address address;
  List<String> skips; // yyyy-mm-dd dates the customer skipped
  String lastMadeFor; // yyyy-mm-dd of the last day an order was created for
  Subscription({required this.id, required this.customerId, required this.customerName, this.contact = '', required this.productId,
      required this.tier, this.frequency = 'daily', this.count = 1, required this.startAt, this.active = true, required this.address,
      List<String>? skips, this.lastMadeFor = ''}) : skips = skips ?? [];

  static String day(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Whether a delivery is due on [d].
  bool dueOn(DateTime d) {
    if (!active || skips.contains(day(d))) return false;
    final start = DateTime.fromMillisecondsSinceEpoch(startAt);
    final days = DateTime(d.year, d.month, d.day).difference(DateTime(start.year, start.month, start.day)).inDays;
    if (days < 0) return false;
    return frequency == 'daily' || days.isEven;
  }

  Map<String, dynamic> toMap() => {'id': id, 'customerId': customerId, 'customerName': customerName, 'contact': contact,
        'productId': productId, 'tier': tier, 'frequency': frequency, 'count': count, 'startAt': startAt, 'active': active,
        'address': address.toMap(), 'skips': skips, 'lastMadeFor': lastMadeFor};
  factory Subscription.fromMap(Map m) => Subscription(id: m['id'], customerId: m['customerId'] ?? '', customerName: m['customerName'] ?? 'Customer',
      contact: m['contact'] ?? '', productId: m['productId'] ?? '', tier: m['tier'] ?? '', frequency: m['frequency'] ?? 'daily',
      count: _n(m['count'], 1), startAt: _n(m['startAt'], 0), active: m['active'] ?? true, address: Address.fromMap(m['address'] ?? {}),
      skips: ((m['skips'] ?? []) as List).map((e) => '$e').toList(), lastMadeFor: m['lastMadeFor'] ?? '');
}
