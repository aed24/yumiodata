import 'dart:math';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../api.dart';
import '../ui.dart';
import 'account.dart';
import 'recipe.dart';

/// Where flying ingredients land.
final cartIconKey = GlobalKey();

class ReelsScreen extends StatefulWidget {
  const ReelsScreen({super.key, required this.active, required this.openCart});
  final bool active;
  final VoidCallback openCart;
  @override
  State<ReelsScreen> createState() => _ReelsScreenState();
}

class _ReelsScreenState extends State<ReelsScreen> {
  final List<Json> _reels = [];
  int? _next = 1;
  int _current = 0, _generation = 0;
  bool _loading = false;
  String? _error;
  int? _address = session.addressId;

  @override
  void initState() {
    super.initState();
    session.addListener(_addressChanged);
    _more();
  }

  @override
  void dispose() {
    session.removeListener(_addressChanged);
    super.dispose();
  }

  void _addressChanged() {
    if (_address == session.addressId) return;
    _address = session.addressId; // another store, other stock
    _reload();
  }

  void _reload() {
    _generation++;
    setState(() {
      _reels.clear();
      _next = 1;
      _current = 0;
      _loading = false;
      _error = null;
    });
    _more();
  }

  Future<void> _more() async {
    if (_loading || _next == null) return;
    final generation = _generation;
    setState(() => _loading = true);
    try {
      final page = await api.get('/reels?page=$_next&${session.addressQuery}') as Json;
      if (!mounted || generation != _generation) return;
      setState(() {
        _reels.addAll((page['data'] as List).cast<Json>());
        _next = page['next_page'];
      });
    } on ApiException catch (e) {
      if (mounted && generation == _generation) setState(() => _error = e.message);
    } finally {
      if (mounted && generation == _generation) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_reels.isEmpty) {
      if (_loading) return const Center(child: CircularProgressIndicator());
      return EmptyState(
        title: _error == null ? 'No reels yet' : 'Reels did not load', body: _error ?? 'New recipes appear here once they are approved.',
        action: 'Try again', onAction: _reload);
    }
    return PageView.builder(
      key: ValueKey(_generation),
      scrollDirection: Axis.vertical,
      itemCount: _reels.length,
      onPageChanged: (i) {
        setState(() => _current = i);
        if (i >= _reels.length - 3) _more();
      },
      itemBuilder: (_, i) => Reel(_reels[i], playing: widget.active && i == _current, openCart: widget.openCart),
    );
  }
}

class Reel extends StatefulWidget {
  const Reel(this.recipe, {super.key, required this.playing, required this.openCart});
  final Json recipe;
  final bool playing;
  final VoidCallback openCart;
  @override
  State<Reel> createState() => _ReelState();
}

class _ReelState extends State<Reel> {
  late int _servings = widget.recipe['servings'];
  final _plate = GlobalKey();
  VideoPlayerController? _video;
  bool _ready = false;
  static bool _muted = true; // the choice stays while scrolling

  List<Json> get _ingredients => (widget.recipe['ingredients'] as List).cast<Json>();
  List<String> get _food => [for (final i in _ingredients) emojiFor(i['product_name'])];

  @override
  void initState() {
    super.initState();
    final url = widget.recipe['video_url'] as String;
    if (url.startsWith('/api/')) { // seeded demo recipes have no video file; they show the plate
      final video = _video = VideoPlayerController.networkUrl(Uri.parse('$apiUrl$url'))..setLooping(true)..setVolume(0);
      video.initialize().then((_) {
        if (!mounted) return;
        setState(() => _ready = true);
        _sync();
      }, onError: (_) {}); // the plate stays visible
    }
  }

  @override
  void didUpdateWidget(Reel old) {
    super.didUpdateWidget(old);
    if (old.playing != widget.playing) _sync();
  }

  void _sync() {
    if (_ready) _video!.setVolume(_muted ? 0 : 1);
    if (_ready) widget.playing ? _video!.play() : _video!.pause();
  }

