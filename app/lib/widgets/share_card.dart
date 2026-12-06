import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../config.dart';
import '../format.dart';
import '../l10n.dart';
import '../theme.dart';
import 'common.dart';

class ShareLine {
  final String label;
  final String value;
  const ShareLine(this.label, this.value);
}

/// Opens a preview of the share picture, then shares it (WhatsApp etc.).
Future<void> showShareCard(BuildContext context, {required String title, required List<ShareLine> lines, DateTime? time}) {
  final key = GlobalKey();
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RepaintBoundary(
              key: key,
              child: ShareCardView(title: title, lines: lines, time: time ?? DateTime.now()),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFF25D366), padding: const EdgeInsets.all(14)),
                icon: const Icon(Icons.share),
                label: Text(tr('share_on_whatsapp', lg), style: const TextStyle(fontSize: 16)),
                onPressed: () async {
                  final text = _shareText(title, lines);
                  await _share(key, text);
                  if (ctx.mounted) Navigator.pop(ctx);
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

String _shareText(String title, List<ShareLine> lines) =>
    '$title\n${lines.map((l) => '${l.label}: ${l.value}').join('\n')}\n\n${tr('download_app', lg)}: $downloadLink';

Future<void> _share(GlobalKey key, String text) async {
  if (kIsWeb) {
    await SharePlus.instance.share(ShareParams(text: text));
    return;
  }
  try {
    final boundary = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 3);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/ratewala_${DateTime.now().millisecondsSinceEpoch}.png');
    await file.writeAsBytes(bytes!.buffer.asUint8List());
    await SharePlus.instance.share(
      ShareParams(
        text: text,
        files: [XFile(file.path, mimeType: 'image/png')],
      ),
    );
  } catch (_) {
    await SharePlus.instance.share(ShareParams(text: text));
  }
}

/// The picture people send on WhatsApp. Carries app name + download link.
class ShareCardView extends StatelessWidget {
  final String title;
  final List<ShareLine> lines;
  final DateTime time;
  const ShareCardView({super.key, required this.title, required this.lines, required this.time});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 360,
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF0B4F3A), brandGreen], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(18),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: brandGold, borderRadius: BorderRadius.circular(8)),
                child: Text(
                  tr('app_name', lg),
                  style: const TextStyle(color: Color(0xFF1B1B1B), fontWeight: FontWeight.w800, fontSize: 15),
                ),
              ),
              const Spacer(),
              Text(
                timeOfDay(time),
                style: const TextStyle(fontFamily: numberFont, color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          for (final l in lines)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Expanded(
                    child: Text(l.label, style: const TextStyle(color: Colors.white70, fontSize: 15)),
                  ),
                  Text(
                    l.value,
                    style: const TextStyle(fontFamily: numberFont, color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
            child: Text(
              '${tr('download_app', lg)}  ·  ${downloadLink.replaceFirst('https://', '')}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }
}
