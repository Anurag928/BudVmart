import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../core/theme.dart';
import '../models/models.dart';

// ---------------------------------------------------------------- navigation
Route<T> fadeSlide<T>(Widget page) => PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 380),
      reverseTransitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, a, __, child) {
        final c = CurvedAnimation(parent: a, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: c,
          child: SlideTransition(position: Tween(begin: const Offset(0.06, 0), end: Offset.zero).animate(c), child: child),
        );
      },
    );

Future<T?> go<T>(BuildContext c, Widget page) => Navigator.of(c).push(fadeSlide<T>(page));
void goReplace(BuildContext c, Widget page) => Navigator.of(c).pushReplacement(fadeSlide(page));

// ---------------------------------------------------------------- feedback
void toast(BuildContext c, String msg, {bool error = false}) {
  final m = ScaffoldMessenger.of(c);
  m.hideCurrentSnackBar();
  m.showSnackBar(SnackBar(
    backgroundColor: error ? C.petal : C.leaf800,
    duration: const Duration(milliseconds: 2200),
    margin: const EdgeInsets.fromLTRB(16, 0, 16, 90),
    content: Row(children: [
      Icon(error ? Icons.error_outline : Icons.check_circle, color: Colors.white, size: 18),
      const SizedBox(width: 10),
      Expanded(child: Text(msg)),
    ]),
  ));
}

Future<T?> showSheet<T>(BuildContext c, String title, Widget Function(BuildContext) builder) {
  return showModalBottomSheet<T>(
    context: c, isScrollControlled: true, backgroundColor: C.cream, useSafeArea: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
    builder: (ctx) => Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: C.mute.withOpacity(.4), borderRadius: BorderRadius.circular(9)))),
          const SizedBox(height: 14),
          Text(title, style: display(24)),
          const SizedBox(height: 16),
          builder(ctx),
        ]),
      ),
    ),
  );
}

Future<bool> confirm(BuildContext c, String title, String msg, {String yes = 'Confirm', bool danger = false}) async {
  final r = await showDialog<bool>(
    context: c,
    builder: (ctx) => AlertDialog(
      backgroundColor: C.cream, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      title: Text(title, style: display(22)), content: Text(msg, style: body(14, color: C.soft)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Cancel', style: body(14, w: FontWeight.w700, color: C.soft))),
        TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(yes, style: body(14, w: FontWeight.w800, color: danger ? C.petal : C.leaf600))),
      ],
    ),
  );
  return r ?? false;
}

// ---------------------------------------------------------------- tap feedback
class Press extends StatefulWidget {
  final Widget child; final VoidCallback? onTap; final double scale;
  const Press({super.key, required this.child, this.onTap, this.scale = .96});
  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> {
  bool down = false;
  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => down = true),
        onTapCancel: () => setState(() => down = false),
        onTapUp: (_) => setState(() => down = false),
        onTap: widget.onTap,
        child: AnimatedScale(scale: down ? widget.scale : 1, duration: const Duration(milliseconds: 110), child: widget.child),
      );
}

// ---------------------------------------------------------------- buttons
class GButton extends StatelessWidget {
  final String label; final VoidCallback? onTap; final IconData? icon; final bool loading, expand;
  final Gradient gradient; final Color textColor;
  const GButton(this.label, {super.key, this.onTap, this.icon, this.loading = false, this.expand = true,
      this.gradient = C.brand, this.textColor = Colors.white});

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null && !loading;
    return Press(
      onTap: enabled ? onTap : null,
      child: AnimatedOpacity(
        opacity: enabled ? 1 : .5, duration: const Duration(milliseconds: 200),
        child: Container(
          width: expand ? double.infinity : null,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
          decoration: BoxDecoration(
            gradient: gradient, borderRadius: BorderRadius.circular(18),
            boxShadow: [BoxShadow(color: C.leaf500.withOpacity(.4), blurRadius: 22, offset: const Offset(0, 10), spreadRadius: -8)],
          ),
          child: Row(mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
            if (loading)
              SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.4, color: textColor))
            else ...[
              if (icon != null) ...[Icon(icon, color: textColor, size: 18), const SizedBox(width: 8)],
              Text(label, style: body(14.5, w: FontWeight.w800, color: textColor)),
            ],
          ]),
        ),
      ),
    );
  }
}

