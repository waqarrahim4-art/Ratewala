import 'package:material_ui/material_ui.dart';

import '../data.dart';
import '../format.dart';
import '../l10n.dart';
import '../theme.dart';
import 'common.dart';

/// Big card for the main price of a section.
class HeroRateCard extends StatelessWidget {
  final String title;
  final double? value;
  final bool usd;
  final String unit;
  final double? change;
  final Rate? rate;
  final List<Widget> children;
  final VoidCallback? onTap;
  final VoidCallback? onShare;
  final Color accent;

  const HeroRateCard({
    super.key,
    required this.title,
    required this.value,
    required this.unit,
    this.usd = false,
    this.change,
    this.rate,
    this.children = const [],
    this.onTap,
    this.onShare,
    this.accent = brandGold,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Pressable(
      onTap: onTap,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Container(
          padding: const EdgeInsetsDirectional.fromSTEB(18, 14, 8, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    margin: const EdgeInsetsDirectional.only(end: 10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(9),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color.lerp(accent, Colors.white, 0.45)!, accent],
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: cs.onSurfaceVariant),
                    ),
                  ),
                  ChangeChip(change),
                  if (onShare != null)
                    IconButton(
                      tooltip: tr('share', lg),
                      icon: Icon(Icons.ios_share_rounded, size: 19, color: cs.onSurfaceVariant),
                      onPressed: onShare,
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.end,
                  spacing: 8,
                  children: [
                    value == null
                        ? Text('—', style: bigNumber(context))
                        : AnimatedNumber(
                            value!,
                            format: (v) => money(usd ? v : v.roundToDouble(), lg, usd: usd),
                            style: bigNumber(context),
                          ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(unit, style: TextStyle(fontSize: 14, color: cs.onSurfaceVariant)),
                    ),
                  ],
                ),
              ),
              ...children.map((c) => Padding(padding: const EdgeInsetsDirectional.only(end: 8), child: c)),
              const SizedBox(height: 8),
              MetaLine(rate),
            ],
          ),
        ),
      ),
    );
  }
}

/// A small label + number pair used in grids.
class MiniStat extends StatelessWidget {
  final String label;
  final double? value;
  final bool usd;
  const MiniStat(this.label, this.value, {super.key, this.usd = false});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
      const SizedBox(height: 2),
      Text(value == null ? '—' : money(value!, lg, usd: usd), style: numberStyle(context, size: 16)),
    ],
  );
}

/// One line in a list (currency, fuel).
class RateRow extends StatelessWidget {
  final String leading;
  final String title;
  final String? subtitle;
  final double? value;
  final double? buy;
  final double? sell;
  final bool usd;
  final double? change;
  final VoidCallback? onTap;
  final bool intl; // international market price: show weekend note
  const RateRow({
    this.intl = false,
    super.key,
    required this.leading,
    required this.title,
    this.subtitle,
    required this.value,
    this.buy,
    this.sell,
    this.usd = false,
    this.change,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: cs.primary.withValues(alpha: 0.07), borderRadius: BorderRadius.circular(13)),
              child: Text(leading, style: const TextStyle(fontSize: 21, fontFamily: 'Inter')),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  if (subtitle != null) Text(subtitle!, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                  if (intl) const MarketClosedNote(),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(value == null ? '—' : money(value!, lg, usd: usd), style: numberStyle(context, size: 18)),
                if (buy != null && sell != null)
                  Text(
                    '${groupPk(buy!, decimals: 2)} / ${groupPk(sell!, decimals: 2)}',
                    style: numberStyle(context, size: 12, w: FontWeight.w500, color: cs.onSurfaceVariant),
                  ),
                if (buy == null) ChangeChip(change),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
