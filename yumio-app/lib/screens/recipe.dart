import 'dart:math';

import 'package:flutter/material.dart';

import '../api.dart';
import '../ui.dart';
import 'account.dart';
import 'reels.dart';

class RecipeScreen extends StatefulWidget {
  const RecipeScreen(this.id, {super.key, required this.openCart});
  final int id;
  final VoidCallback openCart;
  @override
  State<RecipeScreen> createState() => _RecipeScreenState();
}

class _RecipeScreenState extends State<RecipeScreen> {
  final _plate = GlobalKey();
  int? _servings;

  /// Same rounding as sp_add_recipe_to_cart: whole packs, at least one.
  int _packs(Json i, int servings, int base) {
    final swapped = i['availability'] == 'SUBSTITUTED';
    return max(1, (number(i['amount']) * servings / base / number(i[swapped ? 'substitute_pack_size' : 'pack_size']) - 1e-9).ceil());
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: Loader<Json>(
        load: () async => await api.get('/recipes/${widget.id}?${session.addressQuery}') as Json,
        builder: (context, r, reload) {
          final ingredients = (r['ingredients'] as List).cast<Json>();
          final food = [for (final i in ingredients) emojiFor(i['product_name'])];
          final base = r['servings'] as int, servings = _servings ?? base;
          var total = 0.0;
          for (final i in ingredients) {
            if (i['availability'] == 'SKIPPED') continue;
            total += _packs(i, servings, base) * number(i[i['availability'] == 'SUBSTITUTED' ? 'substitute_price' : 'price']);
          }
          return Column(children: [
            Expanded(
              child: CustomScrollView(slivers: [
                SliverAppBar(
                  pinned: true, expandedHeight: 250, backgroundColor: clothFor(r['recipe_id']),
                  flexibleSpace: FlexibleSpaceBar(
                    background: SafeArea(child: Center(child: SizedBox.square(key: _plate, dimension: 210, child: Plate(size: 210, food: food)))))),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
                  sliver: SliverList.list(children: [
                    Text(r['title'], style: text.headlineLarge),
                    const SizedBox(height: 8),
                    Text('${r['creator']}, ${r['prep_minutes']} min', style: text.bodyLarge!.copyWith(color: muted)),
                    if (r['description'] != null) ...[const SizedBox(height: 10), Text(r['description'], style: text.bodyLarge)],
                    const SizedBox(height: 22),
                    Row(children: [
                      Expanded(child: Text('Ingredients for $servings', style: text.titleLarge)),
                      Stepper2(value: servings, max: 12, label: 'servings', onChanged: (v) => setState(() => _servings = v)),
                    ]),
                    const SizedBox(height: 8),
                    for (final i in ingredients) _ingredient(i, servings, base),
                    const SizedBox(height: 26),
                    Row(children: [
                      Expanded(child: Text(r['rating_count'] == 0 ? 'No ratings yet' : 'Rated ${number(r['avg_rating']).toStringAsFixed(1)} by ${r['rating_count']}', style: text.titleLarge)),
                      if (r['can_rate'] == true) TextButton(onPressed: () => _rate(reload), child: const Text('Rate recipe')),
                    ]),
                    for (final v in (r['ratings'] as List).cast<Json>())
                      ListTile(
                        contentPadding: EdgeInsets.zero, title: Text(v['full_name']),
                        subtitle: v['comment'] == null ? null : Text(v['comment'], style: const TextStyle(color: ink)),
                        trailing: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.star_rounded, size: 20, color: cobalt), Text('${v['score']}', style: text.titleMedium)])),
                  ]),
                ),
              ]),
            ),
            Container(
              decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: cobalt, width: 2))),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: SafeArea(top: false, child: Row(children: [
                Text(money(total), style: text.titleLarge),
                const SizedBox(width: 18),
                Expanded(child: BusyButton(label: 'Add all ingredients', onPressed: total == 0 ? null : () async {
                  if (session.addressId == null) {
                    await editAddress(context);
                    if (session.addressId == null || !context.mounted) return;
                  }
                  await addRecipeToCart(context, r, servings, from: _plate, food: food, openCart: () {
                    Navigator.of(context).popUntil((x) => x.isFirst);
                    widget.openCart();
                  });
                })),
              ])),
            ),
          ]);
        },
      ),
    );
  }

  Widget _ingredient(Json i, int servings, int base) {
    final packs = _packs(i, servings, base);
    final (note, color) = switch (i['availability']) {
      'SUBSTITUTED' => ('Sold out. You get $packs × ${i['substitute_name']}', const Color(0xFF7A5B00)),
      'SKIPPED' => ('${i['product_name']} is sold out near you', tomato),
      _ => ('$packs × ${i['product_name']}', muted),
    };
    final price = i['availability'] == 'SUBSTITUTED' ? i['substitute_price'] : i['price'];
    final scaled = servings == base ? '' : ' (${amount((number(i['amount']) * servings / base).toStringAsFixed(0))} ${i['pack_unit']})';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(children: [
        SizedBox(width: 44, child: Text(emojiFor(i['product_name']), style: const TextStyle(fontSize: 26))),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${i['display_text']}$scaled', style: Theme.of(context).textTheme.titleMedium),
          Text(note, style: TextStyle(color: color, fontSize: 14)),
        ])),
        if (i['availability'] != 'SKIPPED') Text(money(packs * number(price))),
      ]),
    );
  }

  Future<void> _rate(Future<void> Function() reload) async {
    final saved = await showModalBottomSheet<bool>(
      context: context, isScrollControlled: true, showDragHandle: true, backgroundColor: Colors.white, builder: (_) => _RateSheet(widget.id));
    if (saved == true) {
      if (mounted) toast(context, 'Rating saved.');
      await reload();
    }
  }
}

class _RateSheet extends StatefulWidget {
  const _RateSheet(this.recipeId);
  final int recipeId;
  @override
  State<_RateSheet> createState() => _RateSheetState();
}

class _RateSheetState extends State<_RateSheet> {
  int _score = 0;
  final _comment = TextEditingController();
  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(20, 0, 20, 24 + MediaQuery.viewInsetsOf(context).bottom),
    child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Rate this recipe', style: Theme.of(context).textTheme.headlineMedium),
      const SizedBox(height: 4),
      const Text('You can rate a recipe once.', style: TextStyle(color: muted)),
      const SizedBox(height: 10),
      Row(children: [
        for (var s = 1; s <= 5; s++)
          IconButton(tooltip: '$s of 5', iconSize: 40, color: cobalt, onPressed: () => setState(() => _score = s),
            icon: Icon(s <= _score ? Icons.star_rounded : Icons.star_outline_rounded)),
      ]),
      const SizedBox(height: 10),
      TextField(controller: _comment, maxLength: 500, maxLines: 3, decoration: const InputDecoration(labelText: 'Comment (optional)')),
      const SizedBox(height: 8),
      BusyButton(label: 'Save rating', onPressed: _score == 0 ? null : () async {
        final comment = _comment.text.trim();
        final ok = await attempt(context, () async {
          await api.post('/recipes/${widget.recipeId}/ratings', {'score': _score, 'comment': comment.isEmpty ? null : comment});
          return true;
        });
        if (ok == true && context.mounted) Navigator.pop(context, true);
      }),
    ]),
  );
}
