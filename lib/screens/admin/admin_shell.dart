import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/order.dart';
import '../../providers/order_provider.dart';
import '../../services/firestore_service.dart';
import '../../services/notification_service.dart';
import '../../utils/theme.dart';
import 'admin_dashboard_screen.dart';
import 'manage_products_screen.dart';
import 'manage_inventory_screen.dart';
import 'manage_orders_screen.dart';
import 'contact_messages_screen.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _index = 0;
  int _unseenOrders = 0;
  StreamSubscription<CustomerOrder>? _newOrderSub;

  final _screens = const [
    AdminDashboardScreen(),
    ManageProductsScreen(),
    ManageInventoryScreen(),
    ManageOrdersScreen(),
    ContactMessagesScreen(),
  ];

  late final Stream<List<Map<String, dynamic>>> _messagesStream;

  @override
  void initState() {
    super.initState();
    _messagesStream = context.read<FirestoreService>().contactMessagesStream();
    // Real-time in-app alert the instant a new order comes in, while this
    // admin session is open — free, no server function required. Admins who
    // want a true push notification even when the app is fully closed need
    // the `onNewOrder` Cloud Function deployed (see README.md), which is a
    // complement to this, not a replacement.
    _newOrderSub = context.read<OrderProvider>().newOrderAlerts().listen(_onNewOrder);
  }

  @override
  void dispose() {
    _newOrderSub?.cancel();
    super.dispose();
  }

  void _onNewOrder(CustomerOrder order) {
    if (!mounted) return;

    final title = order.isManualOrder ? 'New walk-in order' : 'New order received';
    final body = '${order.userName.isNotEmpty ? order.userName : "A customer"} '
        '— ₹${order.totalAmount.toStringAsFixed(0)} (${order.items.length} item(s))';

    // OS-level notification with sound/vibration (Android/iOS only — no-op
    // on web, where the in-app banner below covers it instead).
    context.read<NotificationService>().showLocalNotification(title: title, body: body);

    setState(() => _unseenOrders++);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.primary,
        content: Text('🛒 $title — $body'),
        action: SnackBarAction(
          label: 'View',
          textColor: Colors.white,
          onPressed: () => setState(() {
            _index = 3; // Orders tab
            _unseenOrders = 0;
          }),
        ),
        duration: const Duration(seconds: 6),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() {
          _index = i;
          if (i == 3) _unseenOrders = 0;
        }),
        destinations: [
          const NavigationDestination(
              icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Dashboard'),
          const NavigationDestination(
              icon: Icon(Icons.inventory_2_outlined), selectedIcon: Icon(Icons.inventory_2), label: 'Products'),
          const NavigationDestination(
              icon: Icon(Icons.category_outlined), selectedIcon: Icon(Icons.category), label: 'Materials'),
          NavigationDestination(
            icon: _unseenOrders > 0
                ? Badge(label: Text('$_unseenOrders'), child: const Icon(Icons.list_alt_outlined))
                : const Icon(Icons.list_alt_outlined),
            selectedIcon: _unseenOrders > 0
                ? Badge(label: Text('$_unseenOrders'), child: const Icon(Icons.list_alt))
                : const Icon(Icons.list_alt),
            label: 'Orders',
          ),
          NavigationDestination(
            icon: StreamBuilder<List<Map<String, dynamic>>>(
              stream: _messagesStream,
              builder: (context, snap) {
                final unresolved = (snap.data ?? []).where((m) => m['resolved'] != true).length;
                const icon = Icon(Icons.mail_outline);
                return unresolved > 0 ? Badge(label: Text('$unresolved'), child: icon) : icon;
              },
            ),
            selectedIcon: const Icon(Icons.mail),
            label: 'Messages',
          ),
        ],
      ),
    );
  }
}
