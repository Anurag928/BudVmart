import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/lang.dart';
import '../core/theme.dart';
import '../data/app_state.dart';
import 'common.dart';

/// Opens a sheet to pick English, Hindi or Kannada.
Future<void> pickLanguage(BuildContext context) => showModalBottomSheet(
      context: context, backgroundColor: Colors.transparent,
      builder: (c) => Container(
        padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + MediaQuery.of(c).padding.bottom),
        decoration: const BoxDecoration(color: C.cream, borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Center(child: Container(width: 44, height: 5, decoration: BoxDecoration(color: C.leaf900.withOpacity(.15), borderRadius: BorderRadius.circular(9)))),
          const SizedBox(height: 14),
          Text('Language · भाषा · ಭಾಷೆ · భాష', style: display(22)),
          const SizedBox(height: 12),
          for (final e in Lang.names.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Panel(
                color: Lang.code == e.key ? C.leaf50 : Colors.white,
                onTap: () { c.read<AppState>().setLanguage(e.key); Navigator.pop(c); },
                child: Row(children: [
                  Expanded(child: Text(e.value, style: body(16, w: FontWeight.w800))),
                  if (Lang.code == e.key) const Icon(Icons.check_circle_rounded, color: C.leaf600),
                ]),
              ),
            ),
        ]),
      ),
    );

/// Small "English ▾" pill for the sign-in hero.
class LanguageButton extends StatelessWidget {
  const LanguageButton({super.key});
  @override
  Widget build(BuildContext context) {
    context.watch<AppState>();
    return Press(
      onTap: () => pickLanguage(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(color: Colors.white.withOpacity(.16), borderRadius: BorderRadius.circular(99), border: Border.all(color: Colors.white24)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.translate_rounded, color: Colors.white, size: 15), const SizedBox(width: 6),
          Text(Lang.names[Lang.code]!, style: body(12.5, w: FontWeight.w800, color: Colors.white)),
        ]),
      ),
    );
  }
}
