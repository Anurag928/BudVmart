import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../widgets/common.dart';

/// Colours, words and drawing for each crew sign-in page.
class RoleLook {
  final String role, title, tagline, sub, label, hint, secretLabel, cta;
  final IconData icon;
  final List<Color> colors;
  final TextInputType type;
  final bool phone, canRequest;
  const RoleLook({required this.role, required this.title, required this.tagline, required this.sub, required this.label, required this.hint,
      required this.secretLabel, required this.cta, required this.icon, required this.colors, required this.type, required this.phone, required this.canRequest});

  LinearGradient get gradient => LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors);

  static const delivery = RoleLook(
    role: 'delivery', title: 'Delivery partner', tagline: 'Pick up packed orders and deliver them',
    sub: 'Ride, deliver and earn on every drop', label: 'Mobile number', hint: '98XXX XXXXX', secretLabel: 'PIN',
    cta: 'Start my shift', icon: Icons.delivery_dining_rounded, colors: [Color(0xFFFFA62B), Color(0xFFE8590C)],
    type: TextInputType.phone, phone: true, canRequest: true,
  );
  static const staff = RoleLook(
    role: 'staff', title: 'Store staff', tagline: 'Pack orders and keep the shelves stocked',
    sub: 'Orders, packing and stock in one place', label: 'Employee ID', hint: 'BM-STF-0000', secretLabel: 'PIN',
    cta: 'Sign in to my shift', icon: Icons.inventory_2_rounded, colors: [Color(0xFF3B82F6), Color(0xFF1E3A8A)],
    type: TextInputType.text, phone: false, canRequest: true,
  );
  static const owner = RoleLook(
    role: 'owner', title: 'Owner', tagline: 'Run the store: orders, prices, team',
    sub: 'Your store at a glance', label: 'Owner email', hint: 'you@example.com', secretLabel: 'Password',
    cta: 'Open my store', icon: Icons.storefront_rounded, colors: [Color(0xFF1FA352), Color(0xFF05180F)],
    type: TextInputType.emailAddress, phone: false, canRequest: false,
  );
  static const crew = [delivery, staff, owner];
  static RoleLook of(String role) => crew.firstWhere((r) => r.role == role);
}

class RoleSignInScreen extends StatefulWidget {
  final String role;
  const RoleSignInScreen(this.role, {super.key});
  @override
  State<RoleSignInScreen> createState() => _RoleSignInScreenState();
}

class _RoleSignInScreenState extends State<RoleSignInScreen> {
  late final RoleLook look = RoleLook.of(widget.role);
  final id = TextEditingController(), secret = TextEditingController();
  bool busy = false;
  String? error;

  @override
  void dispose() { id.dispose(); secret.dispose(); super.dispose(); }

  Future<void> submit() async {
    final s = context.read<AppState>();
    FocusScope.of(context).unfocus();
    setState(() { busy = true; error = null; });
    String? err;
    try {
      err = switch (look.role) {
        'owner' => await s.signInOwner(id.text, secret.text),
        'staff' => await s.signInStaff(id.text, secret.text),
        _ => await s.signInPartner(id.text.replaceAll(' ', ''), secret.text),
      };
    } catch (e) { err = e.toString(); }
    if (!mounted) return;
    if (err == null) {
      // Signed in: the app's home switches to this role, so close this page.
      Navigator.of(context).popUntil((r) => r.isFirst);
      return;
    }
    setState(() { busy = false; error = err; });
  }

