import '../shared/privacy_policy.dart';
import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/lang.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../services/firebase_service.dart';
import '../../widgets/common.dart';
import '../../widgets/language_button.dart';
import 'role_sign_in.dart';

/// The first screen: customers sign in here. Staff, delivery partners and the owner use "Not a customer?".
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});
  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final phone = TextEditingController(), otp = TextEditingController(), name = TextEditingController();
  bool otpSent = false, busy = false;
  String? error;

  @override
  void dispose() { phone.dispose(); otp.dispose(); name.dispose(); super.dispose(); }

  Future<void> google() async {
    final s = context.read<AppState>();
    setState(() { busy = true; error = null; });
    final err = await s.signInGoogle();
    if (mounted) setState(() { busy = false; error = err == 'Sign-in cancelled' ? null : err; });
  }

  /// Demo mode only (no Firebase): mobile number + OTP.
  Future<void> phoneSignIn() async {
    final s = context.read<AppState>();
    final ph = phone.text.replaceAll(' ', '');
    if (ph.length != 10) { setState(() => error = 'Enter a valid 10-digit mobile number'); return; }
    setState(() { busy = true; error = null; });
    String? err;
    try {
      if (!otpSent) {
        if (FirebaseService.enabled) await FirebaseService.sendOtp(ph);
        otpSent = true;
        if (mounted) toast(context, 'OTP sent');
      } else {
        err = await s.signInCustomer(ph, otp.text, name: name.text);
      }
    } catch (e) { err = e.toString(); }
    if (mounted) setState(() { busy = false; error = err; });
  }

  void notACustomer() {
    showModalBottomSheet(
      context: context, backgroundColor: Colors.transparent, isScrollControlled: true,
      builder: (ctx) => Container(
        padding: EdgeInsets.fromLTRB(20, 12, 20, 24 + MediaQuery.of(ctx).padding.bottom),
        decoration: const BoxDecoration(color: C.cream, borderRadius: BorderRadius.vertical(top: Radius.circular(34))),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Center(child: Container(width: 42, height: 4, decoration: BoxDecoration(color: C.mute.withOpacity(.4), borderRadius: BorderRadius.circular(9)))),
          const SizedBox(height: 18),
          Text(tr('Not a customer?'), style: display(26)),
          const SizedBox(height: 4),
          Text('Choose how you work with BudvMart', style: body(13.5, color: C.soft)),
          const SizedBox(height: 18),
          for (final (i, r) in RoleLook.crew.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _roleTile(r, () {
                Navigator.pop(ctx);
                go(context, RoleSignInScreen(r.role));
              }).animate().fadeIn(delay: (80 * i).ms, duration: 350.ms).slideX(begin: .12, curve: Curves.easeOutQuart),
            ),
        ]),
      ),
    );
  }

  Widget _roleTile(RoleLook r, VoidCallback onTap) => Press(
        onTap: onTap, scale: .97,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(22),
            border: Border.all(color: r.colors.last.withOpacity(.18)), boxShadow: softShadow(.1),
          ),
          child: Row(children: [
            Container(
              width: 52, height: 52,
              decoration: BoxDecoration(gradient: LinearGradient(colors: r.colors, begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(16)),
              child: Icon(r.icon, color: Colors.white, size: 26),
            ),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(r.title, style: body(15.5, w: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(r.tagline, style: body(12.5, color: C.soft)),
            ])),
            Icon(Icons.arrow_forward_ios_rounded, size: 16, color: r.colors.last),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    context.watch<AppState>(); // rebuild when the language changes
    final mq = MediaQuery.of(context);
    final heroH = mq.size.height * .56;
    return Scaffold(
      backgroundColor: C.leaf950,
      body: Stack(children: [
        // ---------- photo hero with drifting produce
        SizedBox(
          height: heroH + 40, width: double.infinity,
          child: Stack(fit: StackFit.expand, children: [
            const AppImage('assets/img/hero.jpg').animate().scale(begin: const Offset(1.12, 1.12), end: const Offset(1, 1), duration: 2400.ms, curve: Curves.easeOutCubic),
            DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                colors: [C.leaf950.withOpacity(.55), C.leaf950.withOpacity(.35), C.leaf950.withOpacity(.95)], stops: const [0, .45, 1]))),
            for (final (i, f) in const [('🍅', .08, .30), ('🥭', .80, .22), ('🌹', .70, .48), ('🥬', .14, .56), ('🍋', .88, .62)].indexed)
              Positioned(
                left: mq.size.width * f.$2, top: heroH * f.$3,
                child: Text(f.$1, style: const TextStyle(fontSize: 30))
                    .animate().fadeIn(delay: (500 + i * 140).ms, duration: 600.ms).scale(begin: const Offset(.4, .4), curve: Curves.easeOutBack)
                    .then().animate(onPlay: (c) => c.repeat(reverse: true))
                    .moveY(begin: 0, end: i.isEven ? -10 : 10, duration: (2200 + i * 300).ms, curve: Curves.easeInOut)
                    .rotate(begin: 0, end: (i.isEven ? 1 : -1) * .02, duration: (2600 + i * 200).ms),
              ),
          ]),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [C.leaf300, C.leaf600]),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [BoxShadow(color: C.leaf400.withOpacity(.6), blurRadius: 24, spreadRadius: -4)],
                  ),
                  child: const Icon(Icons.eco_rounded, color: Colors.white, size: 24),
                ).animate().scale(begin: const Offset(.3, .3), duration: 700.ms, curve: Curves.elasticOut),
                const SizedBox(width: 10),
                Text('BudvMart', style: display(22, color: Colors.white)).animate().fadeIn(delay: 150.ms).slideX(begin: -.15),
                const Spacer(),
                const LanguageButton().animate().fadeIn(delay: 300.ms),
              ]),
              SizedBox(height: heroH * .30),
              Text(tr('Fresh from the\nmarket to your door'), style: display(34, color: Colors.white, w: FontWeight.w800))
                  .animate().fadeIn(delay: 250.ms, duration: 600.ms).slideY(begin: .25, curve: Curves.easeOutQuart),
              const SizedBox(height: 10),
              Text('Vegetables, fruits, flowers and groceries, picked this morning.', style: body(14, color: Colors.white70))
                  .animate().fadeIn(delay: 450.ms, duration: 600.ms),
            ]),
          ),
        ),
        // ---------- sign-in card
        Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(24, 26, 24, 16 + mq.padding.bottom),
            decoration: const BoxDecoration(color: C.cream, borderRadius: BorderRadius.vertical(top: Radius.circular(38))),
            child: SingleChildScrollView(
              child: AnimatedSize(
                duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic,
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tr('Welcome 👋'), style: display(26)),
                  const SizedBox(height: 4),
                  Text(FirebaseService.enabled ? 'Sign in with Google to start shopping' : 'Sign in with your mobile number to start shopping',
                      style: body(13.5, color: C.soft)),
                  const SizedBox(height: 20),
                  if (FirebaseService.enabled)
                    _GoogleButton(busy: busy, onTap: busy ? null : google)
                  else ...[
                    if (otpSent) Field('Your name (optional)', ctrl: name, hint: 'Your name', icon: Icons.person_rounded),
                    Field('Mobile number', ctrl: phone, type: TextInputType.phone, prefix: '+91  ', maxLen: 10, hint: '98XXX XXXXX'),
                    if (otpSent) Field('6-digit OTP', ctrl: otp, type: TextInputType.number, maxLen: 6, hint: '6-digit code', icon: Icons.password_rounded),
                    GButton(otpSent ? 'Verify & continue' : 'Send OTP', icon: Icons.arrow_forward_rounded, loading: busy, onTap: phoneSignIn),
                  ],
                  if (error != null)
                    Container(
                      margin: const EdgeInsets.only(top: 12), padding: const EdgeInsets.all(12), width: double.infinity,
                      decoration: BoxDecoration(color: C.petal.withOpacity(.1), borderRadius: BorderRadius.circular(14)),
                      child: Text(error!, style: body(13, w: FontWeight.w700, color: C.petal)),
                    ).animate().shake(hz: 4, duration: 400.ms),
                  const SizedBox(height: 14),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Icon(Icons.lock_rounded, size: 13, color: C.mute), const SizedBox(width: 5),
                    Text(tr('Secure sign-in · '), style: body(11.5, color: C.mute)),
                    GestureDetector(
                      onTap: () => go(context, const PrivacyPolicyScreen()),
                      child: Text(tr('Privacy policy'), style: body(11.5, w: FontWeight.w800, color: C.leaf700).copyWith(decoration: TextDecoration.underline)),
                    ),
                  ]),
                  const SizedBox(height: 10),
                  const Divider(height: 1),
                  const SizedBox(height: 6),
                  Center(
                    child: TextButton(
                      onPressed: notACustomer,
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text(tr('Not a customer?'), style: body(13.5, color: C.soft)),
                        const SizedBox(width: 6),
                        Text('Staff · Delivery · Owner', style: body(13.5, w: FontWeight.w800, color: C.leaf700)),
                        const SizedBox(width: 2),
                        const Icon(Icons.chevron_right_rounded, size: 18, color: C.leaf700),
                      ]),
                    ),
                  ),
                ]),
              ),
            ),
          ).animate().slideY(begin: .5, duration: 650.ms, curve: Curves.easeOutQuart).fadeIn(duration: 300.ms),
        ),
      ]),
    );
  }
}

