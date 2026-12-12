import 'dart:io';
import 'dart:math';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../core/theme.dart';
import '../models/models.dart';

// ---------------------------------------------------------------- navigation
Route<T> fadeSlide<T>(Widget page) => PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 420),
      reverseTransitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, a, b, child) {
        final c = CurvedAnimation(parent: a, curve: Curves.easeOutQuart, reverseCurve: Curves.easeInCubic);
        final out = CurvedAnimation(parent: b, curve: Curves.easeOutCubic);
        // new page glides in from the right; the page underneath drifts back slightly
        return SlideTransition(
          position: Tween(begin: Offset.zero, end: const Offset(-0.06, 0)).animate(out),
          child: FadeTransition(
            opacity: Tween(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: a, curve: const Interval(0, .6, curve: Curves.easeOut))),
            child: SlideTransition(
              position: Tween(begin: const Offset(0.12, 0), end: Offset.zero).animate(c),
              child: ScaleTransition(scale: Tween(begin: .985, end: 1.0).animate(c), child: child),
            ),
          ),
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
        onTap: widget.onTap == null ? null : () { HapticFeedback.selectionClick(); widget.onTap!(); },
        child: AnimatedScale(scale: down ? widget.scale : 1, duration: const Duration(milliseconds: 120), curve: Curves.easeOutBack, child: widget.child),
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
  final bool obscure; final int lines; final ValueChanged<String>? onChanged; final int? maxLen; final IconData? icon;
  const Field(this.label, {super.key, this.ctrl, this.hint, this.prefix, this.type, this.obscure = false, this.lines = 1, this.onChanged, this.maxLen, this.icon});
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
            decoration: InputDecoration(hintText: hint, prefixText: prefix, counterText: '', prefixStyle: body(14.5, w: FontWeight.w700),
                prefixIcon: icon == null ? null : Icon(icon, size: 20, color: C.leaf600)),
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
  final String emoji, title, hint, image; final Widget? action;
  const EmptyState(this.emoji, this.title, {super.key, this.hint = '', this.action, this.image = ''});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (image.isNotEmpty)
              ClipRRect(borderRadius: BorderRadius.circular(28), child: SizedBox(width: 150, height: 120, child: AppImage(image)))
                  .animate().fadeIn(duration: 500.ms).scale(begin: const Offset(.92, .92), curve: Curves.easeOutBack)
            else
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

// ---------------------------------------------------------------- photos
/// Shows a photo from the app bundle (assets/...), the web (http...) or the phone (file path).
class AppImage extends StatelessWidget {
  final String src; final BoxFit fit; final Widget? fallback;
  const AppImage(this.src, {super.key, this.fit = BoxFit.cover, this.fallback});

  /// Asks Cloudinary for a photo no bigger than [w] pixels, in the best format for the phone.
  static String sized(String url, int w) {
    if (!url.contains('res.cloudinary.com') || !url.contains('/upload/') || url.contains('/upload/w_')) return url;
    return url.replaceFirst('/upload/', '/upload/w_$w,c_limit,q_auto,f_auto/');
  }

  @override
  Widget build(BuildContext context) {
    final fb = fallback ?? const ColoredBox(color: C.leaf100);
    if (src.isEmpty) return fb;
    return LayoutBuilder(builder: (context, box) {
      // Decode the photo at the size it is shown, not its full size: far less work while scrolling.
      final dpr = MediaQuery.devicePixelRatioOf(context);
      final w = box.maxWidth.isFinite ? box.maxWidth : MediaQuery.sizeOf(context).width;
      final px = (w * dpr).clamp(64, 1400).round();
      Widget err(BuildContext _, Object __, StackTrace? ___) => fb;
      Widget fade(BuildContext _, Widget child, int? frame, bool sync) => sync
          ? child
          : AnimatedOpacity(opacity: frame == null ? 0 : 1, duration: const Duration(milliseconds: 300), curve: Curves.easeOut, child: child);
      if (src.startsWith('http')) {
        return CachedNetworkImage(
          imageUrl: sized(src, (px / 100).ceil() * 100), fit: fit, width: double.infinity, height: double.infinity,
          memCacheWidth: px, fadeInDuration: const Duration(milliseconds: 280), fadeOutDuration: Duration.zero,
          placeholder: (_, __) => const ShimmerBox(), errorWidget: (_, __, ___) => fb,
        );
      }
      final provider = ResizeImage.resizeIfNeeded(px, null,
          src.startsWith('assets/') ? AssetImage(src) as ImageProvider : FileImage(File(src)));
      return Image(image: provider, fit: fit, width: double.infinity, height: double.infinity,
          frameBuilder: fade, errorBuilder: err, gaplessPlayback: true, filterQuality: FilterQuality.medium);
    });
  }
}

/// Soft moving shine shown while a photo is still downloading.
class ShimmerBox extends StatelessWidget {
  const ShimmerBox({super.key});
  @override
  Widget build(BuildContext context) => const ColoredBox(color: C.leaf50, child: SizedBox.expand())
      .animate(onPlay: (c) => c.repeat())
      .shimmer(duration: 1200.ms, color: Colors.white.withOpacity(.7));
}

/// Photo with a soft dark gradient at the bottom so white text stays readable on top of it.
class Scrim extends StatelessWidget {
  final double strength;
  const Scrim({super.key, this.strength = .55});
  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [Colors.transparent, C.leaf950.withOpacity(strength)], stops: const [.35, 1])),
        child: const SizedBox.expand(),
      );
}