  @override
  void dispose() {
    _video?.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    if (session.addressId == null) {
      await editAddress(context);
      if (session.addressId == null || !mounted) return;
    }
    await addRecipeToCart(context, widget.recipe, _servings, from: _plate, food: _food, openCart: widget.openCart);
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.recipe;
    final text = Theme.of(context).textTheme;
    final onVideo = _ready;
    final color = onVideo ? Colors.white : ink;
    final known = session.addressId != null;
    final available = _ingredients.where((i) => i['availability'] != 'SKIPPED').length;
    return Container(
      color: clothFor(r['recipe_id']),
      child: Stack(fit: StackFit.expand, children: [
        if (onVideo) ...[
          FittedBox(fit: BoxFit.cover, clipBehavior: Clip.hardEdge,
            child: SizedBox(width: _video!.value.size.width, height: _video!.value.size.height, child: VideoPlayer(_video!))),
          const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
            begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: [0, .2, .45, 1],
            colors: [Color(0x8014204A), Color(0x0014204A), Color(0x0014204A), Color(0xE614204A)]))),
        ],
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Flexible(child: AddressButton(color: color)),
                const Spacer(),
                if (onVideo) IconButton(
                  tooltip: _muted ? 'Turn sound on' : 'Turn sound off', color: color, icon: Icon(_muted ? Icons.volume_off : Icons.volume_up),
                  onPressed: () {
                    setState(() => _muted = !_muted);
                    _sync();
                  }),
              ]),
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _open(context),
                  child: LayoutBuilder(builder: (_, box) {
                    final size = min(box.maxWidth, box.maxHeight) * 0.98;
                    return Center(child: SizedBox.square(key: _plate, dimension: size, child: onVideo ? null : Turning(on: widget.playing, child: Plate(size: size, food: _food))));
                  }),
                ),
              ),
              Semantics(button: true, child: GestureDetector(onTap: () => _open(context),
                child: Text(r['title'], maxLines: 3, overflow: TextOverflow.ellipsis, style: text.headlineLarge!.copyWith(color: color)))),
              const SizedBox(height: 8),
              Row(children: [
                Flexible(child: Text('${r['creator']}, ${r['prep_minutes']} min', overflow: TextOverflow.ellipsis, style: text.bodyLarge!.copyWith(color: color))),
                if (r['rating_count'] > 0) ...[
                  const SizedBox(width: 12),
                  Icon(Icons.star_rounded, size: 20, color: color),
                  Text(number(r['avg_rating']).toStringAsFixed(1), style: text.titleMedium!.copyWith(color: color)),
                ],
              ]),
              if (known) Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(available == _ingredients.length ? 'All $available ingredients in stock near you' : '$available of ${_ingredients.length} ingredients in stock near you',
                  style: text.bodyMedium!.copyWith(color: color))),
              const SizedBox(height: 16),
              Row(children: [
                Semantics(label: 'Servings', child: Stepper2(value: _servings, max: 12, label: 'servings', onChanged: (v) => setState(() => _servings = v))),
                const SizedBox(width: 10),
                Expanded(child: BusyButton(label: 'Add all ingredients', onPressed: known && available == 0 ? null : _add)),
              ]),
            ]),
          ),
        ),
      ]),
    );
  }

  void _open(BuildContext context) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => RecipeScreen(widget.recipe['recipe_id'], openCart: widget.openCart)));
}

/// The demo plate turns slowly, like an overhead cooking shot. Still when the system asks for less motion.
class Turning extends StatefulWidget {
  const Turning({super.key, required this.on, required this.child});
  final bool on;
  final Widget child;
  @override
  State<Turning> createState() => _TurningState();
}

class _TurningState extends State<Turning> with SingleTickerProviderStateMixin {
  late final _turn = AnimationController(vsync: this, duration: const Duration(seconds: 60));

