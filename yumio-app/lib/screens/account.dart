import 'package:flutter/material.dart';

import '../api.dart';
import '../ui.dart';
import 'orders.dart';

/// Shows the delivery address and lets the user switch it. The address decides the store (BR-01).
class AddressButton extends StatelessWidget {
  const AddressButton({super.key, this.color = ink});
  final Color color;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: session,
    builder: (_, _) {
      final a = session.address;
      return TextButton.icon(
        style: TextButton.styleFrom(foregroundColor: color, padding: const EdgeInsets.symmetric(horizontal: 4)),
        onPressed: () => a == null ? editAddress(context) : _choose(context),
        icon: const Icon(Icons.place_outlined, size: 20),
        label: Text(a == null ? 'Add address' : '${a['label']}, ${a['district']}', overflow: TextOverflow.ellipsis));
    });

  void _choose(BuildContext context) => showModalBottomSheet<void>(
    context: context, showDragHandle: true, backgroundColor: Colors.white,
    builder: (c) => SafeArea(child: ListView(shrinkWrap: true, padding: const EdgeInsets.only(bottom: 12), children: [
      Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 8), child: Text('Deliver to', style: Theme.of(c).textTheme.headlineMedium)),
      for (final a in session.addresses)
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 20),
          title: Text('${a['label']}, ${a['district']}'),
          subtitle: Text(a['store_name'] == null ? 'We do not deliver here yet' : a['address_line'], style: const TextStyle(color: muted)),
          trailing: a['address_id'] == session.addressId ? const Icon(Icons.check_circle, color: cobalt) : null,
          onTap: () {
            session.selectAddress(a['address_id']);
            Navigator.pop(c);
          }),
      ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20), leading: const Icon(Icons.add, color: cobalt), title: const Text('Add an address'),
        onTap: () {
          Navigator.pop(c);
          editAddress(context);
        }),
    ])));
}

Future<void> editAddress(BuildContext context, [Json? address]) async {
  await Navigator.push(context, MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => _AddressForm(address)));
}

class _AddressForm extends StatefulWidget {
  const _AddressForm(this.address);
  final Json? address;
  @override
  State<_AddressForm> createState() => _AddressFormState();
}

class _AddressFormState extends State<_AddressForm> {
  // The app has no map yet, so the district center stands in for the exact position.
  static const _centers = {'Beşiktaş': (41.043, 29.009), 'Kadıköy': (40.990, 29.028), 'Şişli': (41.060, 28.987), 'Üsküdar': (41.023, 29.015)};
  final _form = GlobalKey<FormState>();
  late final _label = TextEditingController(text: widget.address?['label'] ?? 'Home');
  late final _line = TextEditingController(text: widget.address?['address_line']);
  late String? _district = widget.address?['district'];

  @override
  void dispose() {
    _label.dispose();
    _line.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final (lat, lng) = _centers[_district] ?? (41.015, 28.979);
    final body = {'label': _label.text.trim(), 'district': _district, 'address_line': _line.text.trim(), 'latitude': lat, 'longitude': lng};
    final ok = await attempt(context, () async {
      if (widget.address == null) {
        final created = await api.post('/addresses', body) as Json;
        await session.refresh();
        session.selectAddress(created['address_id']);
      } else {
        await api.put('/addresses/${widget.address!['address_id']}', body);
        await session.refresh();
      }
      return true;
    });
    if (ok == true && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.address == null ? 'New address' : 'Edit address')),
    body: Loader<List<String>>(
      load: () async => (await api.get('/districts') as List).cast<String>(),
      builder: (_, districts, _) => Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(20), children: [
          DropdownButtonFormField<String>(
            initialValue: districts.contains(_district) ? _district : null,
            decoration: const InputDecoration(labelText: 'District', helperText: 'These are the districts we deliver to.'),
            items: [for (final d in districts) DropdownMenuItem(value: d, child: Text(d))],
            onChanged: (v) => _district = v, validator: (v) => v == null ? 'Choose a district.' : null),
          const SizedBox(height: 16),
          TextFormField(controller: _line, maxLength: 255, maxLines: 2, minLines: 1, decoration: const InputDecoration(labelText: 'Street, building, door'),
            validator: (v) => v!.trim().isEmpty ? 'Enter the address.' : null),
          const SizedBox(height: 8),
          TextFormField(controller: _label, maxLength: 30, decoration: const InputDecoration(labelText: 'Name of this address'),
            validator: (v) => v!.trim().isEmpty ? 'Enter a name, like Home.' : null),
          const SizedBox(height: 12),
          BusyButton(label: 'Save address', onPressed: _save),
        ]))));
}

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: session,
    builder: (_, _) {
      final u = session.user;
      if (u == null) return const SizedBox();
      final text = Theme.of(context).textTheme;
      return Scaffold(
        appBar: AppBar(title: Text(u['full_name'])),
        body: ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 32), children: [
          Text('${u['email']}\n${u['phone']}', style: const TextStyle(color: muted, height: 1.4)),
          if (session.role == 'CREATOR') ListTile(
            contentPadding: const EdgeInsets.only(top: 12), leading: const Icon(Icons.receipt_long_outlined, color: cobalt), title: const Text('My orders'),
            trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const OrdersScreen()))),
          const SizedBox(height: 26),
          Text('Addresses', style: text.titleLarge),
          for (final a in session.addresses)
            ListTile(
              contentPadding: EdgeInsets.zero, title: Text('${a['label']}, ${a['district']}'),
              subtitle: Text(a['store_name'] == null ? '${a['address_line']}. We do not deliver here yet.' : a['address_line'], style: const TextStyle(color: muted)),
              onTap: () => editAddress(context, a),
              trailing: IconButton(tooltip: 'Delete ${a['label']}', icon: const Icon(Icons.delete_outline), onPressed: () async {
                if (!await confirm(context, 'Delete ${a['label']}?', 'You can add it again later.', 'Delete') || !context.mounted) return;
                await attempt(context, () async {
                  await api.delete('/addresses/${a['address_id']}');
                  await session.refresh();
                  return true;
                });
              })),
          const SizedBox(height: 8),
          OutlinedButton(onPressed: () => editAddress(context), child: const Text('Add an address')),
          const SizedBox(height: 40),
          OutlinedButton(onPressed: session.signOut, child: const Text('Sign out')),
          const SizedBox(height: 8),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: tomato),
            onPressed: () async {
              if (!await confirm(context, 'Delete your account?', 'Your name, contact details and addresses are erased for good. Order records are kept without your name.', 'Delete account') || !context.mounted) return;
              final ok = await attempt(context, () async {
                await api.delete('/me');
                return true;
              });
              if (ok == true) await session.signOut();
            },
            child: const Text('Delete account')),
        ]));
    });
}
