import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../config.dart';
import '../l10n.dart';
import '../main.dart';
import '../widgets/common.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          GreenHeader(title: tr('tab_settings', lg), subtitle: tr('tagline', lg)),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr('language', lg), style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: 'ur',
                      label: Text('اردو', style: TextStyle(fontFamily: 'Nastaliq')),
                    ),
                    ButtonSegment(
                      value: 'en',
                      label: Text('English', style: TextStyle(fontFamily: 'Inter')),
                    ),
                  ],
                  selected: {lg},
                  onSelectionChanged: (s) => appState.setLang(s.first),
                ),
                const SizedBox(height: 20),
                Text(tr('dark_mode', lg), style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                SegmentedButton<ThemeMode>(
                  segments: [
                    ButtonSegment(value: ThemeMode.system, label: Text(tr('theme_system', lg))),
                    ButtonSegment(value: ThemeMode.light, label: Text(tr('theme_light', lg))),
                    ButtonSegment(value: ThemeMode.dark, label: Text(tr('theme_dark', lg))),
                  ],
                  selected: {appState.themeMode},
                  onSelectionChanged: (s) => appState.setTheme(s.first),
                ),
                const SizedBox(height: 20),
                Card(
                  child: ListTile(leading: const Icon(Icons.widgets_outlined), title: Text(tr('widget_help', lg))),
                ),
                const SizedBox(height: 10),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.share_outlined),
                    title: Text(tr('share_app', lg)),
                    onTap: () => SharePlus.instance.share(ShareParams(text: '${tr('app_name', lg)}: ${tr('tagline', lg)}\n$downloadLink')),
                  ),
                ),
                const SizedBox(height: 10),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.info_outline),
                    title: Text(tr('about', lg)),
                    subtitle: Text(tr('about_text', lg)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
