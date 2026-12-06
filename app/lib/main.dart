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
          builder: (context, child) => Directionality(textDirection: lang == 'ur' ? TextDirection.rtl : TextDirection.ltr, child: child!),
          home: appState.lang == null ? const LanguageScreen() : const HomeShell(),
        );
      },
    );
  }
}

/// Which bottom tab is showing. Other screens can switch tabs through it.
final currentTab = ValueNotifier<int>(0);

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final pager = PageController();

  @override
  void initState() {
    super.initState();
    currentTab.addListener(_onTab);
  }

  @override
  void dispose() {
    currentTab.removeListener(_onTab);
    pager.dispose();
    super.dispose();
  }

  void _onTab() {
    final target = currentTab.value;
    if (!pager.hasClients || pager.page?.round() == target) return;
    final far = ((pager.page ?? 0) - target).abs() > 1;
    if (far) {
      pager.jumpToPage(target);
    } else {
      pager.animateToPage(target, duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = appState.lang ?? 'en';
    const pages = [RatesScreen(), MandiScreen(), ToolsScreen(), AlertsScreen(), SettingsScreen()];
    return Scaffold(
      body: PageView(
        controller: pager,
        onPageChanged: (i) => currentTab.value = i,
        children: [for (final p in pages) _KeepAlive(child: p)],
      ),
      bottomNavigationBar: ValueListenableBuilder<int>(
        valueListenable: currentTab,
        builder: (context, tab, _) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AdBanner(),
            DecoratedBox(
              decoration: BoxDecoration(boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 16)]),
              child: NavigationBar(
                selectedIndex: tab,
                animationDuration: const Duration(milliseconds: 450),
                onDestinationSelected: (i) => currentTab.value = i,
                destinations: [
                  NavigationDestination(
                    icon: const Icon(Icons.home_outlined),
                    selectedIcon: const Icon(Icons.home_rounded),
                    label: tr('tab_rates', l),
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.shopping_basket_outlined),
                    selectedIcon: const Icon(Icons.shopping_basket),
                    label: tr('tab_mandi', l),
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.calculate_outlined),
                    selectedIcon: const Icon(Icons.calculate),
                    label: tr('tab_tools', l),
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.notifications_none_rounded),
                    selectedIcon: const Icon(Icons.notifications_rounded),
                    label: tr('tab_alerts', l),
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.person_outline_rounded),
                    selectedIcon: const Icon(Icons.person_rounded),
                    label: tr('tab_settings', l),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KeepAlive extends StatefulWidget {
  final Widget child;
  const _KeepAlive({required this.child});
  @override
  State<_KeepAlive> createState() => _KeepAliveState();
}

class _KeepAliveState extends State<_KeepAlive> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