  void _sync() => widget.on && !MediaQuery.disableAnimationsOf(context) ? _turn.repeat() : _turn.stop();
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(Turning old) {
    super.didUpdateWidget(old);
    _sync();
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RotationTransition(turns: _turn, child: widget.child);
}

/// BR-04 one-tap add, shared by the reel and the recipe page.
Future<void> addRecipeToCart(BuildContext context, Json recipe, int servings,
    {required GlobalKey from, required List<String> food, required VoidCallback openCart}) async {
  final rows = await attempt(context, () async {
    final result = await api.post('/recipes/${recipe['recipe_id']}/add-to-cart', {'address_id': session.addressId, 'servings': servings}) as Json;
    session.setCart(await api.get('/cart') as Json);
    return (result['ingredients'] as List).cast<Json>();
  });
  if (rows == null || !context.mounted) return;
  flyToCart(context, from, food);
  if (rows.every((r) => r['result'] == 'ADDED')) {
    toast(context, 'Added ${rows.length} ingredients for $servings.', action: 'View cart', onAction: openCart);
    return;
  }
  showModalBottomSheet<void>(
    context: context, backgroundColor: Colors.white, showDragHandle: true, isScrollControlled: true,
    builder: (c) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(rows.any((r) => r['result'] == 'SKIPPED') ? 'Some ingredients are sold out' : 'We swapped an ingredient', style: Theme.of(c).textTheme.headlineMedium),
          const SizedBox(height: 10),
          for (final r in rows)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Text(emojiFor(r['product_name'] ?? r['display_text']), style: const TextStyle(fontSize: 26)),
              title: Text(r['display_text']),
              subtitle: Text(switch (r['result']) {
                'ADDED' => '${r['packs_needed']} × ${r['product_name']}',
                'SUBSTITUTED' => 'Replaced with ${r['packs_needed']} × ${r['product_name']}',
                _ => 'Sold out, not added',
              }, style: TextStyle(color: r['result'] == 'SKIPPED' ? tomato : muted)),
            ),
          const SizedBox(height: 12),
          FilledButton(onPressed: () { Navigator.pop(c); openCart(); }, child: const Text('View cart')),
        ]),
      ),
    ),
  );
}

void flyToCart(BuildContext context, GlobalKey from, List<String> food) {
  final start = from.currentContext?.findRenderObject() as RenderBox?;
  final end = cartIconKey.currentContext?.findRenderObject() as RenderBox?;
  final overlay = Overlay.of(context);
  final base = overlay.context.findRenderObject() as RenderBox;
  if (start == null || end == null || MediaQuery.disableAnimationsOf(context)) return;
  late final OverlayEntry entry;
  entry = OverlayEntry(builder: (_) => _Flight(
    food: food, size: start.size.width, start: start.localToGlobal(start.size.center(Offset.zero), ancestor: base),
    end: end.localToGlobal(end.size.center(Offset.zero), ancestor: base), done: () => entry.remove()));
  overlay.insert(entry);
}

class _Flight extends StatefulWidget {
  const _Flight({required this.food, required this.size, required this.start, required this.end, required this.done});
  final List<String> food;
  final double size;
  final Offset start, end;
  final VoidCallback done;
  @override
  State<_Flight> createState() => _FlightState();
}

class _FlightState extends State<_Flight> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000))..forward().whenComplete(widget.done);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final n = min(widget.food.length, 6);
    return IgnorePointer(
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, _) => Stack(children: [
            for (var i = 0; i < n; i++)
              () {
                final t = Interval(i * 0.07, 0.6 + i * 0.07, curve: Curves.easeInOutCubic).transform(_c.value);
                final angle = -pi / 2 + 2 * pi * i / n;
                final a = widget.start + Offset(cos(angle), sin(angle)) * widget.size * 0.24;
                final p = Offset.lerp(a, widget.end, t)! - Offset(0, sin(t * pi) * 90); // a small toss
                return Positioned(left: p.dx - 30, top: p.dy - 30, width: 60, height: 60,
                  child: Opacity(opacity: t >= 1 ? 0 : 1, child: Transform.scale(scale: 1 - t * 0.6,
                    child: Center(child: Text(widget.food[i], style: const TextStyle(fontSize: 42, decoration: TextDecoration.none))))));
              }(),
          ]),
        ),
      ),
    );
  }
}