class SoftButton extends StatelessWidget {
  final String label; final VoidCallback? onTap; final IconData? icon; final bool danger, expand;
  const SoftButton(this.label, {super.key, this.onTap, this.icon, this.danger = false, this.expand = true});
  @override
  Widget build(BuildContext context) {
    final fg = danger ? C.petal : C.leaf700;
    return Press(
      onTap: onTap,
      child: Container(
        width: expand ? double.infinity : null,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
        decoration: BoxDecoration(color: danger ? C.petal.withOpacity(.1) : C.leaf100, borderRadius: BorderRadius.circular(16)),
        child: Row(mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
          if (icon != null) ...[Icon(icon, color: fg, size: 17), const SizedBox(width: 7)],
          Text(label, style: body(13.5, w: FontWeight.w800, color: fg)),
        ]),
      ),
    );
  }
}

// ---------------------------------------------------------------- cards & layout
class Panel extends StatelessWidget {
  final Widget child; final EdgeInsets padding; final VoidCallback? onTap; final Color color;
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.onTap, this.color = Colors.white});
  @override
  Widget build(BuildContext context) {
    final box = Container(
      padding: padding,
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(24), border: Border.all(color: C.leaf900.withOpacity(.05)), boxShadow: softShadow(.14)),
      child: child,
    );
    return onTap == null ? box : Press(onTap: onTap, scale: .98, child: box);
  }
}

class SectionTitle extends StatelessWidget {
  final String title; final Widget? trailing;
  const SectionTitle(this.title, {super.key, this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(0, 6, 0, 12),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(title, style: display(21)),
          if (trailing != null) trailing!,
        ]),
      );
}

class Field extends StatelessWidget {
  final String label; final TextEditingController? ctrl; final String? hint, prefix; final TextInputType? type;
  final bool obscure; final int lines; final ValueChanged<String>? onChanged; final int? maxLen;
  const Field(this.label, {super.key, this.ctrl, this.hint, this.prefix, this.type, this.obscure = false, this.lines = 1, this.onChanged, this.maxLen});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 6),
            child: Text(label.toUpperCase(), style: body(11, w: FontWeight.w800, color: C.soft)),
          ),
          TextField(
            controller: ctrl, keyboardType: type, obscureText: obscure, maxLines: lines, onChanged: onChanged, maxLength: maxLen,
            style: body(14.5, w: FontWeight.w600),
            decoration: InputDecoration(hintText: hint, prefixText: prefix, counterText: '', prefixStyle: body(14.5, w: FontWeight.w700)),
          ),
        ]),
      );
}

class Pill extends StatelessWidget {
  final String text; final Color bg, fg; final IconData? icon;
  const Pill(this.text, {super.key, this.bg = C.leaf100, this.fg = C.leaf800, this.icon});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 12, color: fg), const SizedBox(width: 4)],
          Text(text, style: body(11, w: FontWeight.w800, color: fg)),
        ]),
      );
}

class StatusChip extends StatelessWidget {
  final String status;
  const StatusChip(this.status, {super.key});
  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (status) {
      OS.placed => (C.marigold.withOpacity(.35), const Color(0xFF8A5A00)),
      OS.confirmed => (C.leaf100, C.leaf800),
      OS.packed => (C.leaf200, C.leaf900),
      OS.out => (const Color(0xFFDCEBFF), C.sky),
      OS.delivered => (C.leaf600, Colors.white),
      _ => (C.petal.withOpacity(.15), C.petal),
    };
    return Pill(OS.labels[status] ?? status, bg: bg, fg: fg);
  }
}

