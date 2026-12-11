import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

class C {
  static const cream = Color(0xFFFBF8F1);
  static const cream100 = Color(0xFFF5F0E3);
  static const leaf50 = Color(0xFFEEFBF1);
  static const leaf100 = Color(0xFFD5F5DD);
  static const leaf200 = Color(0xFFA9EABC);
  static const leaf300 = Color(0xFF72D895);
  static const leaf400 = Color(0xFF3FC070);
  static const leaf500 = Color(0xFF1FA352);
  static const leaf600 = Color(0xFF15803D);
  static const leaf700 = Color(0xFF126636);
  static const leaf800 = Color(0xFF0F4F2D);
  static const leaf900 = Color(0xFF0A3320);
  static const leaf950 = Color(0xFF05180F);
  static const marigold = Color(0xFFFFBE3B);
  static const marigoldDeep = Color(0xFFF5A00A);
  static const petal = Color(0xFFF0476B);
  static const petalSoft = Color(0xFFFF7A93);
  static const ink = Color(0xFF10241A);
  static const soft = Color(0xFF4B6357);
  static const mute = Color(0xFF8A9C92);
  static const sky = Color(0xFF1F4E99);

  static const brand = LinearGradient(
    begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [leaf500, leaf700]);
  static const hero = LinearGradient(
    begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [leaf900, leaf600]);
}

TextStyle display(double size, {FontWeight w = FontWeight.w600, Color color = C.ink}) =>
    GoogleFonts.sora(fontSize: size, fontWeight: w == FontWeight.w600 ? FontWeight.w700 : w, color: color, height: 1.15, letterSpacing: -size * 0.025);

TextStyle body(double size, {FontWeight w = FontWeight.w500, Color color = C.ink}) =>
    GoogleFonts.manrope(fontSize: size, fontWeight: w, color: color, height: 1.4);

final _inr = NumberFormat.decimalPattern('en_IN');
String inr(num n) => '₹${_inr.format(n.round())}';
String qtyText(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

List<BoxShadow> softShadow([double a = .18]) => [
      BoxShadow(color: C.leaf800.withOpacity(a), blurRadius: 28, offset: const Offset(0, 12), spreadRadius: -10),
    ];

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: C.leaf600, primary: C.leaf600, surface: C.cream),
    scaffoldBackgroundColor: C.cream,
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: ZoomPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    }),
  );
  return base.copyWith(
    textTheme: GoogleFonts.manropeTextTheme(base.textTheme).apply(bodyColor: C.ink, displayColor: C.ink),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent, elevation: 0, scrolledUnderElevation: 0, centerTitle: false,
      titleTextStyle: display(22), foregroundColor: C.ink,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true, fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      hintStyle: body(14, color: C.mute),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: C.leaf900.withOpacity(.1))),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: C.leaf900.withOpacity(.1))),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: C.leaf500, width: 1.6)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white, elevation: 0, height: 68,
      indicatorColor: C.leaf100,
      labelTextStyle: WidgetStateProperty.resolveWith((s) =>
          body(11, w: FontWeight.w700, color: s.contains(WidgetState.selected) ? C.leaf700 : C.mute)),
      iconTheme: WidgetStateProperty.resolveWith((s) =>
          IconThemeData(color: s.contains(WidgetState.selected) ? C.leaf700 : C.mute)),
    ),
    snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: C.leaf800,
        contentTextStyle: body(13, w: FontWeight.w600, color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.all(Colors.white),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? C.leaf500 : C.mute.withOpacity(.5)),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
  );
}
