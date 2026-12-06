import 'package:material_ui/material_ui.dart';

import '../data.dart';
import '../format.dart';
import '../l10n.dart';
import '../main.dart';
import '../theme.dart';

String get lg => appState.lang ?? 'en';

class SectionTitle extends StatelessWidget {
  final String text;
  final IconData icon;
  final Color? color;
  const SectionTitle(this.text, this.icon, {super.key, this.color});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
        child: Row(children: [
          Icon(icon, size: 22, color: color ?? Theme.of(context).colorScheme.primary),
          const SizedBox(width: 8),
          Text(text, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
        ]),
      );
}

/// Small green/red "+0.56% since yesterday" label.
class ChangeChip extends StatelessWidget {
  final double? pctChange;
  final bool showLabel;
  const ChangeChip(this.pctChange, {super.key, this.showLabel = false});
  @override
  Widget build(BuildContext context) {
    final c = pctChange;
    if (c == null || c.abs() < 0.005) return const SizedBox.shrink();
    final color = c > 0 ? upColor : downColor;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(c > 0 ? Icons.arrow_upward : Icons.arrow_downward, size: 14, color: color),
        Text(pct(c), style: numberStyle(context, size: 13, color: color)),
        if (showLabel) Text('  ${tr('today_change', lg)}', style: TextStyle(fontSize: 12, color: color)),
      ]),
    );
  }
}

/// "Source: Hamariweb · Updated 12 min ago"
/// Orange note shown on international prices while world markets are closed.
class MarketClosedNote extends StatelessWidget {
  const MarketClosedNote({super.key});
  @override
  Widget build(BuildContext context) => globalMarketClosed()
      ? Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(tr('market_closed', lg), style: TextStyle(fontSize: 11, color: Colors.orange.shade800)),
        )
      : const SizedBox.shrink();
}

class MetaLine extends StatelessWidget {
  final Rate? rate;
  const MetaLine(this.rate, {super.key});
  @override
  Widget build(BuildContext context) {
    final r = rate;
    if (r == null) return const SizedBox.shrink();
    final stale = DateTime.now().difference(r.t).inHours >= 24 && !r.src.contains('team');
    return Text(
      '${tr('source', lg)}: ${r.src}  ·  ${tr('updated', lg)} ${ago(r.t, lg)}',
      style: TextStyle(
        fontSize: 12,
        color: stale ? Colors.orange.shade800 : Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}

/// "International price in Rs 4,21,500 · Local premium +2.0%"
class PremiumRow extends StatelessWidget {
  final double? local;
  final double? intl;
  final String unitLabel;
  const PremiumRow({super.key, required this.local, required this.intl, required this.unitLabel});
  @override
  Widget build(BuildContext context) {
    if (intl == null) return const SizedBox.shrink();
    final prem = Prices.premium(local, intl);
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: cs.primary.withValues(alpha: 0.07), borderRadius: BorderRadius.circular(10)),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${tr('intl_in_pkr', lg)} ($unitLabel)', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
            Text(money(intl!, lg), style: numberStyle(context, size: 15)),
          ]),
        ),
        if (prem != null)
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(tr('local_premium', lg), style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
            Text(pct(prem), style: numberStyle(context, size: 15, color: prem >= 0 ? brandGold : cs.primary)),
          ]),
      ]),
    );
  }
}

class Banner2 extends StatelessWidget {
  final String text;
  final Color color;
  final IconData icon;
  const Banner2(this.text, {super.key, required this.color, required this.icon});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(10)),
        child: Row(children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: TextStyle(fontSize: 13, color: color, fontWeight: FontWeight.w600))),
        ]),
      );
}
