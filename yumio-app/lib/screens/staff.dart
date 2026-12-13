import 'dart:async';

import 'package:flutter/material.dart';

import '../api.dart';
import '../ui.dart';

/// Picker and courier console.
class StaffScreen extends StatefulWidget {
  const StaffScreen({super.key});
  @override
  State<StaffScreen> createState() => _StaffScreenState();
}

class _StaffScreenState extends State<StaffScreen> {
  List<Json>? _orders;
  String? _error;
  late final Timer _poll;
  final Set<String> _packed = {};
  bool get _picker => session.role == 'PICKER';

  @override
  void initState() {
    super.initState();
    _load();
    _poll = Timer.periodic(const Duration(seconds: 8), (_) => _load());
  }

  @override
  void dispose() {
    _poll.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final orders = (await api.get('/staff/orders') as List).cast<Json>();
      if (mounted) {
        setState(() {
          _orders = orders;
          _error = null;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _advance(Json o, String status, String message) async {
    final ok = await attempt(context, () async {
      await api.patch('/orders/${o['order_id']}/status', {'status': status});
      return true;
    });
    if (ok == true && mounted) toast(context, message);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final orders = _orders;
    return Scaffold(
      appBar: AppBar(title: Text(_picker ? 'Orders to pack' : 'Deliveries'), actions: [
        if (_picker) IconButton(tooltip: 'Stock count', icon: const Icon(Icons.inventory_2_outlined),
          onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const StockScreen()))),
        IconButton(tooltip: 'Sign out', icon: const Icon(Icons.logout), onPressed: session.signOut),
      ]),
      body: orders == null
          ? (_error == null ? const Center(child: CircularProgressIndicator()) : EmptyState(title: 'Orders did not load', body: _error!, action: 'Try again', onAction: _load))
          : orders.isEmpty
          ? const EmptyState(title: 'All done', body: 'New orders appear here by themselves.')
          : RefreshIndicator(onRefresh: _load, child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 32), itemCount: orders.length,
              separatorBuilder: (_, _) => const Divider(height: 36), itemBuilder: (_, i) => _card(orders[i]))),
    );
  }

  Widget _card(Json o) {
    final text = Theme.of(context).textTheme, status = o['status'] as String;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [Expanded(child: Text('Order ${o['order_id']}', style: text.titleLarge)), StatusChip(status)]),
      const SizedBox(height: 4),
      Text('${o['customer']}, ${when(o['placed_at'])}', style: const TextStyle(color: muted)),
      if (!_picker) Padding(padding: const EdgeInsets.only(top: 8), child: Text('${o['address_line']}, ${o['district']}\n${o['phone']}', style: text.bodyLarge)),
      const SizedBox(height: 6),
      for (final i in (o['items'] as List).cast<Json>())
        if (_picker && status == 'PICKING')
          CheckboxListTile(
            contentPadding: EdgeInsets.zero, controlAffinity: ListTileControlAffinity.leading, visualDensity: VisualDensity.compact,
            title: Text('${i['quantity']} × ${i['product_name']}'), value: _packed.contains('${o['order_id']}/${i['product_name']}'),
            onChanged: (v) => setState(() => v! ? _packed.add('${o['order_id']}/${i['product_name']}') : _packed.remove('${o['order_id']}/${i['product_name']}')))
        else
          Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Text('${i['quantity']} × ${i['product_name']}')),
      const SizedBox(height: 10),
      if (_picker && status == 'CONFIRMED') BusyButton(label: 'Start packing', onPressed: () => _advance(o, 'PICKING', 'Order ${o['order_id']} is yours to pack.')),
      if (_picker && status == 'PICKING') const Text('Hand the bag to the courier when everything is checked.', style: TextStyle(color: muted)),
      if (!_picker && status == 'PICKING') BusyButton(label: 'Pick up order', onPressed: () => _advance(o, 'OUT_FOR_DELIVERY', 'Order ${o['order_id']} picked up.')),
      if (!_picker && status == 'OUT_FOR_DELIVERY') BusyButton(label: 'Mark as delivered', onPressed: () => _advance(o, 'DELIVERED', 'Order ${o['order_id']} delivered.')),
    ]);
  }
}

class StockScreen extends StatelessWidget {
  const StockScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final store = session.user?['store_id'];
    return Scaffold(
      appBar: AppBar(title: const Text('Stock count')),
      body: Loader<List<Json>>(
        load: () async => (await api.get('/stores/$store/inventory') as List).cast<Json>(),
        builder: (_, rows, reload) => ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 32), itemCount: rows.length, separatorBuilder: (_, _) => const Divider(),
          itemBuilder: (_, i) {
            final p = rows[i];
            return ListTile(
              contentPadding: EdgeInsets.zero, leading: Text(emojiFor(p['product_name'], p['category']), style: const TextStyle(fontSize: 26)),
              title: Text(p['product_name']), trailing: Text('${p['stock_qty']}', style: Theme.of(context).textTheme.titleLarge!.copyWith(color: p['stock_qty'] == 0 ? tomato : ink)),
              onTap: () async {
                final value = await showDialog<int>(context: context, builder: (_) => _CountDialog(p));
                if (value == null || !context.mounted) return;
                await attempt(context, () => api.put('/stores/$store/inventory/${p['product_id']}', {'stock_qty': value}));
                await reload();
              });
          })));
  }
}

class _CountDialog extends StatefulWidget {
  const _CountDialog(this.product);
  final Json product;
  @override
  State<_CountDialog> createState() => _CountDialogState();
}

class _CountDialogState extends State<_CountDialog> {
  late final _c = TextEditingController(text: '${widget.product['stock_qty']}');
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _save() {
    final v = int.tryParse(_c.text);
    if (v != null && v >= 0) Navigator.pop(context, v);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.product['product_name']),
    content: TextField(controller: _c, autofocus: true, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Packs on the shelf'), onSubmitted: (_) => _save()),
    actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Go back')), TextButton(onPressed: _save, child: const Text('Save count'))]);
}
