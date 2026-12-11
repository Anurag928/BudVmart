import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../services/firebase_service.dart';
import '../../widgets/common.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});
  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  static const roles = [
    ('customer', 'Customer', Icons.shopping_bag_rounded),
    ('owner', 'Owner', Icons.storefront_rounded),
    ('staff', 'Staff', Icons.badge_rounded),
    ('delivery', 'Delivery', Icons.two_wheeler_rounded),
  ];
  String role = 'customer';
  final id = TextEditingController(), secret = TextEditingController(), name = TextEditingController();
  bool otpSent = false, busy = false;
  String? error;

  @override
  void dispose() { id.dispose(); secret.dispose(); name.dispose(); super.dispose(); }

  void pick(String r) => setState(() {
        role = r; error = null; otpSent = false; id.clear(); secret.clear();
      });

  Future<void> submit() async {
    final s = context.read<AppState>();
    setState(() { busy = true; error = null; });
    String? err;
    try {
      switch (role) {
        case 'customer':
          final phone = id.text.replaceAll(' ', '');
          if (phone.length != 10) { err = 'Enter a valid 10-digit mobile number'; break; }
          if (!otpSent) {
            if (FirebaseService.enabled) await FirebaseService.sendOtp(phone);
            setState(() => otpSent = true);
            if (mounted) toast(context, FirebaseService.enabled ? 'OTP sent via SMS' : 'OTP sent');
          } else {
            err = await s.signInCustomer(phone, secret.text, name: name.text);
          }
        case 'owner':
          err = await s.signInOwner(id.text, secret.text);
        case 'staff':
          err = await s.signInStaff(id.text, secret.text);
        default:
          err = await s.signInPartner(id.text.replaceAll(' ', ''), secret.text);
      }
    } catch (e) { err = e.toString(); }
    if (mounted) setState(() { busy = false; error = err; });
  }

  void _signUp() {
    final s = context.read<AppState>();
    final rider = role == 'delivery';
    final name = TextEditingController(), phone = TextEditingController(), pin = TextEditingController(), veh = TextEditingController();
    showSheet(context, rider ? 'Delivery partner sign-up' : 'Staff sign-up', (ctx) => Column(children: [
      Text('The owner must approve your request before you can use the app.', style: body(12.5, color: C.soft)),
      const SizedBox(height: 12),
      Field('Full name', ctrl: name, hint: 'Ravi Kumar'),
      Field('Mobile number', ctrl: phone, type: TextInputType.phone, maxLen: 10, prefix: '+91  ', hint: '98XXX XXXXX'),
      Field('Create a 4-digit PIN', ctrl: pin, type: TextInputType.number, maxLen: 4),
      if (rider) Field('Vehicle', ctrl: veh, hint: 'Bike · vehicle number'),
      GButton('Send request', icon: Icons.send_rounded, onTap: () async {
        final ph = phone.text.replaceAll(' ', '');
        if (name.text.trim().isEmpty || ph.length != 10 || pin.text.length != 4) {
          toast(ctx, 'Enter your name, 10-digit mobile and a 4-digit PIN', error: true);
          return;
        }
        String? err;
        String idMsg = '';
        if (rider) {
          err = await s.signUpPartner(name.text, ph, pin.text, veh.text);
        } else {
          final r = await s.signUpStaff(name.text, ph, pin.text);
          err = r.error;
          idMsg = r.id;
        }
        if (err != null) { toast(ctx, err, error: true); return; }
        Navigator.pop(ctx);
        if (idMsg.isNotEmpty && mounted) toast(context, 'Request sent. Your Employee ID is $idMsg');
      }),
    ]));
  }

  ({String title, String sub, String label, IconData icon, TextInputType type, String hint, String secretLabel, String cta, bool phone}) get cfg => switch (role) {
        'owner' => (title: 'Owner control', sub: 'Store, pricing, analytics & staff', label: 'Owner email', icon: Icons.admin_panel_settings_rounded, type: TextInputType.emailAddress, hint: 'you@example.com', secretLabel: 'Password', cta: 'Sign in as Owner', phone: false),
        'staff' => (title: 'Staff operations', sub: 'Assigned orders, stock & product updates', label: 'Employee ID', icon: Icons.badge_rounded, type: TextInputType.text, hint: 'BM-STF-0000', secretLabel: 'PIN', cta: 'Sign in as Staff', phone: false),
        'delivery' => (title: 'Delivery partner', sub: 'Routes, pickups & deliveries', label: 'Partner mobile', icon: Icons.two_wheeler_rounded, type: TextInputType.phone, hint: '98XXX XXXXX', secretLabel: 'Partner PIN', cta: 'Start delivery shift', phone: true),
        _ => (title: 'Welcome back', sub: 'Sign in with your mobile number to shop', label: 'Mobile number', icon: Icons.call_rounded, type: TextInputType.phone, hint: '98XXX XXXXX', secretLabel: '6-digit OTP', cta: otpSent ? 'Verify & continue' : 'Send OTP', phone: true),
      };

  @override
  Widget build(BuildContext context) {
    final c = cfg;
    final needsSecret = role != 'customer' || otpSent;
    return Scaffold(
      body: SingleChildScrollView(
        padding: EdgeInsets.zero,
        child: Column(children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(24, MediaQuery.of(context).padding.top + 34, 24, 64),
            decoration: BoxDecoration(
              image: DecorationImage(
                image: const AssetImage('assets/img/hero.jpg'), fit: BoxFit.cover,
                colorFilter: ColorFilter.mode(C.leaf950.withOpacity(.72), BlendMode.srcOver), // darken behind the text, not over it
              ),
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(44)),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                width: 62, height: 62,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [C.leaf300, C.leaf600]),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [BoxShadow(color: C.leaf400.withOpacity(.55), blurRadius: 30, spreadRadius: -4)],
                ),
                child: const Icon(Icons.eco_rounded, color: Colors.white, size: 32),
              )
                  .animate().scale(begin: const Offset(.4, .4), duration: 600.ms, curve: Curves.elasticOut).fadeIn(duration: 300.ms)
                  .then().animate(onPlay: (c) => c.repeat(reverse: true)).moveY(begin: 0, end: -6, duration: 2200.ms, curve: Curves.easeInOut),
              const SizedBox(height: 26),
              Text('Welcome to', style: body(14, w: FontWeight.w700, color: C.leaf200)).animate().fadeIn(delay: 200.ms).slideX(begin: -.1),
              Text('BudvMart', style: display(44, color: Colors.white)).animate().fadeIn(delay: 300.ms).slideX(begin: -.12, curve: Curves.easeOutCubic),
              const SizedBox(height: 8),
              Text('Picked this morning. Groceries, fruits,\nvegetables and flowers in one app.', style: body(14, color: Colors.white70))
                  .animate().fadeIn(delay: 450.ms),
              const SizedBox(height: 18),
              Row(children: [
                for (final (i, t) in const ['Farm fresh', 'Fast delivery', 'Local shop'].indexed)
                  Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(color: Colors.white.withOpacity(.14), borderRadius: BorderRadius.circular(99), border: Border.all(color: Colors.white24)),
                    child: Text(t, style: body(11.5, w: FontWeight.w700, color: Colors.white)),
                  ).animate().fadeIn(delay: (600 + i * 120).ms).slideY(begin: .5, curve: Curves.easeOutBack),
              ]),
            ]),
          ),
          Transform.translate(
            offset: const Offset(0, -30),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Column(children: [
                Panel(
                  padding: const EdgeInsets.all(20),
                  child: AnimatedSize(
                    duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      _roleBar(),
                      const SizedBox(height: 22),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        child: Column(key: ValueKey('$role$otpSent'), crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(c.title, style: display(26)),
                          const SizedBox(height: 4),
                          Text(c.sub, style: body(13, color: C.soft)),
                          const SizedBox(height: 20),
                          if (role == 'customer' && otpSent) Field('Your name (optional)', ctrl: name, hint: 'Priya'),
                          Field(c.label, ctrl: id, type: c.type, hint: c.hint, prefix: c.phone ? '+91  ' : null, obscure: false, icon: c.phone ? null : c.icon),
                          if (needsSecret)
                            Field(c.secretLabel, ctrl: secret, hint: role == 'customer' ? '6-digit code' : 'Enter ${c.secretLabel.toLowerCase()}',
                                icon: role == 'owner' ? Icons.lock_rounded : Icons.password_rounded,
                                type: role == 'owner' || role == 'customer' && !otpSent ? TextInputType.text : TextInputType.number,
                                obscure: role != 'customer'),
                        ]),
                      ),
                      if (error != null)
                        Container(
                          margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(12), width: double.infinity,
                          decoration: BoxDecoration(color: C.petal.withOpacity(.1), borderRadius: BorderRadius.circular(14)),
                          child: Text(error!, style: body(13, w: FontWeight.w700, color: C.petal)),
                        ).animate().shake(hz: 4, duration: 400.ms),
                      GButton(c.cta, onTap: submit, loading: busy, icon: Icons.arrow_forward_rounded),
                      if (role == 'staff' || role == 'delivery')
                        Center(child: TextButton(
                          onPressed: _signUp,
                          child: Text('New here? Request access', style: body(13.5, w: FontWeight.w800, color: C.leaf700)),
                        )),
                      if (role == 'customer' && FirebaseService.enabled && !otpSent) ...[
                        const SizedBox(height: 14),
                        Row(children: [
                          const Expanded(child: Divider()), Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Text('or', style: body(12, color: C.mute))), const Expanded(child: Divider()),
                        ]),
                        const SizedBox(height: 14),
                        SoftButton('Continue with Google', icon: Icons.account_circle_rounded, onTap: busy ? null : () async {
                          final s = context.read<AppState>();
                          setState(() { busy = true; error = null; });
                          final err = await s.signInGoogle();
                          if (mounted) setState(() { busy = false; error = err == 'Sign-in cancelled' ? null : err; });
                        }),
                      ],
                    ]),
                  ),
                ).animate().fadeIn(delay: 200.ms, duration: 500.ms).slideY(begin: .08),
                const SizedBox(height: 16),
                const SizedBox(height: 24),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.verified_user_rounded, size: 14, color: C.mute), const SizedBox(width: 6),
                  Text('Role-verified access · BudvMart', style: body(12, color: C.mute)),
                ]),
                const SizedBox(height: 20),
              ]),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _roleBar() {
    final idx = roles.indexWhere((r) => r.$1 == role).clamp(0, roles.length - 1);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: C.leaf50, borderRadius: BorderRadius.circular(18), border: Border.all(color: C.leaf900.withOpacity(.05))),
      child: LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth / roles.length;
        return SizedBox(
          height: 58,
          child: Stack(children: [
            AnimatedPositioned(
              duration: const Duration(milliseconds: 380), curve: Curves.easeOutBack,
              left: idx * w, width: w, top: 0, bottom: 0,
              child: Container(
                decoration: BoxDecoration(
                  gradient: C.brand, borderRadius: BorderRadius.circular(14),
                  boxShadow: [BoxShadow(color: C.leaf600.withOpacity(.4), blurRadius: 16, offset: const Offset(0, 6), spreadRadius: -4)],
                ),
              ),
            ),
            Row(children: [
              for (final r in roles)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => pick(r.$1),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      AnimatedScale(scale: role == r.$1 ? 1.12 : 1, duration: const Duration(milliseconds: 260), child: Icon(r.$3, size: 20, color: role == r.$1 ? Colors.white : C.soft)),
                      const SizedBox(height: 3),
                      Text(r.$2, style: body(11, w: FontWeight.w800, color: role == r.$1 ? Colors.white : C.soft)),
                    ]),
                  ),
                ),
            ]),
          ]),
        );
      }),
    );
  }
}
