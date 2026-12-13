import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

import '../api.dart';
import '../ui.dart';

class CreatorScreen extends StatelessWidget {
  const CreatorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Studio')),
      body: Loader<Json>(
        load: () async => await api.get('/creator/recipes') as Json,
        builder: (context, data, reload) {
          Future<void> edit([int? id]) async {
            await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => RecipeEditor(id)));
            await reload();
          }
          return RefreshIndicator(
            onRefresh: reload,
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 32), children: [
              Text('You earned ${money(data['earnings'])}', style: text.headlineLarge),
              const SizedBox(height: 6),
              Text('3% of ${money(data['delivered_sales'])} in delivered groceries from your reels.', style: const TextStyle(color: muted)),
              const SizedBox(height: 20),
              FilledButton(onPressed: edit, child: const Text('New recipe')),
              const SizedBox(height: 24),
              Text('Your recipes', style: text.titleLarge),
              for (final r in (data['recipes'] as List).cast<Json>())
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(vertical: 4), title: Text(r['title']),
                  subtitle: Text('${r['ingredient_count']} ingredients${r['avg_rating'] == null ? '' : ', rated ${r['avg_rating']}'}', style: const TextStyle(color: muted)),
                  trailing: StatusChip(r['status']), onTap: () => edit(r['recipe_id'])),
            ]));
        }));
  }
}

class _Ingredient {
  _Ingredient(this.product, {String? amountText, String? display, this.substitute})
    : amount = TextEditingController(text: amountText), display = TextEditingController(text: display);
  final Json product;
  final TextEditingController amount, display;
  Json? substitute;
  void dispose() {
    amount.dispose();
    display.dispose();
  }
}

class RecipeEditor extends StatefulWidget {
  const RecipeEditor(this.id, {super.key});
  final int? id;
  @override
  State<RecipeEditor> createState() => _RecipeEditorState();
}

