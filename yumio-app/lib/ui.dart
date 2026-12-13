import 'dart:math';

import 'package:flutter/material.dart';

import 'api.dart';

// Palette: enamel kitchenware. White surfaces, a cobalt rim, and one tablecloth color per dish.
const cobalt = Color(0xFF1D3FBB);
const ink = Color(0xFF14204A);
const muted = Color(0xFF5A6488);
const line = Color(0xFFD7DEF2);
const wash = Color(0xFFEFF3FC);
const tomato = Color(0xFFC7331F);
const butter = Color(0xFFFFD65A);
const leaf = Color(0xFF2B7A3D);
const cloths = [Color(0xFFFFD65A), Color(0xFFFFA58E), Color(0xFFC5DFA0), Color(0xFFA9CBF7)];

Color clothFor(int recipeId) => cloths[recipeId % cloths.length];

ThemeData buildTheme() {
  const shape = RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(14)));
  const button = TextStyle(fontFamily: 'Gabarito', fontSize: 17, fontWeight: FontWeight.w600);
  return ThemeData(
    fontFamily: 'Gabarito',
    scaffoldBackgroundColor: Colors.white,
    colorScheme: ColorScheme.fromSeed(seedColor: cobalt, primary: cobalt, surface: Colors.white, onSurface: ink, error: tomato),
    textTheme: const TextTheme(
      headlineLarge: TextStyle(fontSize: 38, height: 1.0, fontWeight: FontWeight.w800, letterSpacing: -0.6),
      headlineMedium: TextStyle(fontSize: 27, height: 1.1, fontWeight: FontWeight.w800, letterSpacing: -0.3),
      titleLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
      titleMedium: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
      bodyLarge: TextStyle(fontSize: 17, height: 1.35),
      bodyMedium: TextStyle(fontSize: 15, height: 1.35),
    ).apply(bodyColor: ink, displayColor: ink, fontFamily: 'Gabarito'),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white, surfaceTintColor: Colors.transparent, foregroundColor: ink, centerTitle: false,
      titleTextStyle: TextStyle(fontFamily: 'Gabarito', fontSize: 27, fontWeight: FontWeight.w800, color: ink, letterSpacing: -0.3),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: const Size(64, 52), shape: shape, textStyle: button)),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(minimumSize: const Size(64, 52), shape: shape, textStyle: button, side: const BorderSide(color: cobalt, width: 1.5))),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(textStyle: button.copyWith(fontSize: 15))),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12)), borderSide: BorderSide(color: Color(0xFF8A95BC))),
    ),
    dividerTheme: const DividerThemeData(color: line, space: 1, thickness: 1),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating, backgroundColor: ink, shape: shape, actionTextColor: butter,
      contentTextStyle: TextStyle(fontFamily: 'Gabarito', fontSize: 15, color: Colors.white)),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white, surfaceTintColor: Colors.transparent, height: 64, indicatorColor: wash,
      labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
        fontFamily: 'Gabarito', fontSize: 12, color: s.contains(WidgetState.selected) ? cobalt : muted,
        fontWeight: s.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w400)),
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(color: s.contains(WidgetState.selected) ? cobalt : muted)),
    ),
  );
}

// ---------- Formatting ----------
double number(dynamic v) => v == null ? 0 : double.parse('$v');
String money(dynamic v) => '${number(v).toStringAsFixed(2)} TRY';
String amount(dynamic v) {
  final n = number(v);
  return n == n.roundToDouble() ? '${n.toInt()}' : '$n';
}