/// Square thumbnail of a photo (used in lists).
class PhotoThumb extends StatelessWidget {
  final String src; final double size, radius; final String emoji;
  const PhotoThumb(this.src, {super.key, this.size = 44, this.radius = 12, this.emoji = ''});
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: SizedBox(width: size, height: size, child: AppImage(src, fallback: Container(color: C.leaf100, alignment: Alignment.center, child: Text(emoji, style: TextStyle(fontSize: size * .5))))),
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
    final img = product.image;
    final hasImg = img != null && img.isNotEmpty;
    final box = Container(
      width: size, height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: g),
      ),
      clipBehavior: Clip.antiAlias,
      child: hasImg
          ? AppImage(img, fallback: _emoji())
          : Stack(fit: StackFit.expand, children: [
              Positioned(right: -18, top: -18, child: Container(width: 70, height: 70, decoration: BoxDecoration(color: Colors.white.withOpacity(.35), shape: BoxShape.circle))),
              _emoji(),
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
  /// Only the first few items animate, and each one only the first time it is built, so lists stay fast while scrolling.
  Widget rise([int i = 0]) {
    if (i > 7) return this;
    return animate(delay: (45 * i).ms).fadeIn(duration: 380.ms, curve: Curves.easeOut).slideY(begin: .08, end: 0, duration: 420.ms, curve: Curves.easeOutQuart);
  }
}

// ---------------------------------------------------------------- confetti
/// Paper pieces fall once, land on the bottom edge and stay there. The controller stops at the end,
/// so nothing keeps animating (or repainting) afterwards.
class Confetti extends StatefulWidget {
  const Confetti({super.key});
  @override
  State<Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<Confetti> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(milliseconds: 3200))..forward();
  final r = Random(3);
  // x, start delay, phase, fall speed, colour, rest-spot jitter, rest angle
  late final List<List<double>> bits = List.generate(64, (i) => <double>[
        r.nextDouble(), r.nextDouble() * .35, r.nextDouble() * 2 * pi, .85 + r.nextDouble() * .15, r.nextInt(5).toDouble(), r.nextDouble(), r.nextDouble() * pi,
      ]);
  @override
  void dispose() { c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: c,
            builder: (_, __) => CustomPaint(size: Size.infinite, painter: _ConfettiPainter(c.value, bits)),
          ),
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
      final fall = Curves.easeIn.transform((p / b[3]).clamp(0.0, 1.0));
      final landed = fall >= 1;
      final restY = s.height - 8 - b[5] * 26;       // lands in a thin pile along the bottom
      final x = b[0] * s.width + (landed ? 0 : sin(fall * 6 + b[2]) * 22 * (1 - fall));
      final y = -20 + fall * (restY + 20);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(landed ? b[6] : fall * 8 + b[2]);
      final paint = Paint()..color = colors[b[4].toInt()];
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


/// A staff / rider sign-up request the owner can approve, reject or remove.
class ApprovalCard extends StatelessWidget {
  final String title, subtitle, role, status;
  final VoidCallback onApprove, onReject;
  final Future<void> Function() onRemove;
  const ApprovalCard({super.key, required this.title, required this.subtitle, required this.role, required this.status,
      required this.onApprove, required this.onReject, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final pending = status == 'pending';
    return Panel(
      color: pending ? C.marigold.withOpacity(.14) : Colors.white,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          CircleAvatar(backgroundColor: C.leaf100, child: Text(title.isEmpty ? '?' : title[0], style: body(16, w: FontWeight.w900, color: C.leaf800))),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: body(15, w: FontWeight.w800)),
            Text(subtitle, style: body(12, color: C.soft)),
          ])),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(color: (pending ? C.marigold : C.petal).withOpacity(.2), borderRadius: BorderRadius.circular(20)),
            child: Text(pending ? 'Waiting' : 'Rejected', style: body(11, w: FontWeight.w800, color: pending ? const Color(0xFF8A5A00) : C.petal)),
          ),
        ]),
        const SizedBox(height: 10),
        Text('$role request', style: body(12, color: C.mute)),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: SoftButton('Approve', icon: Icons.check_rounded, onTap: onApprove)),
          const SizedBox(width: 10),
          if (pending) Expanded(child: SoftButton('Reject', icon: Icons.close_rounded, onTap: onReject))
          else Expanded(child: SoftButton('Remove', icon: Icons.delete_outline_rounded, onTap: onRemove)),
        ]),
      ]),
    );
  }
}
