import 'dart:async';

import 'package:flutter/material.dart';

import '../api.dart';
import '../ui.dart';
import 'account.dart';

class MarketScreen extends StatefulWidget {
  const MarketScreen({super.key});
  @override
  State<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends State<MarketScreen> {
  String _query = '', _category = '';
  Timer? _typing;
  Map<int, int> _inCart = {};

  @override
  void initState() {
    super.initState();
    session.addListener(_changed);
  }

  @override
  void dispose() {
    session.removeListener(_changed);
    _typing?.cancel();
    super.dispose();
  }

  void _changed() => setState(() {});

  void _readCart(Json cart) {
    _inCart = {for (final l in cart['lines'] as List) l['product_id'] as int: l['quantity'] as int};
    session.setCart(cart);
  }

  Future<List<Json>> _load() async {
    final (products, cart) = await (
      api.get('/products?${session.addressQuery}&q=${Uri.encodeQueryComponent(_query)}&category=$_category'),
      api.get('/cart'),
    ).wait.onError<ParallelWaitError>((e, _) => throw (e.errors.$1?.error ?? e.errors.$2!.error) as Object);
    _inCart = {for (final l in cart['lines'] as List) l['product_id'] as int: l['quantity'] as int};
    return (products['data'] as List).cast<Json>();
  }

  Future<void> _set(int id, int quantity) async {
    final cart = await attempt(context, () async => await (quantity == 0 ? api.delete('/cart/$id') : api.put('/cart/$id', {'quantity': quantity})) as Json);
    if (cart != null && mounted) setState(() => _readCart(cart));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Market'), actions: const [Padding(padding: EdgeInsets.only(right: 12), child: AddressButton())]),
    body: Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
        child: TextField(
          decoration: const InputDecoration(hintText: 'Search products', prefixIcon: Icon(Icons.search), isDense: true),
          onChanged: (v) {
            _typing?.cancel();
            _typing = Timer(const Duration(milliseconds: 300), () => setState(() => _query = v.trim()));
          })),
      SizedBox(
        height: 44,
        child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 20), children: [
          for (final e in {'': 'All', ...categoryText}.entries)
            Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(
              label: Text(e.value), selected: _category == e.key, showCheckmark: false, selectedColor: cobalt, backgroundColor: Colors.white,
              side: BorderSide(color: _category == e.key ? cobalt : line),
              labelStyle: TextStyle(fontFamily: 'Gabarito', color: _category == e.key ? Colors.white : ink),
              onSelected: (_) => setState(() => _category = e.key))),
        ])),
      const SizedBox(height: 6),
      Expanded(
        child: Loader<List<Json>>(
          key: ValueKey('$_query|$_category|${session.addressId}'),
          load: _load,
          builder: (_, products, reload) => products.isEmpty
              ? const EmptyState(title: 'No products found', body: 'Try another word or category.')
              : RefreshIndicator(
                  onRefresh: reload,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                    itemCount: products.length, separatorBuilder: (_, _) => const Divider(), itemBuilder: (_, i) => _row(products[i]))),
        ),
      ),
    ]),
  );

  Widget _row(Json p) {
    final id = p['product_id'] as int, stock = p['stock_qty'] as int, quantity = _inCart[id] ?? 0;
    final soldOut = session.addressId != null && stock == 0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(children: [
        SizedBox(width: 50, child: Opacity(opacity: soldOut ? .4 : 1, child: Text(emojiFor(p['product_name'], p['category']), style: const TextStyle(fontSize: 32)))),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(p['product_name'], style: Theme.of(context).textTheme.titleMedium),
          Text(soldOut ? 'Sold out near you' : stock > 0 && stock <= 5 ? '${money(p['price'])}, only $stock left' : money(p['price']),
            style: TextStyle(color: soldOut ? tomato : muted)),
        ])),
        if (quantity > 0)
          Stepper2(value: quantity, min: 0, onChanged: (v) => _set(id, v))
        else if (!soldOut)
          IconButton.outlined(
            tooltip: 'Add ${p['product_name']}', onPressed: () => _set(id, 1), icon: const Icon(Icons.add), color: cobalt,
            style: IconButton.styleFrom(side: const BorderSide(color: cobalt, width: 1.5), minimumSize: const Size(48, 48),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)))),
      ]),
    );
  }
}
