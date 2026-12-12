import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../models/models.dart';
import '../../services/firebase_service.dart';
import '../../services/location_service.dart';
import '../../widgets/common.dart';

/// Shown once, right after a brand-new customer signs up: asks for their name and reads their
/// location from the phone so the delivery address and fee are filled in automatically.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  late final AppState s = context.read<AppState>();
  late final name = TextEditingController(text: s.customerName == 'Guest' ? '' : s.customerName);
  final line1 = TextEditingController(), area = TextEditingController(), pin = TextEditingController(), phone = TextEditingController();
  late final bool needsPhone = (s.session?.phone ?? '').isEmpty;
  double? lat, lng;
  double km = 3;
  bool locating = false;
  String? note;
  int step = 0; // 0 welcome · 1 name and mobile · 2 location and address

  void toAddress() {
    if (name.text.trim().isEmpty) { toast(context, 'Please tell us your name', error: true); return; }
    if (needsPhone && phone.text.replaceAll(' ', '').length != 10) { toast(context, 'Enter your 10-digit mobile number so riders can call you', error: true); return; }
    FocusScope.of(context).unfocus();
    setState(() => step = 2);
  }

  Future<void> detect() async {
    setState(() { locating = true; note = null; });
    final err = await LocationService.ensure();
    if (err != null) {
      if (mounted) setState(() { locating = false; note = err; });
      return;
    }
    final p = await LocationService.current();
    if (!mounted) return;
    if (p == null) {
      setState(() { locating = false; note = 'Could not read your location. Try again, or type the address below.'; });
      return;
    }
    final f = await LocationService.lookup(p.latitude, p.longitude);
    final street = f.street, locality = f.area, code = f.pin;
    if (!mounted) return;
    setState(() {
      locating = false;
      lat = p.latitude; lng = p.longitude;
      if (street.isNotEmpty) line1.text = street;
      if (locality.isNotEmpty) area.text = locality;
      if (code.isNotEmpty) pin.text = code;
      final st = s.settings;
      if (st.storeLat != null && st.storeLng != null) {
        km = (LocationService.km(st.storeLat!, st.storeLng!, p.latitude, p.longitude) * 1.3).clamp(0.5, 20).toDouble();
      }
      note = street.isEmpty && locality.isEmpty ? 'Location saved, but the street name could not be found. Please type it below.' : 'Address filled from your location. Add your flat / house number.';
    });
  }

  void finish() {
    if (name.text.trim().isEmpty) { toast(context, 'Please tell us your name', error: true); return; }
    final ph = phone.text.replaceAll(' ', '');
    if (needsPhone) {
      if (ph.length != 10) { toast(context, 'Enter your 10-digit mobile number so riders can call you', error: true); return; }
      s.setContactPhone(ph);
    }
    s.setAddress(
      Address(label: 'Home', line1: line1.text.trim(), area: area.text.trim().isEmpty ? 'Your area' : area.text.trim(),
          pincode: pin.text.trim(), distanceKm: km, lat: lat, lng: lng),
      name: name.text,
    );
    s.completeOnboarding();
  }

  @override
  Widget build(BuildContext context) {
    final located = lat != null;
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(24, MediaQuery.of(context).padding.top + 28, 24, 52),
            decoration: BoxDecoration(
              image: DecorationImage(
                image: const AssetImage('assets/img/hero.jpg'), fit: BoxFit.cover,
                colorFilter: ColorFilter.mode(C.leaf950.withOpacity(.68), BlendMode.srcOver),
              ),
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(44)),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Welcome to BudvMart', style: display(34, color: Colors.white)).rise(0),
              const SizedBox(height: 6),
              Text(const ['Let\'s set up your account.', 'Step 1 of 2 · About you', 'Step 2 of 2 · Where to deliver'][step], style: body(14, color: Colors.white70)).rise(1),
            ]),
          ),
          Transform.translate(
            offset: const Offset(0, -28),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Panel(
                padding: const EdgeInsets.all(20),
                child: AnimatedSize(
                  duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic, alignment: Alignment.topCenter,
                  child: Column(key: ValueKey(step), crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (step == 0) ...[
                    Text('You are signed in', style: display(22)),
                    const SizedBox(height: 6),
                    Text(FirebaseService.email ?? 'Your mobile number is verified', style: body(13.5, color: C.soft)),
                    const SizedBox(height: 6),
                    Text('Next we will ask your name, mobile number and delivery address.', style: body(13, color: C.soft)),
                    const SizedBox(height: 18),
                    GButton('Continue', icon: Icons.arrow_forward_rounded, onTap: () => setState(() => step = 1)),
                    Center(child: TextButton(onPressed: () => s.signOut(), child: Text('Use a different account', style: body(13, w: FontWeight.w700, color: C.soft)))),
                  ],
                  if (step == 1) ...[
                    Text('Your details', style: display(22)),
                    const SizedBox(height: 14),
                    Field('Full name', ctrl: name, hint: 'Your name', icon: Icons.person_rounded),
                    if (needsPhone) Field('Mobile number', ctrl: phone, type: TextInputType.phone, prefix: '+91  ', maxLen: 10, hint: '98XXX XXXXX'),
                    const SizedBox(height: 6),
                    GButton('Continue', icon: Icons.arrow_forward_rounded, onTap: toAddress),
                    Center(child: TextButton(onPressed: () => setState(() => step = 0), child: Text('Back', style: body(13, w: FontWeight.w700, color: C.soft)))),
                  ],
                  if (step == 2) ...[
                  Text('Delivery location', style: display(22)),
                  const SizedBox(height: 4),
                  Text('Allow location so we can fill in your address and show your delivery fee. Riders also use it to find your door.',
                      style: body(12.5, color: C.soft)),
                  const SizedBox(height: 12),
                  Press(
                    onTap: locating ? null : detect,
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: located ? C.leaf100 : C.leaf50, borderRadius: BorderRadius.circular(18), border: Border.all(color: located ? C.leaf500 : C.leaf900.withOpacity(.08))),
                      child: Row(children: [
                        locating
                            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4))
                            : Icon(located ? Icons.check_circle_rounded : Icons.my_location_rounded, color: C.leaf600),
                        const SizedBox(width: 12),
                        Expanded(child: Text(located ? 'Location saved · tap to refresh' : 'Allow & detect my location', style: body(14, w: FontWeight.w800))),
                      ]),
                    ),
                  ),
                  if (note != null) Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(note!, style: body(12, color: located ? C.leaf700 : C.petal, w: FontWeight.w600)),
                  ),
                  const SizedBox(height: 16),
                  Field('House / flat / street', ctrl: line1, hint: '12, 4th Cross', lines: 2),
                  Row(children: [
                    Expanded(flex: 3, child: Field('Area', ctrl: area, hint: 'Indiranagar')),
                    const SizedBox(width: 10),
                    Expanded(flex: 2, child: Field('Pincode', ctrl: pin, type: TextInputType.number, maxLen: 6)),
                  ]),
                  const SizedBox(height: 6),
                  GButton('Start shopping', icon: Icons.arrow_forward_rounded, onTap: finish),
                  const SizedBox(height: 4),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    TextButton(onPressed: () => setState(() => step = 1), child: Text('Back', style: body(13, w: FontWeight.w700, color: C.soft))),
                    TextButton(onPressed: finish, child: Text('Skip location for now', style: body(12.5, w: FontWeight.w700, color: C.soft))),
                  ]),
                  ],
                  ]),
                ),
              ).rise(2),
            ),
          ),
        ]),
      ),
    );
  }
}
