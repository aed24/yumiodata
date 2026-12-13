import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'api.dart';
import 'screens/account.dart';
import 'screens/auth.dart';
import 'screens/cart.dart';
import 'screens/creator.dart';
import 'screens/market.dart';
import 'screens/orders.dart';
import 'screens/reels.dart';
import 'screens/staff.dart';
import 'ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await session.restore();
  runApp(const YumioApp());
}

class YumioApp extends StatelessWidget {
  const YumioApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Yumio',
    debugShowCheckedModeBanner: false,
    theme: buildTheme(),
    // It is a phone app: on a wide browser window it keeps a phone-like width.
    builder: (_, child) => kIsWeb
        ? ColoredBox(color: wash, child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 460), child: ClipRect(child: child))))
        : child!,
    home: const _Root(),
  );
}

class _Root extends StatefulWidget {
  const _Root();
  @override
  State<_Root> createState() => _RootState();
}

class _RootState extends State<_Root> {
  String? _token = session.token;

  @override
  void initState() {
    super.initState();
    session.addListener(_changed);
  }

  @override
  void dispose() {
    session.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (session.token == _token) return;
    setState(() => _token = session.token);
    Navigator.of(context).popUntil((r) => r.isFirst); // signed in or out: back to the root
  }

  @override
  Widget build(BuildContext context) {
    if (session.token == null) return const AuthScreen();
    if (session.user == null) {
      return Scaffold(body: EmptyState(title: 'No connection', body: "Can't reach Yumio. Check that the server is running.",
        action: 'Try again', onAction: () async {
          await session.restore();
          if (mounted) setState(() {});
        }));
    }
    return switch (session.role) {
      'PICKER' || 'COURIER' => const StaffScreen(),
      'ADMIN' => Scaffold(body: EmptyState(title: 'Admins work on the web',
          body: 'Open $apiUrl/admin in a browser and sign in there.', action: 'Sign out', onAction: session.signOut)),
      _ => HomeShell(key: ValueKey(_token)),
    };
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => HomeShellState();
}

class HomeShellState extends State<HomeShell> {
  int _tab = 0;
  final _visits = List.filled(5, 0); // a new visit reloads the tab

  void open(int tab) => setState(() {
    _tab = tab;
    _visits[tab]++;
  });

  @override
  Widget build(BuildContext context) {
    final creator = session.role == 'CREATOR';
    return Scaffold(
      body: IndexedStack(index: _tab, children: [
        ReelsScreen(active: _tab == 0, openCart: () => open(2)),
        MarketScreen(key: ValueKey('m${_visits[1]}')),
        CartScreen(key: ValueKey('c${_visits[2]}'), openReels: () => open(0)),
        creator ? CreatorScreen(key: ValueKey('s${_visits[3]}')) : OrdersScreen(key: ValueKey('o${_visits[3]}')),
        const AccountScreen(),
      ]),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: cobalt, width: 2))),
        child: ListenableBuilder(
          listenable: session,
          builder: (_, _) => NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: open,
            destinations: [
              const NavigationDestination(icon: Icon(Icons.play_circle_outline), selectedIcon: Icon(Icons.play_circle), label: 'Reels'),
              const NavigationDestination(icon: Icon(Icons.storefront_outlined), selectedIcon: Icon(Icons.storefront), label: 'Market'),
              NavigationDestination(
                label: 'Cart',
                icon: Badge(
                  key: cartIconKey, isLabelVisible: session.cartCount > 0, backgroundColor: tomato,
                  label: Text('${session.cartCount}'), child: const Icon(Icons.shopping_bag_outlined)),
              ),
              creator
                  ? const NavigationDestination(icon: Icon(Icons.video_call_outlined), selectedIcon: Icon(Icons.video_call), label: 'Studio')
                  : const NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: 'Orders'),
              const NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Account'),
            ],
          ),
        ),
      ),
    );
  }
}
