import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../screens/splash_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/signup_screen.dart';
import '../screens/user/user_shell.dart';
import '../screens/user/product_detail_screen.dart';
import '../screens/user/cart_screen.dart';
import '../screens/user/checkout_screen.dart';
import '../screens/user/order_detail_screen.dart';
import '../screens/user/contact_screen.dart';
import '../screens/user/edit_profile_screen.dart';
import '../screens/admin/admin_shell.dart';
import '../screens/admin/add_edit_product_screen.dart';
import '../screens/admin/add_edit_inventory_screen.dart';
import '../screens/admin/order_detail_admin_screen.dart';
import '../screens/admin/add_manual_order_screen.dart';

GoRouter buildRouter(AuthProvider authProvider) {
  return GoRouter(
    initialLocation: '/',
    refreshListenable: authProvider,
    redirect: (context, state) {
      final loc = state.matchedLocation;
      final loggingIn = loc == '/login' || loc == '/signup';
      final atSplash = loc == '/';

      if (authProvider.status == AuthStatus.unknown) {
        return atSplash ? null : '/';
      }

      final loggedIn = authProvider.status == AuthStatus.authenticated;

      // Browsing (shop, product pages, cart, contact info) is open to
      // everyone, like any normal shopping site — sign-in is only enforced
      // at the point of actually placing/tracking an order, or for the
      // admin section.
      final requiresAuth = loc.startsWith('/checkout') ||
          loc.startsWith('/order/') ||
          loc.startsWith('/profile') ||
          loc.startsWith('/admin');

      if (atSplash) {
        if (!loggedIn) return '/shop';
        return authProvider.isAdmin ? '/admin' : '/shop';
      }

      if (loggingIn) {
        if (!loggedIn) return null; // show the login/signup form
        // Admins always land in the admin panel — the "return me to what I
        // was doing" `next` param only makes sense for a shopper.
        if (authProvider.isAdmin) return '/admin';
        final next = state.uri.queryParameters['next'];
        if (next != null && next.isNotEmpty) return next;
        return '/shop';
      }

      if (!loggedIn && requiresAuth) {
        return '/login?next=${Uri.encodeComponent(state.uri.toString())}';
      }

      // Guard admin routes from non-admins.
      if (loggedIn && loc.startsWith('/admin') && !authProvider.isAdmin) {
        return '/shop';
      }

      return null;
    },
    routes: [
      GoRoute(path: '/', builder: (context, state) => const SplashScreen()),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(path: '/signup', builder: (context, state) => const SignupScreen()),

      // ---- User (shopper) section ----
      GoRoute(path: '/shop', builder: (context, state) => const UserShell()),
      GoRoute(
        path: '/product/:id',
        builder: (context, state) => ProductDetailScreen(productId: state.pathParameters['id']!),
      ),
      GoRoute(path: '/cart', builder: (context, state) => const CartScreen()),
      GoRoute(path: '/checkout', builder: (context, state) => const CheckoutScreen()),
      GoRoute(
        path: '/order/:id',
        builder: (context, state) => OrderDetailScreen(orderId: state.pathParameters['id']!),
      ),
      GoRoute(path: '/contact', builder: (context, state) => const ContactScreen()),
      GoRoute(path: '/profile/edit', builder: (context, state) => const EditProfileScreen()),

      // ---- Admin section ----
      GoRoute(path: '/admin', builder: (context, state) => const AdminShell()),
      GoRoute(
        path: '/admin/product/new',
        builder: (context, state) => const AddEditProductScreen(),
      ),
      GoRoute(
        path: '/admin/product/:id/edit',
        builder: (context, state) => AddEditProductScreen(productId: state.pathParameters['id']),
      ),
      GoRoute(
        path: '/admin/inventory/new',
        builder: (context, state) => const AddEditInventoryScreen(),
      ),
      GoRoute(
        path: '/admin/inventory/:id/edit',
        builder: (context, state) => AddEditInventoryScreen(itemId: state.pathParameters['id']),
      ),
      GoRoute(
        path: '/admin/order/new',
        builder: (context, state) => const AddManualOrderScreen(),
      ),
      GoRoute(
        path: '/admin/order/:id',
        builder: (context, state) => OrderDetailAdminScreen(orderId: state.pathParameters['id']!),
      ),
    ],
  );
}

/// Convenience wrapper to build the router bound to the AuthProvider in context.
GoRouter routerOf(BuildContext context) {
  return buildRouter(context.read<AuthProvider>());
}
