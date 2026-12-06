import 'package:material_ui/material_ui.dart';

import '../main.dart';
import '../theme.dart';

/// First launch: pick Urdu or English.
class LanguageScreen extends StatelessWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Widget choice(String code, String label, String sub, String font) => Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 18),
            side: const BorderSide(color: brandGold, width: 1.5),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            backgroundColor: Colors.white.withValues(alpha: 0.06),
          ),
          onPressed: () => appState.setLang(code),
          child: Column(
            children: [
              Text(
                label,
                style: TextStyle(fontFamily: font, fontSize: 26, color: Colors.white, height: 1.6),
              ),
              Text(sub, style: const TextStyle(fontSize: 13, color: Colors.white70)),
            ],
          ),
        ),
      ),
    );

    return Scaffold(
      backgroundColor: brandGreen,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            children: [
              const Spacer(),
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(color: brandGold, borderRadius: BorderRadius.circular(24)),
                alignment: Alignment.center,
                child: const Text(
                  'Rs',
                  style: TextStyle(fontFamily: numberFont, fontSize: 36, fontWeight: FontWeight.w800, color: Color(0xFF0B4F3A)),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Rate Wala',
                style: TextStyle(fontFamily: 'Inter', fontSize: 32, fontWeight: FontWeight.w800, color: Colors.white),
              ),
              const Text(
                'ریٹ والا',
                style: TextStyle(fontFamily: 'Nastaliq', fontSize: 26, color: brandGold, height: 1.8),
              ),
              const Spacer(),
              const Text(
                'اپنی زبان منتخب کریں  ·  Choose your language',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, fontFamily: 'Nastaliq', fontSize: 15, height: 1.8),
              ),
              const SizedBox(height: 16),
              choice('ur', 'اردو', 'Urdu', 'Nastaliq'),
              choice('en', 'English', 'انگریزی', 'Inter'),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