  void requestAccess() {
    final s = context.read<AppState>();
    final rider = look.role == 'delivery';
    final name = TextEditingController(), phone = TextEditingController(), pin = TextEditingController(), veh = TextEditingController();
    var sending = false;
    showSheet(context, rider ? 'Become a delivery partner' : 'Join the store team', (ctx) => StatefulBuilder(
      builder: (ctx, setSheet) => Column(children: [
        Container(
          padding: const EdgeInsets.all(12), margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(color: look.colors.first.withOpacity(.12), borderRadius: BorderRadius.circular(16)),
          child: Row(children: [
            Icon(Icons.verified_user_rounded, color: look.colors.last, size: 20), const SizedBox(width: 10),
            Expanded(child: Text('The owner approves every request. You can sign in once you are approved.', style: body(12.5, color: C.ink, w: FontWeight.w600))),
          ]),
        ),
        Field('Full name', ctrl: name, hint: 'Your name', icon: Icons.person_rounded),
        Field('Mobile number', ctrl: phone, type: TextInputType.phone, maxLen: 10, prefix: '+91  ', hint: '98XXX XXXXX'),
        Field('Create a 4-digit PIN', ctrl: pin, type: TextInputType.number, maxLen: 4, obscure: true, icon: Icons.password_rounded),
        if (rider) Field('Vehicle', ctrl: veh, hint: 'Bike · vehicle number', icon: Icons.two_wheeler_rounded),
        GButton('Send request', icon: Icons.send_rounded, gradient: look.gradient, loading: sending, onTap: () async {
          final ph = phone.text.replaceAll(' ', '');
          if (name.text.trim().isEmpty || ph.length != 10 || pin.text.length != 4) {
            toast(ctx, 'Enter your name, 10-digit mobile and a 4-digit PIN', error: true);
            return;
          }
          setSheet(() => sending = true);
          String? err;
          String newId = '';
          if (rider) {
            err = await s.signUpPartner(name.text, ph, pin.text, veh.text);
          } else {
            final r = await s.signUpStaff(name.text, ph, pin.text);
            err = r.error;
            newId = r.id;
          }
          if (err != null) { setSheet(() => sending = false); if (ctx.mounted) toast(ctx, err, error: true); return; }
          if (ctx.mounted) Navigator.pop(ctx);
          if (!mounted) return;
          Navigator.of(context).popUntil((r) => r.isFirst);
          if (newId.isNotEmpty) toast(context, 'Request sent. Your Employee ID is $newId');
        }),
      ]),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Scaffold(
      backgroundColor: C.cream,
      body: SingleChildScrollView(
        child: Column(children: [
          // ---------- themed header with the role's own drawing
          Container(
            height: 360 + top, width: double.infinity,
            decoration: BoxDecoration(gradient: look.gradient, borderRadius: const BorderRadius.vertical(bottom: Radius.circular(42))),
            clipBehavior: Clip.antiAlias,
            child: Stack(children: [
              Positioned.fill(child: RoleScene(look)),
              Positioned(
                left: 16, top: top + 10,
                child: Press(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: Colors.white.withOpacity(.18), shape: BoxShape.circle, border: Border.all(color: Colors.white24)),
                    child: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                  ),
                ),
              ),
              Positioned(
                left: 24, right: 24, bottom: 46,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: Colors.white.withOpacity(.18), borderRadius: BorderRadius.circular(99)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(look.icon, size: 14, color: Colors.white), const SizedBox(width: 6),
                      Text(look.role == 'owner' ? 'ADMIN' : look.title.toUpperCase(), style: body(11, w: FontWeight.w800, color: Colors.white)),
                    ]),
                  ).animate().fadeIn(delay: 200.ms).slideX(begin: -.2),
                  const SizedBox(height: 10),
                  Text(look.title, style: display(34, color: Colors.white, w: FontWeight.w800))
                      .animate().fadeIn(delay: 280.ms, duration: 500.ms).slideY(begin: .3, curve: Curves.easeOutQuart),
                  Text(look.sub, style: body(14, color: Colors.white.withOpacity(.85)))
                      .animate().fadeIn(delay: 420.ms, duration: 500.ms),
                ]),
              ),
            ]),
          ),
          // ---------- form
          Transform.translate(
            offset: const Offset(0, -26),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Panel(
                padding: const EdgeInsets.all(20),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Sign in', style: display(22)),
                  const SizedBox(height: 16),
                  Field(look.label, ctrl: id, type: look.type, hint: look.hint, prefix: look.phone ? '+91  ' : null,
                      maxLen: look.phone ? 10 : null, icon: look.phone ? null : (look.role == 'owner' ? Icons.mail_rounded : Icons.badge_rounded)),
                  Field(look.secretLabel, ctrl: secret, obscure: true, hint: 'Enter your ${look.secretLabel.toLowerCase()}',
                      type: look.role == 'owner' ? TextInputType.text : TextInputType.number, maxLen: look.role == 'owner' ? null : 4,
                      icon: Icons.lock_rounded),
                  if (error != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(12), width: double.infinity,
                      decoration: BoxDecoration(color: C.petal.withOpacity(.1), borderRadius: BorderRadius.circular(14)),
                      child: Text(error!, style: body(13, w: FontWeight.w700, color: C.petal)),
                    ).animate().shake(hz: 4, duration: 400.ms),
                  GButton(look.cta, icon: Icons.arrow_forward_rounded, gradient: look.gradient, loading: busy, onTap: submit),
                  if (look.canRequest) ...[
                    const SizedBox(height: 18),
                    Row(children: [
                      const Expanded(child: Divider()),
                      Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: Text('New here?', style: body(12, color: C.mute))),
                      const Expanded(child: Divider()),
                    ]),
                    const SizedBox(height: 12),
                    Press(
                      onTap: requestAccess,
                      child: Container(
                        height: 54, alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: look.colors.first.withOpacity(.1), borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: look.colors.first.withOpacity(.45), width: 1.4),
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.how_to_reg_rounded, color: look.colors.last, size: 20), const SizedBox(width: 8),
                          Text('Request access', style: body(14.5, w: FontWeight.w800, color: look.colors.last)),
                        ]),
                      ),
                    ),
                  ] else ...[
                    const SizedBox(height: 14),
                    Row(children: [
                      const Icon(Icons.shield_rounded, size: 15, color: C.mute), const SizedBox(width: 6),
                      Expanded(child: Text('Only the store owner can sign in here.', style: body(12, color: C.mute))),
                    ]),
                  ],
                ]),
              ).animate().fadeIn(delay: 150.ms, duration: 450.ms).slideY(begin: .12, curve: Curves.easeOutQuart),
            ),
          ),
        ]),
      ),
    );
  }
}

