// Runs the real app against the local API: customer orders, picker packs, courier delivers, customer rates.
//   ./yumio.sh reset && ./yumio.sh start
//   flutter drive --driver=test_driver/integration_test.dart --target=integration_test/app_test.dart -d <simulator>
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:yumio_app/api.dart';
import 'package:yumio_app/main.dart' as app;

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('order, pack, deliver, rate', (t) async {
    // The reel plate keeps turning, so pumpAndSettle would never finish.
    Future<void> wait([int ms = 900]) async {
      for (var i = 0; i < ms ~/ 50; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
    }
    Future<void> see(Finder f) async {
      for (var i = 0; i < 300 && f.evaluate().isEmpty; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
      expect(f, findsWidgets);
      await wait();
    }
    Future<void> tap(Finder f) async {
      await see(f);
      if (f.hitTestable().evaluate().isEmpty) await t.ensureVisible(f.first);
      await wait(300);
      await t.tap(f.hitTestable().first);
      await wait();
    }
    Future<void> shot(String name) async => binding.takeScreenshot(name);
    Future<void> signIn(String who) async {
      if (session.token != null) await session.signOut();
      await see(find.text('Demo accounts (debug builds only)'));
      await tap(find.text(who));
    }

    await app.main();
    await wait();
    if (session.token != null) await session.signOut();
    await see(find.text('Sign in'));
    await shot('01_sign_in');

    await signIn('Customer');
    await see(find.text('Add all ingredients'));
    await shot('02_reel');
    await t.fling(find.byType(PageView), const Offset(0, -500), 2000);
    await wait(1200);
    await shot('03_reel_next');
    await t.fling(find.byType(PageView), const Offset(0, -500), 2000);
    await wait(1200);
    await tap(find.text('Chicken Curry with Rice').hitTestable());
    await see(find.textContaining('Ingredients for'));
    await shot('04_recipe');
    await t.tap(find.text('Add all ingredients').hitTestable());
    await wait(1500);
    await see(find.textContaining('Added 5 ingredients'));
    await tap(find.byTooltip('Back'));
    await t.fling(find.byType(PageView), const Offset(0, 500), 2000);
    await wait(1200);
    await t.tap(find.text('Add all ingredients').hitTestable());
    await wait(1100);
    await shot('05_flying');
    await tap(find.text('Market'));
    await see(find.text('Garlic 100 g'));
    await shot('06_market');
    await t.enterText(find.byType(TextField), 'parm');
    await tap(find.byTooltip('Add Parmesan 100 g'));
    await tap(find.text('Cart'));
    await see(find.text('Place order'));
    await shot('07_cart');
    await tap(find.text('Place order'));
    await see(find.textContaining('Pay within'));
    await shot('08_pay');
    final title = (find.textContaining(RegExp(r'^Order \d+$')).evaluate().last.widget as Text).data!;
    await tap(find.textContaining('by card'));
    await see(find.text('Confirmed'));
    await shot('09_confirmed');

    await signIn('Picker');
    await see(find.text(title));
    await shot('10_picker');
    await tap(find.text('Start packing'));
    await tap(find.byType(Checkbox));
    await shot('11_packing');
    await signIn('Courier');
    await tap(find.text('Pick up order'));
    await shot('12_courier');
    await tap(find.text('Mark as delivered'));
    await see(find.text('All done'));

    await signIn('Customer');
    await tap(find.text('Orders'));
    await see(find.text('Delivered'));
    await shot('13_orders');
    await tap(find.textContaining('$title,'));
    await see(find.text('Deliver to'));
    await shot('14_delivered');
    await tap(find.byTooltip('Back'));
    await tap(find.text('Account'));
    await shot('15_account');

    await signIn('Creator');
    await tap(find.text('Studio'));
    await see(find.textContaining('You earned'));
    await shot('16_studio');
    await tap(find.text('New recipe'));
    await tap(find.text('Add an ingredient'));
    await tap(find.text('Garlic 100 g'));
    await shot('17_new_recipe');
    await session.signOut();
    await see(find.text('Sign in'));
  }, timeout: const Timeout(Duration(minutes: 8)));
}