String when(String iso) {
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  final d = DateTime.parse(iso).toLocal();
  return '${d.day} ${months[d.month - 1]}, ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}

const statusText = {
  'PENDING_PAYMENT': 'Waiting for payment', 'CONFIRMED': 'Confirmed', 'PICKING': 'Being packed',
  'OUT_FOR_DELIVERY': 'On the way', 'DELIVERED': 'Delivered', 'CANCELLED': 'Cancelled', 'EXPIRED': 'Payment time ran out',
  'DRAFT': 'Draft', 'PENDING_REVIEW': 'In review', 'APPROVED': 'Published', 'REJECTED': 'Rejected',
};
const categoryText = {
  'PRODUCE': 'Fruit & veg', 'DAIRY': 'Dairy & eggs', 'MEAT': 'Meat', 'DRY_GOODS': 'Pantry',
  'SPICES': 'Spices', 'BEVERAGE': 'Drinks', 'FROZEN': 'Frozen', 'OTHER': 'Other',
};

/// Picture for a product. The schema has no product images, so the name and category decide.
String emojiFor(String name, [String? category]) {
  const words = {
    'mushroom': '🍄', 'cream': '🥛', 'pasta': '🍝', 'penne': '🍝', 'parmesan': '🧀', 'cheese': '🧀', 'garlic': '🧄',
    'oil': '🫒', 'chicken': '🍗', 'yoghurt': '🥣', 'curry': '🌶️', 'rice': '🍚', 'lentil': '🫘', 'onion': '🧅',
    'butter': '🧈', 'egg': '🥚', 'tomato': '🍅', 'pepper': '🫑', 'water': '💧', 'bread': '🍞', 'lemon': '🍋', 'milk': '🥛',
    'potato': '🥔', 'carrot': '🥕', 'beef': '🥩', 'fish': '🐟',
  };
  final n = name.toLowerCase();
  for (final e in words.entries) {
    if (n.contains(e.key)) return e.value;
  }
  return const {'PRODUCE': '🥬', 'DAIRY': '🥛', 'MEAT': '🥩', 'DRY_GOODS': '🌾', 'SPICES': '🌿', 'BEVERAGE': '🧃', 'FROZEN': '🧊'}[category] ?? '🛒';
}

// ---------- Feedback ----------
void toast(BuildContext context, String message, {String? action, VoidCallback? onAction}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(message), persist: false, duration: const Duration(milliseconds: 2500),
      action: action == null ? null : SnackBarAction(label: action, onPressed: onAction!)));
}

/// Runs an API call and shows its error, if any. Returns null on failure.
Future<T?> attempt<T>(BuildContext context, Future<T> Function() work) async {
  try {
    return await work();
  } on ApiException catch (e) {
    if (context.mounted) toast(context, e.message);
    return null;
  }
}

Future<bool> confirm(BuildContext context, String title, String body, String action) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title), content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Go back')),
          TextButton(onPressed: () => Navigator.pop(c, true), style: TextButton.styleFrom(foregroundColor: tomato), child: Text(action)),
        ],
      ),
    ) ?? false;

/// A button that disables itself and shows progress while its work runs.
class BusyButton extends StatefulWidget {
  const BusyButton({super.key, required this.label, required this.onPressed, this.outlined = false, this.style});
  final String label;
  final Future<void> Function()? onPressed;
  final bool outlined;
  final ButtonStyle? style;
  @override
  State<BusyButton> createState() => _BusyButtonState();
}

class _BusyButtonState extends State<BusyButton> {
  bool _busy = false;

  Future<void> _run() async {
    setState(() => _busy = true);
    try {
      await widget.onPressed!();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final child = _busy
        ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: muted))
        : Text(widget.label);
    final action = _busy || widget.onPressed == null ? null : _run;
    return widget.outlined
        ? OutlinedButton(onPressed: action, style: widget.style, child: child)
        : FilledButton(onPressed: action, style: widget.style, child: child);
  }
}

/// Loads data, with loading, error and pull-to-refresh handling.
class Loader<T> extends StatefulWidget {
  const Loader({super.key, required this.load, required this.builder});
  final Future<T> Function() load;
  final Widget Function(BuildContext context, T data, Future<void> Function() reload) builder;
  @override
  State<Loader<T>> createState() => _LoaderState<T>();
}

class _LoaderState<T> extends State<Loader<T>> {
  T? _data;
  String? _error;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final id = ++_request;
    try {
      final data = await widget.load();
      if (!mounted || id != _request) return;
      setState(() {
        _data = data;
        _error = null;
      });
    } on ApiException catch (e) {
      if (!mounted || id != _request) return;
      if (_data == null) {
        setState(() => _error = e.message);
      } else {
        toast(context, e.message);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    if (data != null) return widget.builder(context, data, _load);
    if (_error == null) return const Center(child: CircularProgressIndicator());
    return EmptyState(title: 'Nothing loaded', body: _error!, action: 'Try again', onAction: () {
      setState(() => _error = null);
      _load();
    });
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.title, required this.body, this.action, this.onAction});
  final String title, body;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Plate(size: 132, food: []),
        const SizedBox(height: 24),
        Text(title, style: Theme.of(context).textTheme.titleLarge, textAlign: TextAlign.center),
        const SizedBox(height: 6),
        Text(body, textAlign: TextAlign.center, style: const TextStyle(color: muted, fontSize: 15, height: 1.35)),
        if (action != null) ...[const SizedBox(height: 20), FilledButton(onPressed: onAction, child: Text(action!))],
      ]),
    ),
  );
}

