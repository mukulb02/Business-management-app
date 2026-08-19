import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// A back button that always works, no matter how the screen was reached.
///
/// Plain `AppBar`'s automatic back button only appears (and only works)
/// when there's something to pop off the Navigator stack — but on web,
/// screens are very often landed on directly (a redirect after login, a
/// refreshed URL, a shared link) with nothing behind them to pop to. That
/// left users stuck with no way back. This widget pops if it can, and
/// otherwise falls back to a sensible named route so there's never a dead
/// end.
class AppBackButton extends StatelessWidget {
  final String fallback;
  const AppBackButton({super.key, this.fallback = '/shop'});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      tooltip: 'Back',
      onPressed: () {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go(fallback);
        }
      },
    );
  }
}

/// A "continue shopping" shortcut for the app bar — jumps straight back to
/// the shop, regardless of what's on the navigation stack.
class ShopAppBarAction extends StatelessWidget {
  const ShopAppBarAction({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.storefront_outlined),
      tooltip: 'Continue Shopping',
      onPressed: () => context.go('/shop'),
    );
  }
}
