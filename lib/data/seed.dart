import 'dart:math';
import '../models/models.dart';

List<Tier> _kg(int perKg) => [
      Tier('250g', .25, (perKg * .25).round()), Tier('500g', .5, (perKg * .5).round()),
      Tier('750g', .75, (perKg * .75).round()), Tier('1kg', 1, perKg),
    ];

List<ShopCategory> seedCategories() => [
      ShopCategory('vegetables', 'Vegetables', '🥬', 'From 250g', 0xFFA9EABC, 0xFF3FC070, image: 'assets/img/cat_vegetables.jpg'),
      ShopCategory('fruits', 'Fruits', '🥭', 'From 500g', 0xFFFFE49A, 0xFFFFBE3B, image: 'assets/img/cat_fruits.jpg'),
      ShopCategory('flowers', 'Flowers', '🌹', 'From 50g', 0xFFFFC2CE, 0xFFFF7A93, image: 'assets/img/cat_flowers.jpg'),
      ShopCategory('groceries', 'Groceries', '🍚', 'Daily packs', 0xFFF3DFB6, 0xFFD9A85B, image: 'assets/img/cat_groceries.jpg'),
      ShopCategory('juices', 'Juices', '🧃', 'Cold pressed', 0xFFFFD3A6, 0xFFFF9A4D, image: 'assets/img/cat_juices.jpg'),
      ShopCategory('dairy', 'Dairy', '🥛', 'Morning milk', 0xFFE4F0FF, 0xFF9CC4F5, image: 'assets/img/cat_dairy.jpg'),
    ];

List<Product> seedProducts() => [
      Product(id: 'p1', image: 'assets/img/p1.jpg', name: 'Country Tomatoes', category: 'vegetables', emoji: '🍅', description: 'Sun-ripened, tangy tomatoes picked this morning.', tiers: _kg(40), stock: 62, featured: true),
      Product(id: 'p2', image: 'assets/img/p2.jpg', name: 'Fresh Coriander', category: 'vegetables', emoji: '🌿', description: 'Fragrant bunches, harvested at dawn.', unit: 'bunch', tiers: [Tier('100g bunch', 1, 15)], stock: 40, lowStockAt: 10),
      Product(id: 'p3', image: 'assets/img/p3.jpg', name: 'Baby Spinach', category: 'vegetables', emoji: '🥬', description: 'Tender organic baby spinach, triple washed.', tiers: _kg(60), stock: 18),
      Product(id: 'p4', image: 'assets/img/p4.jpg', name: 'Red Onions', category: 'vegetables', emoji: '🧅', description: 'Firm, pungent Nashik onions.', tiers: _kg(36), stock: 90),
      Product(id: 'p5', image: 'assets/img/p5.jpg', name: 'Carrots', category: 'vegetables', emoji: '🥕', description: 'Crunchy, sweet Ooty carrots.', tiers: _kg(52), stock: 5, offerPercent: 10),
      Product(id: 'p6', image: 'assets/img/p6.jpg', name: 'Alphonso Mangoes', category: 'fruits', emoji: '🥭', description: 'The king of mangoes, Ratnagiri grown.', tiers: [Tier('500g', .5, 90), Tier('1kg', 1, 180)], stock: 35, featured: true),
      Product(id: 'p7', image: 'assets/img/p7.jpg', name: 'Allahabad Guava', category: 'fruits', emoji: '🍈', description: 'Sweet, fragrant pink-pulp guavas.', tiers: [Tier('500g', .5, 42), Tier('1kg', 1, 84)], stock: 24),
      Product(id: 'p8', image: 'assets/img/p8.jpg', name: 'Kashmiri Apples', category: 'fruits', emoji: '🍎', description: 'Crisp, juicy, farm direct.', tiers: _kg(160), stock: 40, offerPercent: 15),
      Product(id: 'p9', image: 'assets/img/p9.jpg', name: 'Desi Red Roses', category: 'flowers', emoji: '🌹', description: 'Picked at 6 AM, fragrant and fresh.', tiers: [Tier('50g', .05, 25), Tier('100g', .1, 45), Tier('200g', .2, 85)], stock: 9, featured: true),
      Product(id: 'p10', image: 'assets/img/p10.jpg', name: 'Marigold Garland', category: 'flowers', emoji: '🌼', description: 'Temple-grade marigold, freshly strung.', unit: 'pc', tiers: [Tier('1 garland', 1, 40), Tier('3 garlands', 3, 110)], stock: 25, lowStockAt: 10),
      Product(id: 'p11', image: 'assets/img/p11.jpg', name: 'Aged Basmati Rice', category: 'groceries', emoji: '🍚', description: 'Long grain, aromatic, aged 2 years.', unit: 'pc', tiers: [Tier('1 kg pack', 1, 115, 144), Tier('5 kg pack', 5, 560, 700)], stock: 50, offerPercent: 20, featured: true, lowStockAt: 10),
      Product(id: 'p12', image: 'assets/img/p12.jpg', name: 'Toor Dal', category: 'groceries', emoji: '🫘', description: 'Unpolished, protein-rich toor dal.', unit: 'pc', tiers: [Tier('1 kg pack', 1, 155)], stock: 30, lowStockAt: 10),
      Product(id: 'p13', image: 'assets/img/p13.jpg', name: 'Orange Juice', category: 'juices', emoji: '🍊', description: 'Cold pressed, no added sugar.', unit: 'pc', tiers: [Tier('250ml', 1, 60), Tier('1 L', 4, 210)], stock: 30, lowStockAt: 10),
      Product(id: 'p14', image: 'assets/img/p14.jpg', name: 'Sugarcane Juice', category: 'juices', emoji: '🥤', description: 'Pressed fresh with ginger and lemon.', unit: 'pc', tiers: [Tier('300ml', 1, 40)], stock: 6, lowStockAt: 10),
      Product(id: 'p15', image: 'assets/img/p15.jpg', name: 'Farm Fresh Milk', category: 'dairy', emoji: '🥛', description: 'Morning-delivered whole milk.', unit: 'pc', tiers: [Tier('500ml', 1, 30), Tier('1 L', 2, 58)], stock: 60, lowStockAt: 10),
      Product(id: 'p16', image: 'assets/img/p16.jpg', name: 'Paneer', category: 'dairy', emoji: '🧀', description: 'Soft, fresh-made paneer block.', unit: 'pc', tiers: [Tier('200g', 1, 90), Tier('400g', 2, 170)], stock: 14, lowStockAt: 10),
    ];

