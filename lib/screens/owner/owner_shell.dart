import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/app_state.dart';
import '../../widgets/role_shell.dart';
import '../shared/orders_manager.dart';
import 'analytics.dart';
import 'dashboard.dart';
import 'more.dart';
import 'products.dart';

class OwnerShell extends StatelessWidget {
  const OwnerShell({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    return RoleShell(tabs: [
      NavTab('Dashboard', Icons.dashboard_outlined, Icons.dashboard_rounded, () => const AdminDashboard(owner: true)),
      NavTab('Orders', Icons.receipt_long_outlined, Icons.receipt_long_rounded, () => const OrdersManager(),
          badge: () => s.orders.where((o) => o.status == 'placed').length),
      NavTab('Products', Icons.inventory_2_outlined, Icons.inventory_2_rounded, () => const ProductsScreen()),
      NavTab('Analytics', Icons.monitoring_outlined, Icons.monitoring_rounded, () => const AnalyticsScreen()),
      NavTab('More', Icons.menu_rounded, Icons.menu_open_rounded, () => const MoreScreen()),
    ]);
  }
}
