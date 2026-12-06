import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart' show MobileAds;
import 'package:material_ui/material_ui.dart';

import 'background.dart';
import 'l10n.dart';
import 'screens/alerts_screen.dart';
import 'screens/language_screen.dart';
import 'screens/mandi_screen.dart';
import 'screens/rates_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/tools_screen.dart';
import 'state.dart';
import 'theme.dart';
import 'widgets/ad_banner.dart';

final appState = AppState();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb) {
    MobileAds.instance.initialize();
    initBackground();
  }
  await appState.init();
  runApp(const RateWalaApp());
}

class RateWalaApp extends StatelessWidget {
  const RateWalaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final lang = appState.lang ?? 'en';
        return MaterialApp(
          title: 'Rate Wala',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(Brightness.light, lang),
          darkTheme: buildTheme(Brightness.dark, lang),
          themeMode: appState.themeMode,
          builder: (context, child) => Directionality(
            textDirection: lang == 'ur' ? TextDirection.rtl : TextDirection.ltr,
            child: child!,
          ),
          home: appState.lang == null ? const LanguageScreen() : const HomeShell(),
        );
      },
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    final l = appState.lang ?? 'en';
    final pages = const [RatesScreen(), MandiScreen(), ToolsScreen(), AlertsScreen(), SettingsScreen()];
    return Scaffold(
      body: SafeArea(bottom: false, child: IndexedStack(index: tab, children: pages)),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const AdBanner(),
          NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: (i) => setState(() => tab = i),
            destinations: [
              NavigationDestination(icon: const Icon(Icons.trending_up), label: tr('tab_rates', l)),
              NavigationDestination(icon: const Icon(Icons.storefront_outlined), label: tr('tab_mandi', l)),
              NavigationDestination(icon: const Icon(Icons.calculate_outlined), label: tr('tab_tools', l)),
              NavigationDestination(icon: const Icon(Icons.notifications_none), label: tr('tab_alerts', l)),
              NavigationDestination(icon: const Icon(Icons.settings_outlined), label: tr('tab_settings', l)),
            ],
          ),
        ],
      ),
    );
  }
}
