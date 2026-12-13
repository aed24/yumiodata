import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../api.dart';
import '../ui.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(), _email = TextEditingController(), _phone = TextEditingController(), _password = TextEditingController();
  bool _register = false, _creator = false;

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    await attempt(context, () async {
      await session.signIn(await api.post(_register ? '/auth/register' : '/auth/login', {
        'email': _email.text.trim(), 'password': _password.text,
        if (_register) ...{'full_name': _name.text.trim(), 'phone': _phone.text.replaceAll(' ', ''), 'role': _creator ? 'CREATOR' : 'CUSTOMER'},
      }) as Json);
      return true;
    });
  }

  Widget _field(TextEditingController c, String label, String autofill, String? Function(String) check, {TextInputType? type, bool secret = false}) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextFormField(
      controller: c, obscureText: secret, keyboardType: type, autofillHints: [autofill], autocorrect: false,
      decoration: InputDecoration(labelText: label), validator: (v) => check(v ?? ''),
      onFieldSubmitted: secret ? (_) => _submit() : null),
  );

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: butter,
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(builder: (_, box) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: IntrinsicHeight(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                SizedBox(
                  height: 270,
                  child: Stack(clipBehavior: Clip.hardEdge, children: [
                    const Positioned(right: -70, top: 10, child: Plate(size: 290, food: ['🍅', '🧄', '🍄', '🧀', '🍝'], shadow: Color(0x33946F00))),
                    Positioned(left: 24, top: 28, child: Text('Yumio', style: text.headlineLarge!.copyWith(fontSize: 46, color: cobalt))),
                    const Positioned(left: 24, bottom: 34, width: 148,
                      child: Text('Watch the recipe. Get every ingredient with one tap.', style: TextStyle(fontSize: 17, height: 1.25, fontWeight: FontWeight.w600))),
                  ]),
                ),
                Expanded(
                  child: Container(
                    decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: cobalt, width: 5))),
                    padding: const EdgeInsets.fromLTRB(24, 26, 24, 28),
                    child: Form(
                      key: _form,
                      child: AutofillGroup(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          Text(_register ? 'Create your account' : 'Sign in', style: text.headlineMedium),
                          const SizedBox(height: 18),
                          if (_register) _field(_name, 'Full name', AutofillHints.name, (v) => v.trim().isEmpty ? 'Enter your name.' : null),
                          _field(_email, 'Email', AutofillHints.email, (v) => v.contains('@') ? null : 'Enter a valid email.', type: TextInputType.emailAddress),
                          if (_register) _field(_phone, 'Phone', AutofillHints.telephoneNumber,
                            (v) => RegExp(r'^\+?[0-9]{10,15}$').hasMatch(v.replaceAll(' ', '')) ? null : 'Use 10 to 15 digits, like +905551234567.', type: TextInputType.phone),
                          _field(_password, 'Password', _register ? AutofillHints.newPassword : AutofillHints.password,
                            (v) => _register && v.length < 8 ? 'Use at least 8 characters.' : v.isEmpty ? 'Enter your password.' : null, secret: true),
                          if (_register) SwitchListTile(
                            contentPadding: EdgeInsets.zero, value: _creator, onChanged: (v) => setState(() => _creator = v),
                            title: const Text('I want to publish recipes'), subtitle: const Text('Earn 3% of the groceries your reels sell.')),
                          const SizedBox(height: 6),
                          BusyButton(label: _register ? 'Create account' : 'Sign in', onPressed: _submit),
                          const SizedBox(height: 8),
                          TextButton(onPressed: () => setState(() => _register = !_register),
                            child: Text(_register ? 'I already have an account' : 'Create an account')),
                          if (kDebugMode && !_register) ...[
                            const SizedBox(height: 10),
                            const Text('Demo accounts (debug builds only)', style: TextStyle(color: muted, fontSize: 13)),
                            Wrap(spacing: 8, children: [
                              for (final (label, email) in const [('Customer', 'burak'), ('Creator', 'elif'), ('Picker', 'picker2'), ('Courier', 'courier2')])
                                ActionChip(label: Text(label), onPressed: () {
                                  _email.text = '$email@example.com';
                                  _password.text = 'yumio123';
                                  _submit();
                                }),
                            ]),
                          ],
                        ]),
                      ),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        )),
      ),
    );
  }
}
