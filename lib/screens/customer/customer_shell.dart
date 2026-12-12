import 'package:flutter/material.dart';
import '../../core/lang.dart';
import '../../data/app_state.dart';
import '../../widgets/role_shell.dart';
import 'cart.dart';
import 'categories.dart';
import 'home.dart';
import 'orders.dart';
import 'package:provider/provider.dart';

class CustomerShell extends StatelessWidget {
  const CustomerShell({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return RoleShell(tabs: [
      NavTab(tr('Home'), Icons.home_outlined, Icons.home_rounded, () => const HomeScreen()),
      NavTab(tr('Categories'), Icons.grid_view_outlined, Icons.grid_view_rounded, () => const CategoriesScreen()),
      NavTab(tr('Orders'), Icons.receipt_long_outlined, Icons.receipt_long_rounded, () => const OrdersScreen(),
          badge: () => s.myOrders.where((o) => o.active).length),
      NavTab(tr('Cart'), Icons.shopping_bag_outlined, Icons.shopping_bag_rounded, () => const CartScreen(), badge: () => s.cartCount),
    ]);
  }
}
