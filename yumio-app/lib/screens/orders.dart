import 'dart:async';

import 'package:flutter/material.dart';

import '../api.dart';
import '../ui.dart';

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Orders')),
    body: Loader<List<Json>>(
      load: () async => (await api.get('/orders') as List).cast<Json>(),
      builder: (_, orders, reload) => orders.isEmpty
          ? const EmptyState(title: 'No orders yet', body: 'Your orders and their delivery status appear here.')
          : RefreshIndicator(
              onRefresh: reload,
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24), itemCount: orders.length, separatorBuilder: (_, _) => const Divider(),
                itemBuilder: (_, i) {
                  final o = orders[i];
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(vertical: 8),
                    title: Row(children: [StatusChip(o['status']), const Spacer(), Text(money(o['total']), style: Theme.of(context).textTheme.titleMedium)]),
                    subtitle: Padding(padding: const EdgeInsets.only(top: 6),
                      child: Text('Order ${o['order_id']}, ${when(o['placed_at'])}, ${o['item_count']} items', style: const TextStyle(color: muted, fontSize: 14))),
                    onTap: () async {
                      await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => OrderScreen(o['order_id'])));
                      await reload();
                    });
                })),
    ),
  );
}

class OrderScreen extends StatefulWidget {
  const OrderScreen(this.id, {super.key});
  final int id;
  @override
  State<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends State<OrderScreen> {
  static const _steps = ['CONFIRMED', 'PICKING', 'OUT_FOR_DELIVERY', 'DELIVERED'];
  Json? _order;
  String? _error;
  DateTime? _payUntil;
  late final Timer _tick;
  int _seconds = 0;

  @override
  void initState() {
    super.initState();
    _load();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_open && ++_seconds % 5 == 0) _load();
      if (_order?['status'] == 'PENDING_PAYMENT') setState(() {});
    });
  }

  @override
  void dispose() {
    _tick.cancel();
    super.dispose();
  }

  bool get _open => const ['PENDING_PAYMENT', 'CONFIRMED', 'PICKING', 'OUT_FOR_DELIVERY'].contains(_order?['status']);

  void _show(Json o) {
    if (!mounted) return;
    setState(() {
      _order = o;
      _error = null;
      _payUntil = DateTime.now().add(Duration(seconds: o['seconds_to_pay'])); // server clock decides
    });
  }

  Future<void> _load() async {
    try {
      _show(await api.get('/orders/${widget.id}') as Json);
    } on ApiException catch (e) {
      if (mounted && _order == null) setState(() => _error = e.message);
    }
  }

  Future<void> _do(Future<dynamic> Function() work) async {
    final o = await attempt(context, () async => await work() as Json);
    if (o != null) _show(o);
  }

  @override
  Widget build(BuildContext context) {
    final o = _order, text = Theme.of(context).textTheme;
    if (o == null) {
      return Scaffold(appBar: AppBar(), body: _error == null
          ? const Center(child: CircularProgressIndicator()) : EmptyState(title: 'Order did not load', body: _error!, action: 'Try again', onAction: _load));
    }
    final status = o['status'] as String;
    final left = _payUntil!.difference(DateTime.now());
    final history = {for (final h in o['history'] as List) h['status'] as String: h['at'] as String};
    return Scaffold(
      appBar: AppBar(title: Text('Order ${o['order_id']}')),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 32), children: [
        if (status == 'PENDING_PAYMENT') Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: butter, borderRadius: BorderRadius.circular(18)),
          child: left.inSeconds <= 0
              ? const Text('The payment time is over. Your items go back to the store in a moment.')
              : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text('Pay within ${left.inMinutes}:${(left.inSeconds % 60).toString().padLeft(2, '0')}', style: text.headlineMedium),
                  const SizedBox(height: 4),
                  const Text('Your items are reserved until then. This is a demo payment: no card is needed and no money is taken.'),
                  const SizedBox(height: 14),
                  BusyButton(label: 'Pay ${money(o['total'])} by card', onPressed: () => _do(() => api.post('/orders/${widget.id}/demo-pay', {'method': 'CARD'}))),
                  const SizedBox(height: 8),
                  BusyButton(label: 'Pay with wallet', outlined: true, onPressed: () => _do(() => api.post('/orders/${widget.id}/demo-pay', {'method': 'WALLET'}))),
                ]),
        )
        else if (status == 'CANCELLED' || status == 'EXPIRED') Container(
          padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: wash, borderRadius: BorderRadius.circular(18)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(statusText[status]!, style: text.headlineMedium),
            const SizedBox(height: 4),
            Text(o['payment_status'] == 'REFUNDED' ? 'Your payment was refunded in full.' : 'You were not charged.'),
          ]))
        else for (final (i, s) in _steps.indexed) _step(s, history[s], i <= _steps.indexOf(status), i == _steps.length - 1, o),
        const SizedBox(height: 24),
        Text('Deliver to', style: text.titleLarge),
        const SizedBox(height: 4),
        Text('${o['address_label']}: ${o['address_line']}, ${o['district']}\nFrom ${o['store_name']}'),
        const SizedBox(height: 22),
        Text('Items', style: text.titleLarge),
        for (final i in (o['items'] as List).cast<Json>())
          ListTile(
            contentPadding: EdgeInsets.zero, leading: Text(emojiFor(i['product_name'], i['category']), style: const TextStyle(fontSize: 26)),
            title: Text('${i['quantity']} × ${i['product_name']}'),
            subtitle: i['source_recipe'] == null ? null : Text('For ${i['source_recipe']}', style: const TextStyle(color: muted)),
            trailing: Text(money(i['line_total']), style: text.bodyMedium)),
        const Divider(height: 24),
        SumRow('Products', money(o['subtotal'])),
        SumRow('Delivery', number(o['delivery_fee']) == 0 ? 'Free' : money(o['delivery_fee'])),
        SumRow('Total', money(o['total']), strong: true),
        if (status == 'PENDING_PAYMENT' || status == 'CONFIRMED') Padding(
          padding: const EdgeInsets.only(top: 20),
          child: BusyButton(
            label: 'Cancel order', outlined: true,
            style: OutlinedButton.styleFrom(foregroundColor: tomato, side: const BorderSide(color: tomato, width: 1.5)),
            onPressed: () async {
              if (await confirm(context, 'Cancel this order?', 'It is free. Any payment is refunded in full.', 'Cancel order')) {
                await _do(() => api.patch('/orders/${widget.id}/cancel'));
              }
            })),
      ]),
    );
  }

  Widget _step(String step, String? at, bool done, bool last, Json o) => IntrinsicHeight(
    child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Column(children: [
        Container(
          width: 26, height: 26,
          decoration: BoxDecoration(color: done ? cobalt : Colors.white, shape: BoxShape.circle, border: Border.all(color: done ? cobalt : line, width: 3)),
          child: done ? const Icon(Icons.check, size: 16, color: Colors.white) : null),
        if (!last) Expanded(child: Container(width: 3, color: done ? cobalt : line)),
      ]),
      const SizedBox(width: 14),
      Expanded(child: Padding(
        padding: const EdgeInsets.only(bottom: 22, top: 1),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(statusText[step]!, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: done ? ink : muted)),
          if (done && at != null) Text(step == 'OUT_FOR_DELIVERY' && o['courier'] != null ? '${when(at)}, with ${o['courier']}' : when(at), style: const TextStyle(color: muted, fontSize: 14)),
        ]))),
    ]),
  );
}