class EmptyState extends StatelessWidget {
  final String emoji, title, hint; final Widget? action;
  const EmptyState(this.emoji, this.title, {super.key, this.hint = '', this.action});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(emoji, style: const TextStyle(fontSize: 64))
                .animate(onPlay: (c) => c.repeat(reverse: true)).moveY(begin: -6, end: 6, duration: 1800.ms, curve: Curves.easeInOut),
            const SizedBox(height: 12),
            Text(title, style: display(22), textAlign: TextAlign.center),
            if (hint.isNotEmpty) ...[const SizedBox(height: 6), Text(hint, style: body(13.5, color: C.soft), textAlign: TextAlign.center)],
            if (action != null) ...[const SizedBox(height: 18), action!],
          ]),
        ),
      );
}

// ---------------------------------------------------------------- product art
class ProductVisual extends StatelessWidget {
  final Product product; final double? size; final double radius; final bool hero, float;
  const ProductVisual(this.product, {super.key, this.size, this.radius = 22, this.hero = false, this.float = true});

  static const _grad = {
    'vegetables': [C.leaf100, C.leaf300], 'fruits': [Color(0xFFFFF0C2), C.marigold], 'flowers': [Color(0xFFFFE0E6), C.petalSoft],
    'groceries': [Color(0xFFF7E9CB), Color(0xFFD9A85B)], 'juices': [Color(0xFFFFE3C7), Color(0xFFFF9A4D)], 'dairy': [Color(0xFFF0F6FF), Color(0xFF9CC4F5)],
  };

  @override
  Widget build(BuildContext context) {
    final g = _grad[product.category] ?? const [C.leaf100, C.leaf300];
    Widget inner;
    final img = product.image;
    if (img != null && img.isNotEmpty) {
      inner = img.startsWith('http')
          ? Image.network(img, fit: BoxFit.cover, width: double.infinity, height: double.infinity, errorBuilder: (_, __, ___) => _emoji())
          : Image.file(File(img), fit: BoxFit.cover, width: double.infinity, height: double.infinity, errorBuilder: (_, __, ___) => _emoji());
    } else {
      inner = _emoji();
    }
    final box = Container(
      width: size, height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: g),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(fit: StackFit.expand, children: [
        Positioned(right: -18, top: -18, child: Container(width: 70, height: 70, decoration: BoxDecoration(color: Colors.white.withOpacity(.35), shape: BoxShape.circle))),
        inner,
      ]),
    );
    return hero ? Hero(tag: 'product-${product.id}', child: box) : box;
  }

  Widget _emoji() => Center(
        child: LayoutBuilder(builder: (_, c) {
          final s = (c.maxWidth.isFinite ? c.maxWidth : 80) * .5;
          final t = Text(product.emoji, style: TextStyle(fontSize: s.clamp(24, 120).toDouble()));
          return float ? t.animate(onPlay: (a) => a.repeat(reverse: true)).moveY(begin: -4, end: 5, duration: 2200.ms, curve: Curves.easeInOut) : t;
        }),
      );
}

// ---------------------------------------------------------------- numbers
class AnimatedNumber extends StatelessWidget {
  final num value; final String prefix; final TextStyle style; final int decimals;
  const AnimatedNumber(this.value, {super.key, this.prefix = '', required this.style, this.decimals = 0});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.toDouble()), duration: const Duration(milliseconds: 1100), curve: Curves.easeOutCubic,
        builder: (_, v, __) => Text(prefix + (decimals == 0 ? inr(v).replaceFirst('₹', '') : v.toStringAsFixed(decimals)), style: style),
      );
}

/// Reveals a child with a staggered fade + rise.
extension Rise on Widget {
  Widget rise([int i = 0]) => animate(delay: (50 * i).ms).fadeIn(duration: 450.ms).slideY(begin: .12, end: 0, duration: 450.ms, curve: Curves.easeOutCubic);
}

// ---------------------------------------------------------------- confetti
class Confetti extends StatefulWidget {
  const Confetti({super.key});
  @override
  State<Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<Confetti> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(seconds: 3))..forward();
  final r = Random(3);
  late final List<List<double>> bits = List.generate(60, (i) => <double>[r.nextDouble(), r.nextDouble() * .4, r.nextDouble() * 2 * pi, .6 + r.nextDouble() * .8, r.nextInt(5).toDouble()]);
  @override
  void dispose() { c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: AnimatedBuilder(
          animation: c,
          builder: (_, __) => CustomPaint(size: Size.infinite, painter: _ConfettiPainter(c.value, bits)),
        ),
      );
}