// ---------------------------------------------------------------- drawings
/// Animated picture for each role's sign-in header.
class RoleScene extends StatefulWidget {
  final RoleLook look;
  const RoleScene(this.look, {super.key});
  @override
  State<RoleScene> createState() => _RoleSceneState();
}

class _RoleSceneState extends State<RoleScene> with SingleTickerProviderStateMixin {
  late final AnimationController t = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat();
  @override
  void dispose() { t.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => switch (widget.look.role) {
        'delivery' => _delivery(),
        'staff' => _staff(),
        _ => _owner(),
      };

  // A scooter riding along a road through the city, with drop pins popping up.
  Widget _delivery() => Stack(children: [
        Positioned.fill(child: CustomPaint(painter: _RoadPainter(t))),
        Positioned(
          right: 40, top: 54,
          child: const Icon(Icons.location_on_rounded, size: 40, color: Colors.white)
              .animate(onPlay: (c) => c.repeat()).moveY(begin: 0, end: -10, duration: 700.ms, curve: Curves.easeOut).then().moveY(begin: -10, end: 0, duration: 700.ms, curve: Curves.bounceOut),
        ),
        Positioned(
          left: 0, right: 0, top: 70,
          child: Center(
            child: Stack(clipBehavior: Clip.none, children: [
              Positioned(left: -46, top: 34, child: Column(children: [
                for (final w in const [34.0, 24.0, 30.0])
                  Container(width: w, height: 3, margin: const EdgeInsets.only(bottom: 7), decoration: BoxDecoration(color: Colors.white54, borderRadius: BorderRadius.circular(3))),
              ]).animate(onPlay: (c) => c.repeat()).fadeOut(duration: 600.ms).moveX(begin: 0, end: -16, duration: 600.ms)),
              const Icon(Icons.delivery_dining_rounded, size: 96, color: Colors.white),
            ]).animate(onPlay: (c) => c.repeat(reverse: true)).moveY(begin: 0, end: -5, duration: 380.ms, curve: Curves.easeInOut),
          ),
        ),
      ]);

  // Boxes landing on shelves and a checklist ticking itself off.
  Widget _staff() => Stack(children: [
        Positioned.fill(child: CustomPaint(painter: _ShelfPainter())),
        for (final (i, x) in const [.24, .38, .52].indexed)
          Positioned(
            left: 0, right: 0, top: 78,
            child: FractionallySizedBox(
              alignment: Alignment(x * 2 - 1, 0), widthFactor: .14,
              child: Icon(i == 1 ? Icons.shopping_basket_rounded : Icons.inventory_2_rounded, size: 40, color: Colors.white)
                  .animate(onPlay: (c) => c.repeat(period: 3600.ms))
                  .moveY(delay: (i * 260).ms, begin: -70, end: 0, duration: 650.ms, curve: Curves.bounceOut)
                  .fadeIn(delay: (i * 260).ms, duration: 200.ms),
            ),
          ),
        Positioned(
          right: 26, top: 64,
          child: Container(
            width: 128, padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.white.withOpacity(.16), borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.white24)),
            child: Column(children: [
              for (var i = 0; i < 3; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(children: [
                    const Icon(Icons.check_circle_rounded, size: 18, color: Colors.white)
                        .animate(onPlay: (c) => c.repeat(period: 3600.ms)).scale(delay: (600 + i * 450).ms, begin: const Offset(0, 0), end: const Offset(1, 1), duration: 350.ms, curve: Curves.easeOutBack),
                    const SizedBox(width: 8),
                    Expanded(child: Container(height: 6, decoration: BoxDecoration(color: Colors.white38, borderRadius: BorderRadius.circular(6)))),
                  ]),
                ),
            ]),
          ).animate(onPlay: (c) => c.repeat(reverse: true)).rotate(begin: -.012, end: .012, duration: 2.seconds, curve: Curves.easeInOut),
        ),
      ]);

  // Sales bars growing with a rising trend line and a glowing store badge.
  Widget _owner() => Stack(children: [
        Positioned.fill(child: AnimatedBuilder(animation: t, builder: (_, __) => CustomPaint(painter: _ChartPainter(t.value)))),
        Positioned(
          right: 30, top: 60,
          child: Container(
            width: 74, height: 74,
            decoration: BoxDecoration(
              color: const Color(0xFFFFBE3B), shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: const Color(0xFFFFBE3B).withOpacity(.55), blurRadius: 30, spreadRadius: 2)],
            ),
            child: const Icon(Icons.storefront_rounded, size: 38, color: Color(0xFF05180F)),
          ).animate(onPlay: (c) => c.repeat(reverse: true)).scale(begin: const Offset(1, 1), end: const Offset(1.07, 1.07), duration: 1400.ms, curve: Curves.easeInOut),
        ),
        Positioned(
          right: 22, top: 48,
          child: const Icon(Icons.auto_awesome_rounded, size: 18, color: Colors.white)
              .animate(onPlay: (c) => c.repeat()).fadeIn(duration: 600.ms).then().fadeOut(duration: 900.ms),
        ),
      ]);
}