// ---------- Shared pieces ----------
/// The enamel plate: white, cobalt rim, with the ingredients of the recipe on it.
class Plate extends StatelessWidget {
  const Plate({super.key, required this.size, required this.food, this.shadow = const Color(0x1F14204A)});
  final double size;
  final List<String> food;
  final Color shadow;

  @override
  Widget build(BuildContext context) {
    final n = min(food.length, 6);
    final center = n >= 5; // one in the middle, the others around it
    final ring = center ? n - 1 : n;
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _PlatePainter(shadow),
          child: Stack(alignment: Alignment.center, children: [
            for (var i = 0; i < n; i++)
              () {
                final middle = center && i == n - 1;
                final angle = -pi / 2 + 2 * pi * i / max(ring, 1) + 0.35;
                final r = middle || n == 1 ? 0.0 : size * 0.25;
                return Transform.translate(
                  offset: Offset(cos(angle) * r, sin(angle) * r),
                  child: Transform.rotate(angle: (i.isEven ? 1 : -1) * 0.18,
                    child: Text(food[i], style: TextStyle(fontSize: size * (middle ? 0.21 : 0.205), height: 1.1), textScaler: TextScaler.noScaling)),
                );
              }(),
          ]),
        ),
      ),
    );
  }
}

class _PlatePainter extends CustomPainter {
  _PlatePainter(this.shadow);
  final Color shadow;
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero), r = size.width / 2;
    canvas.drawCircle(c + Offset(0, r * 0.07), r * 0.97, Paint()..color = shadow);
    canvas.drawCircle(c, r * 0.97, Paint()..color = cobalt);
    canvas.drawCircle(c, r * 0.915, Paint()..color = Colors.white);
    canvas.drawCircle(c, r * 0.72, Paint()..color = const Color(0xFFF1F4FC));
    canvas.drawCircle(c + Offset(0, r * 0.02), r * 0.70, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_PlatePainter old) => old.shadow != shadow;
}

class Stepper2 extends StatelessWidget {
  const Stepper2({super.key, required this.value, required this.onChanged, this.min = 1, this.max = 10, this.label = 'quantity'});
  final int value, min, max;
  final String label;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(color: Colors.white, border: Border.all(color: cobalt, width: 1.5), borderRadius: BorderRadius.circular(14)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      IconButton(tooltip: 'Less $label', onPressed: value > min ? () => onChanged(value - 1) : null, icon: const Icon(Icons.remove), color: cobalt),
      SizedBox(width: 22, child: Text('$value', textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium)),
      IconButton(tooltip: 'More $label', onPressed: value < max ? () => onChanged(value + 1) : null, icon: const Icon(Icons.add), color: cobalt),
    ]),
  );
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});
  final String status;
  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (status) {
      'DELIVERED' || 'APPROVED' => (const Color(0xFFDDF0DC), const Color(0xFF1C5C2B)),
      'CANCELLED' || 'EXPIRED' || 'REJECTED' => (const Color(0xFFFBE0DB), const Color(0xFF8F2113)),
      'PENDING_PAYMENT' || 'PENDING_REVIEW' => (const Color(0xFFFFEDB8), const Color(0xFF5E4600)),
      'DRAFT' => (wash, ink),
      _ => (const Color(0xFFDCE5FD), cobalt),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Text(statusText[status] ?? status, style: TextStyle(color: fg, fontSize: 13, fontWeight: FontWeight.w600)));
  }
}

class SumRow extends StatelessWidget {
  const SumRow(this.label, this.value, {super.key, this.strong = false});
  final String label, value;
  final bool strong;
  @override
  Widget build(BuildContext context) {
    final style = strong ? Theme.of(context).textTheme.titleLarge : Theme.of(context).textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(children: [Expanded(child: Text(label, style: style)), Text(value, style: style)]));
  }
}