/// White "Continue with Google" button with the four-colour G.
class _GoogleButton extends StatelessWidget {
  final bool busy; final VoidCallback? onTap;
  const _GoogleButton({required this.busy, this.onTap});
  @override
  Widget build(BuildContext context) => Press(
        onTap: onTap,
        child: Container(
          height: 58,
          decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(18),
            border: Border.all(color: C.leaf900.withOpacity(.1)), boxShadow: softShadow(.14),
          ),
          child: busy
              ? const Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4)))
              : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const SizedBox(width: 22, height: 22, child: CustomPaint(painter: _GPainter())),
                  const SizedBox(width: 12),
                  Text(tr('Continue with Google'), style: body(15.5, w: FontWeight.w800)),
                ]),
        ),
      ).animate(onPlay: (c) => c.repeat(period: 4.seconds)).shimmer(delay: 1500.ms, duration: 1100.ms, color: C.leaf100);
}

class _GPainter extends CustomPainter {
  const _GPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width * .2;
    final r = Rect.fromLTWH(w / 2, w / 2, size.width - w, size.height - w);
    Paint p(Color c) => Paint()..color = c..style = PaintingStyle.stroke..strokeWidth = w;
    canvas.drawArc(r, -pi / 4, -pi / 2 - pi / 4 + .1, false, p(const Color(0xFFEA4335))); // red, top
    canvas.drawArc(r, -pi - .1, -pi / 2 + .1, false, p(const Color(0xFFFBBC05))); // yellow, left
    canvas.drawArc(r, pi / 2 + .05, pi / 2 + .05, false, p(const Color(0xFF34A853))); // green, bottom
    canvas.drawArc(r, 0, pi / 2 + .05, false, p(const Color(0xFF4285F4))); // blue, right
    canvas.drawLine(Offset(size.width / 2, size.height / 2), Offset(size.width - w / 2, size.height / 2), p(const Color(0xFF4285F4))..strokeCap = StrokeCap.square);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