class _RoadPainter extends CustomPainter {
  final Animation<double> t;
  _RoadPainter(this.t) : super(repaint: t);
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    // sun
    canvas.drawCircle(Offset(w * .22, h * .2), 34, Paint()..color = Colors.white.withOpacity(.14));
    // skyline scrolls slowly
    final city = Paint()..color = Colors.white.withOpacity(.10);
    final shift = (t.value * 120) % 120;
    for (var x = -120.0 + -shift; x < w + 120; x += 60) {
      final bh = 40 + (x.abs() * 7 % 50);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, h * .45 - bh, 44, bh), const Radius.circular(4)), city);
    }
    // road with moving lane marks
    final roadTop = h * .45;
    canvas.drawRect(Rect.fromLTWH(0, roadTop, w, 34), Paint()..color = Colors.black.withOpacity(.16));
    final lane = Paint()..color = Colors.white.withOpacity(.75)..strokeWidth = 3..strokeCap = StrokeCap.round;
    final off = (t.value * 3 * 48) % 48;
    for (var x = -off; x < w; x += 48) {
      canvas.drawLine(Offset(x, roadTop + 17), Offset(x + 22, roadTop + 17), lane);
    }
  }

  @override
  bool shouldRepaint(covariant _RoadPainter old) => false;
}

class _ShelfPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = Colors.white.withOpacity(.22)..strokeWidth = 4..strokeCap = StrokeCap.round;
    for (final y in [.33, .5]) {
      canvas.drawLine(Offset(size.width * .06, size.height * y), Offset(size.width * .58, size.height * y), p);
    }
    final dots = Paint()..color = Colors.white.withOpacity(.08);
    for (var i = 0; i < 18; i++) {
      canvas.drawCircle(Offset((i * 73.0) % size.width, (i * 41.0) % (size.height * .4)), 3 + (i % 3).toDouble(), dots);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ChartPainter extends CustomPainter {
  final double v;
  _ChartPainter(this.v);
  static const _bars = [.35, .5, .42, .66, .58, .82];
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, base = size.height * .48;
    final grow = Curves.easeOutCubic.transform((v * 1.6).clamp(0, 1).toDouble());
    final bw = w * .07, gap = w * .045;
    final pts = <Offset>[];
    for (var i = 0; i < _bars.length; i++) {
      final x = w * .08 + i * (bw + gap);
      final bh = size.height * .3 * _bars[i] * grow;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, base - bh, bw, bh), const Radius.circular(6)),
        Paint()..color = Colors.white.withOpacity(i == _bars.length - 1 ? .5 : .22),
      );
      pts.add(Offset(x + bw / 2, base - bh - 14));
    }
    // trend line drawn on top, and a dot running along it
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final p in pts.skip(1)) { path.lineTo(p.dx, p.dy); }
    canvas.drawPath(path, Paint()..color = const Color(0xFFFFBE3B)..style = PaintingStyle.stroke..strokeWidth = 3..strokeJoin = StrokeJoin.round);
    final metric = path.computeMetrics().first;
    final pos = metric.getTangentForOffset(metric.length * ((v * 1.6 - .6).clamp(0, 1).toDouble()))?.position;
    if (pos != null) {
      canvas.drawCircle(pos, 9, Paint()..color = const Color(0xFFFFBE3B).withOpacity(.35));
      canvas.drawCircle(pos, 5, Paint()..color = Colors.white);
    }
    // faint grid
    final grid = Paint()..color = Colors.white.withOpacity(.07)..strokeWidth = 1;
    for (var k = 1; k <= 3; k++) {
      final y = base - size.height * .11 * k;
      canvas.drawLine(Offset(w * .05, y), Offset(w * .72, y), grid);
    }
    canvas.drawCircle(Offset(w * .9, size.height * .12), max(0, 30 * sin(v * pi)).toDouble(), Paint()..color = Colors.white.withOpacity(.05));
  }

  @override
  bool shouldRepaint(covariant _ChartPainter old) => old.v != v;
}