class _RecipeEditorState extends State<RecipeEditor> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController(), _description = TextEditingController(), _minutes = TextEditingController();
  final List<_Ingredient> _ingredients = [];
  late int? _id = widget.id;
  int _servings = 2, _duration = 0;
  String? _video, _error;
  String _status = 'DRAFT';
  late bool _loading = widget.id != null;
  bool get _editable => _status == 'DRAFT' || _status == 'REJECTED';

  @override
  void initState() {
    super.initState();
    if (widget.id != null) _load();
  }

  @override
  void dispose() {
    for (final c in [_title, _description, _minutes]) {
      c.dispose();
    }
    for (final i in _ingredients) {
      i.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final r = await api.get('/creator/recipes/$_id') as Json;
      if (!mounted) return;
      setState(() {
        _title.text = r['title'];
        _description.text = r['description'] ?? '';
        _minutes.text = '${r['prep_minutes']}';
        _servings = r['servings'];
        _duration = r['duration_sec'];
        _video = r['video_url'];
        _status = r['status'];
        _loading = false;
        _error = null;
        for (final i in _ingredients) {
          i.dispose();
        }
        _ingredients
          ..clear()
          ..addAll([
            for (final i in (r['ingredients'] as List).cast<Json>())
              _Ingredient(i, amountText: amount(i['amount']), display: i['display_text'],
                substitute: i['substitute_product_id'] == null ? null : {'product_id': i['substitute_product_id'], 'product_name': i['substitute_name']}),
          ]);
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _pickVideo() async {
    final file = await ImagePicker().pickVideo(source: ImageSource.gallery, maxDuration: const Duration(minutes: 3));
    if (file == null || !mounted) return;
    await attempt(context, () async {
      final url = await api.uploadVideo(await file.readAsBytes(), file.name);
      final player = VideoPlayerController.networkUrl(Uri.parse('$apiUrl$url'));
      try {
        await player.initialize();
        final seconds = player.value.duration.inSeconds;
        if (seconds < 5 || seconds > 180) throw ApiException('Choose a video between 5 seconds and 3 minutes.');
        if (mounted) {
          setState(() {
            _video = url;
            _duration = seconds;
          });
        }
      } on ApiException {
        rethrow;
      } catch (_) {
        throw ApiException('This video could not be read. Try an MP4 file.');
      } finally {
        await player.dispose();
      }
      return true;
    });
  }

  Future<Json?> _pickProduct(String title, {String? unit}) => showModalBottomSheet<Json>(
    context: context, isScrollControlled: true, showDragHandle: true, backgroundColor: Colors.white,
    builder: (_) => _ProductPicker(title, unit: unit, exclude: {for (final i in _ingredients) i.product['product_id'] as int}));

  Future<bool> _save() async {
    if (!_form.currentState!.validate()) return false;
    if (_video == null) {
      toast(context, 'Choose a video first.');
      return false;
    }
    final body = {
      'title': _title.text.trim(), 'description': _description.text.trim().isEmpty ? null : _description.text.trim(), 'video_url': _video,
      'duration_sec': _duration, 'servings': _servings, 'prep_minutes': int.parse(_minutes.text),
      'ingredients': [for (final i in _ingredients) {
        'product_id': i.product['product_id'], 'amount': double.parse(i.amount.text.replaceAll(',', '.')),
        'display_text': i.display.text.trim(), 'substitute_product_id': i.substitute?['product_id'],
      }],
    };
    final saved = await attempt(context, () async => await (_id == null ? api.post('/creator/recipes', body) : api.put('/creator/recipes/$_id', body)) as Json);
    if (saved != null) _id = saved['recipe_id'];
    return saved != null;
  }

  Future<void> _setStatus(String action, String message) async {
    final result = await attempt(context, () async => await api.patch('/creator/recipes/$_id/status', {'action': action}) as Json);
    if (result == null || !mounted) return;
    setState(() => _status = result['status']);
    toast(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    if (_loading) {
      return Scaffold(appBar: AppBar(), body: _error == null
          ? const Center(child: CircularProgressIndicator()) : EmptyState(title: 'Recipe did not load', body: _error!, action: 'Try again', onAction: _load));
    }
    return Scaffold(
      appBar: AppBar(title: Text(widget.id == null ? 'New recipe' : 'Edit recipe'), actions: [Padding(padding: const EdgeInsets.only(right: 20), child: StatusChip(_status))]),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 40), children: [
          if (!_editable) Container(
            padding: const EdgeInsets.all(14), margin: const EdgeInsets.only(bottom: 18), decoration: BoxDecoration(color: butter, borderRadius: BorderRadius.circular(12)),
            child: Text(_status == 'APPROVED' ? 'This recipe is live. Unpublish it to make changes.' : 'A moderator is reviewing this recipe. Withdraw it to make changes.')),
          IgnorePointer(
            ignoring: !_editable,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              BusyButton(label: _video == null ? 'Choose video' : 'Video added ($_duration s). Change it', outlined: true, onPressed: _pickVideo),
              const SizedBox(height: 16),
              TextFormField(controller: _title, maxLength: 150, decoration: const InputDecoration(labelText: 'Title'), validator: (v) => v!.trim().isEmpty ? 'Enter a title.' : null),
              const SizedBox(height: 8),
              TextFormField(controller: _description, maxLines: 4, minLines: 2, decoration: const InputDecoration(labelText: 'Description (optional)')),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(child: TextFormField(controller: _minutes, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Minutes to prepare'),
                  validator: (v) => (int.tryParse(v!) ?? 0) < 1 ? 'Enter minutes.' : null)),
                const SizedBox(width: 16),
                Column(children: [const Text('Servings', style: TextStyle(color: muted, fontSize: 13)), Stepper2(value: _servings, max: 12, label: 'servings', onChanged: (v) => setState(() => _servings = v))]),
              ]),
              const SizedBox(height: 26),
              Text('Ingredients', style: text.titleLarge),
              const Text('At least 3 are needed before you can submit.', style: TextStyle(color: muted)),
              for (final i in _ingredients) _ingredient(i),
              const SizedBox(height: 14),
              OutlinedButton(onPressed: () async {
                final p = await _pickProduct('Add an ingredient');
                if (p != null) setState(() => _ingredients.add(_Ingredient(p)));
              }, child: const Text('Add an ingredient')),
            ])),
          const SizedBox(height: 28),
          if (_editable) ...[
            BusyButton(label: 'Submit for review', onPressed: _ingredients.length < 3 ? null : () async {
              if (await _save()) await _setStatus('submit', 'Submitted for review.');
            }),
            const SizedBox(height: 8),
            BusyButton(label: 'Save draft', outlined: true, onPressed: () async {
              if (await _save() && context.mounted) toast(context, 'Draft saved.');
            }),
            if (_id != null) TextButton(
              style: TextButton.styleFrom(foregroundColor: tomato),
              onPressed: () async {
                if (!await confirm(context, 'Delete this recipe?', 'This cannot be undone.', 'Delete') || !context.mounted) return;
                final ok = await attempt(context, () async {
                  await api.delete('/creator/recipes/$_id');
                  return true;
                });
                if (ok == true && context.mounted) Navigator.pop(context);
              },
              child: const Text('Delete recipe')),
          ] else
            BusyButton(label: _status == 'APPROVED' ? 'Unpublish' : 'Withdraw', outlined: true,
              onPressed: () => _setStatus('unpublish', 'Moved back to drafts.')),
        ])));
  }

  Widget _ingredient(_Ingredient i) => Padding(
    key: ObjectKey(i),
    padding: const EdgeInsets.only(top: 18),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Text(emojiFor(i.product['product_name']), style: const TextStyle(fontSize: 24)),
        const SizedBox(width: 10),
        Expanded(child: Text(i.product['product_name'], style: Theme.of(context).textTheme.titleMedium)),
        IconButton(tooltip: 'Remove ${i.product['product_name']}', icon: const Icon(Icons.close), onPressed: () {
          setState(() => _ingredients.remove(i));
          WidgetsBinding.instance.addPostFrameCallback((_) => i.dispose());
        }),
      ]),
      const SizedBox(height: 6),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 110, child: TextFormField(
          controller: i.amount, keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: 'Amount', suffixText: i.product['pack_unit']),
          validator: (v) => (double.tryParse(v!.replaceAll(',', '.')) ?? 0) <= 0 ? 'Required' : null)),
        const SizedBox(width: 10),
        Expanded(child: TextFormField(controller: i.display, maxLength: 100, decoration: const InputDecoration(labelText: 'Shown as', hintText: '2 cloves garlic', counterText: ''),
          validator: (v) => v!.trim().isEmpty ? 'Enter the text people see.' : null)),
      ]),
      Align(alignment: Alignment.centerLeft, child: TextButton(
        onPressed: () async {
          if (i.substitute != null) return setState(() => i.substitute = null);
          final p = await _pickProduct('If sold out, use', unit: i.product['pack_unit']);
          if (p != null) setState(() => i.substitute = p);
        },
        child: Text(i.substitute == null ? 'Add a substitute' : 'If sold out: ${i.substitute!['product_name']}. Remove'))),
    ]));
}

class _ProductPicker extends StatelessWidget {
  const _ProductPicker(this.title, {required this.exclude, this.unit});
  final String title;
  final Set<int> exclude;
  final String? unit; // a substitute must be sold in the same unit
  @override
  Widget build(BuildContext context) => FractionallySizedBox(
    heightFactor: .8,
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 8), child: Text(title, style: Theme.of(context).textTheme.headlineMedium)),
      Expanded(child: Loader<List<Json>>(
        load: () async => ((await api.get('/products'))['data'] as List).cast<Json>()
            .where((p) => !exclude.contains(p['product_id']) && (unit == null || p['pack_unit'] == unit)).toList(),
        builder: (_, products, _) => products.isEmpty
            ? const EmptyState(title: 'No matching products', body: 'A substitute must be sold in the same unit.')
            : ListView(children: [
                for (final p in products) ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20), leading: Text(emojiFor(p['product_name'], p['category']), style: const TextStyle(fontSize: 24)),
                  title: Text(p['product_name']), subtitle: Text(money(p['price']), style: const TextStyle(color: muted)), onTap: () => Navigator.pop(context, p)),
              ]))),
    ]));
}
