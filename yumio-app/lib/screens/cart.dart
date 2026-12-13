import 'package:flutter/material.dart';

import '../api.dart';
import '../ui.dart';
import 'account.dart';
import 'orders.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key, required this.openReels});
  final VoidCallback openReels;
  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  Json? _cart;
  final _key = uuidV4(); // stays the same until this checkout succeeds (the tab is rebuilt afterwards)
  int? _address = session.addressId;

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
    if (_address == session.addressId) return;
    setState(() {
      _address = session.addressId;
      _cart = null;
    });
  }

  Future<void> _update(Future<dynamic> Function() work) async {
    final cart = await attempt(context, () async => await work() as Json);
    if (cart == null || !mounted) return;
    setState(() => _cart = cart);
    session.setCart(cart);
  }

  Future<void> _checkout() async {
    if (session.addressId == null) return editAddress(context);
    final order = await attempt(context, () async => await api.post('/checkout', {'address_id': session.addressId}, {'Idempotency-Key': _key}) as Json);
    if (order == null || !mounted) return;
    await _openOrder(order['order_id']);
  }

  Future<void> _openOrder(int id) async {
    session.setCart({'lines': const []});
    setState(() => _cart = {'lines': const [], 'done': true});
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => OrderScreen(id)));
    if (mounted) widget.openReels();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Cart'), actions: const [Padding(padding: EdgeInsets.only(right: 12), child: AddressButton())]),
    body: Loader<Json>(
      key: ValueKey(_address),
      load: () async {
        final cart = await api.get('/cart?${session.addressQuery}') as Json;
        session.setCart(cart);
        _cart = null;
        return cart;
      },
      builder: (_, loaded, reload) {
        final cart = _cart ?? loaded;
        final lines = (cart['lines'] as List).cast<Json>();
        if (lines.isEmpty) {
          return EmptyState(title: 'Your cart is empty', body: 'Find a dish in Reels and add all its ingredients.', action: 'Watch reels', onAction: widget.openReels);
        }
        final groups = <String, List<Json>>{};
        for (final l in lines) {
          (groups[l['source_recipe'] ?? 'Other items'] ??= []).add(l);
        }
        return Column(children: [
          Expanded(
            child: RefreshIndicator(
              onRefresh: reload,
              child: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 20), children: [
                for (final g in groups.entries) ...[
                  Padding(padding: const EdgeInsets.only(top: 14, bottom: 2), child: Text(g.key, style: Theme.of(context).textTheme.titleLarge)),
                  for (final l in g.value) _line(l),
                ],
              ]),
            ),
          ),
          _summary(cart, lines),
        ]);
      },
    ),
  );

  Widget _line(Json l) {
    final id = l['product_id'] as int, quantity = l['quantity'] as int, stock = l['stock_qty'] as int;
    final short = session.addressId != null && stock < quantity;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(children: [
        SizedBox(width: 46, child: Text(emojiFor(l['product_name'], l['category']), style: const TextStyle(fontSize: 28))),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l['product_name'], style: Theme.of(context).textTheme.titleMedium),
          Text(short ? (stock == 0 ? 'Sold out. Remove it to continue.' : 'Only $stock left') : money(l['line_total']), style: TextStyle(color: short ? tomato : muted)),
        ])),
        Stepper2(value: quantity, min: 0, onChanged: (v) => _update(() => v == 0
            ? api.delete('/cart/$id?${session.addressQuery}') : api.put('/cart/$id?${session.addressQuery}', {'quantity': v}))),
      ]),
    );
  }

  Widget _summary(Json cart, List<Json> lines) {
    final subtotal = number(cart['subtotal']), minimum = number(cart['min_basket']), free = number(cart['free_delivery_from']);
    final short = session.addressId != null && lines.any((l) => l['stock_qty'] < l['quantity']);
    final noStore = session.addressId != null && cart['store'] == null;
    final hint = noStore ? 'No store delivers to this address. Choose another one.'
        : subtotal < minimum ? 'Add ${money(minimum - subtotal)} more. The minimum basket is ${money(minimum)}.'
        : subtotal < free ? 'Add ${money(free - subtotal)} more for free delivery.' : null;
    return Container(
      decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: line))),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (hint != null) Container(
          margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(color: butter, borderRadius: BorderRadius.circular(10)), child: Text(hint)),
        SumRow('Products', money(subtotal)),
        SumRow('Delivery', number(cart['delivery_fee']) == 0 ? 'Free' : money(cart['delivery_fee'])),
        SumRow('Total', money(cart['total']), strong: true),
        const SizedBox(height: 10),
        BusyButton(
          label: session.addressId == null ? 'Add a delivery address' : 'Place order',
          onPressed: session.addressId != null && (subtotal < minimum || short || noStore) ? null : _checkout),
      ]),
    );
  }
}
