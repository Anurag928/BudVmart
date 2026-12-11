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
  Product({
    required this.id, required this.name, required this.category, required this.emoji,
    this.description = '', this.unit = 'kg', this.image, required this.tiers, this.stock = 0,
    this.lowStockAt = 8, this.available = true, this.featured = false, this.offerPercent = 0, int? createdAt,
  }) : createdAt = createdAt ?? DateTime.now().millisecondsSinceEpoch;

  bool get low => stock <= lowStockAt;
  bool get out => stock <= 0;
  int get fromPrice => tiers.isEmpty ? 0 : tiers.map((t) => t.price).reduce((a, b) => a < b ? a : b);

  Product copy() => Product.fromMap(toMap());
  Map<String, dynamic> toMap() => {
        'id': id, 'name': name, 'category': category, 'emoji': emoji, 'description': description, 'unit': unit,
        if (image != null) 'image': image, 'tiers': tiers.map((t) => t.toMap()).toList(), 'stock': stock,
        'lowStockAt': lowStockAt, 'available': available, 'featured': featured, 'offerPercent': offerPercent,
        'createdAt': createdAt,
      };
  factory Product.fromMap(Map m) => Product(
        id: m['id'], name: m['name'], category: m['category'], emoji: m['emoji'] ?? '🛒',
        description: m['description'] ?? '', unit: m['unit'] ?? 'kg', image: m['image'],
        tiers: ((m['tiers'] ?? []) as List).map((e) => Tier.fromMap(e)).toList(),
        stock: _n(m['stock'], 0.0), lowStockAt: _n(m['lowStockAt'], 8.0), available: m['available'] ?? true,
        featured: m['featured'] ?? false, offerPercent: _n(m['offerPercent'], 0), createdAt: _n(m['createdAt'], 0),
      );
}

class ShopCategory {
  String slug, name, emoji, blurb;
  int from, to;
  ShopCategory(this.slug, this.name, this.emoji, this.blurb, this.from, this.to);
  Map<String, dynamic> toMap() => {'slug': slug, 'name': name, 'emoji': emoji, 'blurb': blurb, 'from': from, 'to': to};
  factory ShopCategory.fromMap(Map m) =>
      ShopCategory(m['slug'], m['name'], m['emoji'], m['blurb'] ?? '', _n(m['from'], 0xFFA9EABC), _n(m['to'], 0xFF3FC070));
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
  String label, line1, area, pincode; double distanceKm;
  Address({this.label = 'Home', this.line1 = '', this.area = 'Indiranagar', this.pincode = '560038', this.distanceKm = 3.2});
  String get full => [if (line1.isNotEmpty) line1, area, pincode].join(', ');
  Map<String, dynamic> toMap() => {'label': label, 'line1': line1, 'area': area, 'pincode': pincode, 'distanceKm': distanceKm};
  factory Address.fromMap(Map m) => Address(label: m['label'] ?? 'Home', line1: m['line1'] ?? '', area: m['area'] ?? '',
      pincode: m['pincode'] ?? '', distanceKm: _n(m['distanceKm'], 3.0));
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
  Order({required this.id, required this.customerPhone, required this.customerName, required this.items,
      required this.address, required this.subtotal, required this.deliveryFee, required this.discount,
      required this.total, this.status = OS.placed, this.payMethod = 'cod', this.payStatus = 'pending',
      this.slot = 'Now · 45 min', this.paymentId, this.partnerId, this.handledBy, required this.timeline, required this.createdAt});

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
      };
  factory Order.fromMap(Map m) => Order(
        id: m['id'], customerPhone: m['customerPhone'] ?? '', customerName: m['customerName'] ?? 'Customer',
        status: m['status'], payMethod: m['payMethod'] ?? 'cod', payStatus: m['payStatus'] ?? 'pending',
        slot: m['slot'] ?? '', paymentId: m['paymentId'], partnerId: m['partnerId'], handledBy: m['handledBy'],
        items: ((m['items'] ?? []) as List).map((e) => OrderItem.fromMap(e)).toList(),
        address: Address.fromMap(m['address'] ?? {}), subtotal: _n(m['subtotal'], 0), deliveryFee: _n(m['deliveryFee'], 0),
        discount: _n(m['discount'], 0), total: _n(m['total'], 0),
        timeline: ((m['timeline'] ?? []) as List).map((e) => TimelineEntry.fromMap(e)).toList(),
        createdAt: _n(m['createdAt'], 0),
      );
}

class Staff {
  String id, name, pin; bool active, products, prices, inventory, orders;
  Staff({required this.id, required this.name, required this.pin, this.active = true,
      this.products = false, this.prices = false, this.inventory = true, this.orders = true});
  Map<String, dynamic> toMap() => {'id': id, 'name': name, 'pin': pin, 'active': active, 'products': products,
        'prices': prices, 'inventory': inventory, 'orders': orders};
  factory Staff.fromMap(Map m) => Staff(id: m['id'], name: m['name'], pin: m['pin'], active: m['active'] ?? true,
      products: m['products'] ?? false, prices: m['prices'] ?? false, inventory: m['inventory'] ?? true, orders: m['orders'] ?? true);
}

class Partner {
  String id, name, phone, pin, vehicle; bool active; double rating;
  Partner({required this.id, required this.name, required this.phone, required this.pin, this.vehicle = '', this.active = true, this.rating = 4.7});
  Map<String, dynamic> toMap() => {'id': id, 'name': name, 'phone': phone, 'pin': pin, 'vehicle': vehicle, 'active': active, 'rating': rating};
  factory Partner.fromMap(Map m) => Partner(id: m['id'], name: m['name'], phone: m['phone'], pin: m['pin'],
      vehicle: m['vehicle'] ?? '', active: m['active'] ?? true, rating: _n(m['rating'], 4.7));
}

class PromoBanner {
  String id, title, subtitle, emoji; int from, to; bool active;
  PromoBanner({required this.id, required this.title, required this.subtitle, required this.emoji, required this.from, required this.to, this.active = true});
  Map<String, dynamic> toMap() => {'id': id, 'title': title, 'subtitle': subtitle, 'emoji': emoji, 'from': from, 'to': to, 'active': active};
  factory PromoBanner.fromMap(Map m) => PromoBanner(id: m['id'], title: m['title'], subtitle: m['subtitle'] ?? '', emoji: m['emoji'] ?? '🥬',
      from: _n(m['from'], 0xFF0F4F2D), to: _n(m['to'], 0xFF1FA352), active: m['active'] ?? true);
}

class Settings {
  bool storeOpen; int freeAbove, baseFee, perKmFee, partnerPayout; double maxRadiusKm; String storeName;
  Settings({this.storeOpen = true, this.freeAbove = 200, this.baseFee = 25, this.perKmFee = 5, this.partnerPayout = 30,
      this.maxRadiusKm = 12, this.storeName = 'BudvMart'});
  Map<String, dynamic> toMap() => {'id': 'main', 'storeOpen': storeOpen, 'freeAbove': freeAbove, 'baseFee': baseFee,
        'perKmFee': perKmFee, 'partnerPayout': partnerPayout, 'maxRadiusKm': maxRadiusKm, 'storeName': storeName};
  factory Settings.fromMap(Map m) => Settings(storeOpen: m['storeOpen'] ?? true, freeAbove: _n(m['freeAbove'], 200),
      baseFee: _n(m['baseFee'], 25), perKmFee: _n(m['perKmFee'], 5), partnerPayout: _n(m['partnerPayout'], 30),
      maxRadiusKm: _n(m['maxRadiusKm'], 12.0), storeName: m['storeName'] ?? 'BudvMart');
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