List<PromoBanner> seedBanners() => [
      PromoBanner(id: 'b1', image: 'assets/img/cat_vegetables.jpg', title: 'Morning Harvest', subtitle: 'Up to 20% off fresh farm picks', emoji: '🥬', from: 0xFF0F4F2D, to: 0xFF1FA352),
      PromoBanner(id: 'b2', image: 'assets/img/p6.jpg', title: 'Mango Season', subtitle: 'Alphonso is here. Order by 9 PM', emoji: '🥭', from: 0xFFF5A00A, to: 0xFFFF7A93),
      PromoBanner(id: 'b3', image: 'assets/img/delivery.jpg', title: 'Free Delivery', subtitle: 'On every order above ₹200', emoji: '🛵', from: 0xFF126636, to: 0xFF3FC070),
    ];

List<Staff> seedStaff() => [
      Staff(id: 'BM-STF-01', name: 'Anita Rao', pin: '1111', products: true, inventory: true, orders: true),
      Staff(id: 'BM-STF-04', name: 'Karthik S', pin: '4444', inventory: true, orders: true),
    ];

List<Partner> seedPartners() => [
      Partner(id: 'd1', name: 'Ravi Kumar', phone: '9845011223', pin: '1234', vehicle: 'Bike · KA 05 AB 1234', rating: 4.8),
      Partner(id: 'd2', name: 'Imran Sheikh', phone: '9740022334', pin: '5678', vehicle: 'Scooter · KA 03 MN 4821', rating: 4.6),
    ];

/// A week of delivered orders so analytics look alive in demo mode.
List<Order> seedOrders(List<Product> products) {
  final r = Random(7);
  final now = DateTime.now();
  final out = <Order>[];
  for (var i = 0; i < 22; i++) {
    final daysAgo = 1 + r.nextInt(6);
    final t = DateTime(now.year, now.month, now.day - daysAgo, 8 + r.nextInt(11), r.nextInt(60)).millisecondsSinceEpoch;
    final items = <OrderItem>[];
    for (var k = 0; k < 1 + r.nextInt(3); k++) {
      final p = products[r.nextInt(products.length)];
      final tier = p.tiers[r.nextInt(p.tiers.length)];
      items.add(OrderItem(productId: p.id, name: p.name, emoji: p.emoji, tier: tier.label, qty: tier.qty, price: tier.price, count: 1 + r.nextInt(2)));
    }
    final sub = items.fold<int>(0, (a, e) => a + e.price * e.count);
    final fee = sub >= 200 ? 0 : 30;
    out.add(Order(
      id: 'BM${100200 + i}', customerPhone: '90000000${10 + i % 5}', customerName: ['Priya', 'Arjun', 'Meera', 'Sanjay', 'Divya'][i % 5],
      items: items, address: Address(area: ['Indiranagar', 'Koramangala', 'HSR Layout'][i % 3], pincode: '5600${30 + i % 9}', distanceKm: 2 + r.nextInt(6).toDouble()),
      subtotal: sub, deliveryFee: fee, discount: 0, total: sub + fee, status: OS.delivered, payMethod: i % 3 == 0 ? 'cod' : 'razorpay',
      payStatus: 'paid', partnerId: i % 2 == 0 ? 'd1' : 'd2',
      timeline: [TimelineEntry(OS.placed, t), TimelineEntry(OS.confirmed, t + 120000), TimelineEntry(OS.packed, t + 900000),
        TimelineEntry(OS.out, t + 1500000), TimelineEntry(OS.delivered, t + 2700000)],
      createdAt: t,
    ));
  }
  out.sort((a, b) => b.createdAt.compareTo(a.createdAt));
  return out;
}