class _ConfettiPainter extends CustomPainter {
  final double t; final List<List<double>> bits;
  _ConfettiPainter(this.t, this.bits);
  static const colors = [C.leaf500, C.marigold, C.petalSoft, C.leaf300, C.marigoldDeep];
  @override
  void paint(Canvas canvas, Size s) {
    for (final b in bits) {
      final p = ((t - b[1]) / (1 - b[1])).clamp(0.0, 1.0);
      if (p <= 0) continue;
      final x = b[0] * s.width + sin(p * 6 + b[2]) * 24;
      final y = -20 + p * (s.height + 40) * b[3].clamp(.6, 1.2);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p * 8 + b[2]);
      final paint = Paint()..color = colors[b[4].toInt()].withOpacity((1 - p * .6).clamp(0, 1));
      canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-4, -7, 8, 14), const Radius.circular(2)), paint);
      canvas.restore();
    }
  }
  @override
  bool shouldRepaint(_ConfettiPainter o) => o.t != t;
}

// ---------------------------------------------------------------- aurora header background
class Aurora extends StatelessWidget {
  final Widget child; final double radius; final List<Color>? colors; final EdgeInsets padding;
  const Aurora({super.key, required this.child, this.radius = 32, this.colors, this.padding = const EdgeInsets.all(20)});
  @override
  Widget build(BuildContext context) {
    final cs = colors ?? const [C.leaf900, C.leaf600];
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: cs)),
        child: Stack(children: [
          Positioned(right: -40, top: -50, child: _blob(160, C.leaf300.withOpacity(.28))
              .animate(onPlay: (c) => c.repeat(reverse: true)).move(begin: Offset.zero, end: const Offset(-24, 18), duration: 5.seconds, curve: Curves.easeInOut)),
          Positioned(left: -30, bottom: -60, child: _blob(140, C.marigold.withOpacity(.2))
              .animate(onPlay: (c) => c.repeat(reverse: true)).move(begin: Offset.zero, end: const Offset(26, -14), duration: 6.seconds, curve: Curves.easeInOut)),
          child,
        ]),
      ),
    );
  }

  Widget _blob(double s, Color c) => Container(width: s, height: s, decoration: BoxDecoration(color: c, shape: BoxShape.circle));
}

// ---------------------------------------------------------------- stepper
class QtyStepper extends StatelessWidget {
  final int value; final ValueChanged<int> onChanged; final bool compact;
  const QtyStepper({super.key, required this.value, required this.onChanged, this.compact = false});
  @override
  Widget build(BuildContext context) {
    final s = compact ? 30.0 : 38.0;
    Widget b(IconData i, VoidCallback f) => Press(
          onTap: f,
          child: Container(width: s, height: s, decoration: BoxDecoration(color: C.leaf600, borderRadius: BorderRadius.circular(12)), child: Icon(i, color: Colors.white, size: 18)),
        );
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: C.leaf100, borderRadius: BorderRadius.circular(15)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        b(Icons.remove, () => onChanged(value - 1)),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          transitionBuilder: (c, a) => ScaleTransition(scale: a, child: FadeTransition(opacity: a, child: c)),
          child: SizedBox(key: ValueKey(value), width: compact ? 30 : 38, child: Center(child: Text('$value', style: body(14, w: FontWeight.w800, color: C.leaf800)))),
        ),
        b(Icons.add, () => onChanged(value + 1)),
      ]),
    );
  }
}

String ago(int ms) {
  final d = DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(ms));
  if (d.inMinutes < 1) return 'just now';
  if (d.inMinutes < 60) return '${d.inMinutes} min ago';
  if (d.inHours < 24) return '${d.inHours} h ago';
  return '${d.inDays} d ago';
}

String clock(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  return '$h:${d.minute.toString().padLeft(2, '0')} ${d.hour < 12 ? 'AM' : 'PM'}';
}
