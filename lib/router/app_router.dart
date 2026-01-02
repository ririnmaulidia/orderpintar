import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

// Import Halaman Utama
import 'package:orderpintar/ui/home/home_screen.dart';
import 'package:orderpintar/ui/customers/customer_screen.dart';
import 'package:orderpintar/ui/products/product_screen.dart';
import 'package:orderpintar/ui/order_form/create_order_screen.dart';

// Import Halaman Laporan
import 'package:orderpintar/ui/reports/report_screen.dart';
import 'package:orderpintar/ui/reports/report_detail_screen.dart';

// Import Halaman Upgrade (BARU)
import 'package:orderpintar/ui/settings/upgrade_screen.dart';

// Import Data Repository & Detail Order
import 'package:orderpintar/ui/order_form/order_detail_screen.dart';
import 'package:orderpintar/data/repositories/order_repository.dart';

part 'app_router.g.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellNavigatorKey = GlobalKey<NavigatorState>();

@riverpod
GoRouter goRouter(GoRouterRef ref) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/home',
    routes: [
      // 1. Create Order
      GoRoute(
        path: '/create-order',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const CreateOrderScreen(),
      ),

      // 2. Detail Order (Satu Transaksi)
      GoRoute(
        path: '/detail-order',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final orderData = state.extra as OrderWithCustomer;
          return OrderDetailScreen(orderData: orderData);
        },
      ),

      // 3. Detail Laporan (List Banyak Transaksi)
      GoRoute(
        path: '/report-detail',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final args = state.extra as Map<String, dynamic>;
          return ReportDetailScreen(
            title: args['title'] as String,
            orders: args['orders'] as List<OrderWithCustomer>,
          );
        },
      ),

      // 4. Halaman Upgrade Premium (BARU ✅)
      GoRoute(
        path: '/upgrade',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const UpgradeScreen(),
      ),

      // 5. Menu Bawah (ShellRoute)
      ShellRoute(
        navigatorKey: _shellNavigatorKey,
        builder: (context, state, child) {
          return ScaffoldWithNavBar(child: child);
        },
        routes: [
          GoRoute(
              path: '/home', builder: (context, state) => const HomeScreen()),
          GoRoute(
              path: '/products',
              builder: (context, state) => const ProductScreen()),
          GoRoute(
              path: '/customers',
              builder: (context, state) => const CustomerScreen()),
          GoRoute(
              path: '/reports',
              builder: (context, state) => const ReportScreen()),
        ],
      ),
    ],
  );
}

// Widget Menu Bawah
class ScaffoldWithNavBar extends StatelessWidget {
  final Widget child;
  const ScaffoldWithNavBar({required this.child, super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _calculateSelectedIndex(context),
        onDestinationSelected: (index) => _onItemTapped(index, context),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.list_alt), label: 'Orderan'),
          NavigationDestination(
              icon: Icon(Icons.inventory_2_outlined), label: 'Produk'),
          NavigationDestination(
              icon: Icon(Icons.people_outline), label: 'Pelanggan'),
          NavigationDestination(
              icon: Icon(Icons.analytics_outlined), label: 'Laporan'),
        ],
      ),
    );
  }

  static int _calculateSelectedIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    if (location.startsWith('/home')) return 0;
    if (location.startsWith('/products')) return 1;
    if (location.startsWith('/customers')) return 2;
    if (location.startsWith('/reports')) return 3;
    return 0;
  }

  static void _onItemTapped(int index, BuildContext context) {
    switch (index) {
      case 0:
        context.go('/home');
        break;
      case 1:
        context.go('/products');
        break;
      case 2:
        context.go('/customers');
        break;
      case 3:
        context.go('/reports');
        break;
    }
  }
}
