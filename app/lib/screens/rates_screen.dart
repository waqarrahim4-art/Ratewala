import 'package:material_ui/material_ui.dart';

import '../data.dart';
import '../format.dart';
import '../l10n.dart';
import '../main.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/rate_cards.dart';
import '../widgets/share_card.dart';
import 'detail_screen.dart';

class RatesScreen extends StatelessWidget {
  const RatesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final p = appState.prices;
        return RefreshIndicator(
          onRefresh: appState.refresh,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              _Header(p),
              if (p?.sample == true) Banner2(tr('sample', lg), color: Colors.deepOrange, icon: Icons.science_outlined),
              if (appState.offline && p != null) Banner2(tr('offline', lg), color: Colors.orange.shade800, icon: Icons.wifi_off),
              if (p == null)
                Padding(
                  padding: const EdgeInsets.only(top: 80),
                  child: Center(
                    child: appState.loading ? const CircularProgressIndicator() : Text(tr('no_data', lg)),
                  ),
                )
              else ...[
                _GoldSection(p),
                _SilverSection(p),
                _CurrencySection(p),
                _FuelSection(p),
                const SizedBox(height: 12),
                Text(tr('about_text', lg),
                    style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant)),
              ],
            ],
          ),
        );
      },
    );
  }
}

void openDetail(BuildContext context, String id, String title, {String unit = '', bool usd = false}) {
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => DetailScreen(rateId: id, title: title, unit: unit, usd: usd)));
}

class _Header extends StatelessWidget {
  final Prices? p;
  const _Header(this.p);
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('app_name', lg),
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: cs.primary, height: 1.4)),
          Text(
            p == null ? tr('tagline', lg) : '${tr('updated', lg)}: ${timeOfDay(p!.updatedAt)}',
            style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
          ),
        ]),
      ),
      appState.loading
          ? const Padding(padding: EdgeInsets.all(12), child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5)))
          : IconButton(icon: const Icon(Icons.refresh), onPressed: appState.refresh),
    ]);
  }
}

class _GoldSection extends StatelessWidget {
  final Prices p;
  const _GoldSection(this.p);
  @override
  Widget build(BuildContext context) {
    final title = tr('gold_24k', lg);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionTitle(tr('gold', lg), Icons.workspace_premium, color: brandGold),
      HeroRateCard(
        title: title,
        value: p.goldTola24,
        unit: tr('per_tola', lg),
        change: p.changePct('GOLD_TOLA_24K'),
        rate: p['GOLD_TOLA_24K'],
        onTap: () => openDetail(context, 'GOLD_TOLA_24K', title, unit: tr('per_tola', lg)),
        onShare: () => showShareCard(context, title: tr('gold', lg), time: p.updatedAt, lines: [
          if (p.goldTola24 != null) ShareLine('24K ${tr('per_tola', lg)}', money(p.goldTola24!, lg)),
          if (p.gold10g24 != null) ShareLine('24K ${tr('per_10g', lg)}', money(p.gold10g24!, lg)),
          if (p.goldTolaKarat(22) != null) ShareLine('22K ${tr('per_tola', lg)}', money(p.goldTolaKarat(22)!, lg)),
        ]),
        children: [
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: MiniStat('24K ${tr('per_10g', lg)}', p.gold10g24)),
            Expanded(child: MiniStat('22K ${tr('per_tola', lg)}', p.goldTolaKarat(22))),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: MiniStat('21K ${tr('per_tola', lg)}', p.goldTolaKarat(21))),
            Expanded(child: MiniStat('18K ${tr('per_tola', lg)}', p.goldTolaKarat(18))),
          ]),
          const SizedBox(height: 4),
          Text(tr('derived_note', lg), style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant)),
          PremiumRow(local: p.goldTola24, intl: p.intlTola('gold'), unitLabel: tr('tola', lg)),
          const MarketClosedNote(),
        ],
      ),
      const SizedBox(height: 10),
      Card(
        child: RateRow(
          leading: '🌍',
          title: tr('intl_gold', lg),
          subtitle: '${tr('per_oz', lg)} · ${p['XAU_USD']?.src ?? ''}',
          value: p.v('XAU_USD'),
          usd: true,
          intl: true,
          change: p.changePct('XAU_USD'),
          onTap: () => openDetail(context, 'XAU_USD', tr('intl_gold', lg), unit: tr('per_oz', lg), usd: true),
        ),
      ),
    ]);
  }
}

class _SilverSection extends StatelessWidget {
  final Prices p;
  const _SilverSection(this.p);
  @override
  Widget build(BuildContext context) {
    final title = tr('silver', lg);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionTitle(title, Icons.circle_outlined, color: Colors.blueGrey),
      HeroRateCard(
        title: title,
        value: p.silverTola,
        unit: tr('per_tola', lg),
        accent: Colors.blueGrey,
        change: p.changePct('SILVER_TOLA'),
        rate: p['SILVER_TOLA'],
        onTap: () => openDetail(context, 'SILVER_TOLA', title, unit: tr('per_tola', lg)),
        onShare: () => showShareCard(context, title: title, time: p.updatedAt, lines: [
          if (p.silverTola != null) ShareLine(tr('per_tola', lg), money(p.silverTola!, lg)),
          if (p.silver10g != null) ShareLine(tr('per_10g', lg), money(p.silver10g!, lg)),
        ]),
        children: [
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: MiniStat(tr('per_10g', lg), p.silver10g)),
            Expanded(child: MiniStat('${tr('intl_silver', lg)} (${tr('per_oz', lg)})', p.v('XAG_USD'), usd: true)),
          ]),
          PremiumRow(local: p.silverTola, intl: p.intlTola('silver'), unitLabel: tr('tola', lg)),
        ],
      ),
    ]);
  }
}

class _CurrencySection extends StatelessWidget {
  final Prices p;
  const _CurrencySection(this.p);
  @override
  Widget build(BuildContext context) {
    final usdOpen = p['OPEN_USD'];
    final usdInter = p.v('FX_USD');
    final cs = Theme.of(context).colorScheme;
    final title = tr('USD', lg);
    final others = currencyCodes.where((c) => c != 'USD').toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionTitle(tr('currency', lg), Icons.currency_exchange),
      HeroRateCard(
        title: '🇺🇸  $title · ${tr('open_market', lg)}',
        value: usdOpen?.v ?? usdInter,
        unit: '',
        accent: cs.primary,
        change: p.changePct('OPEN_USD'),
        rate: usdOpen ?? p['FX_USD'],
        onTap: () => openDetail(context, 'OPEN_USD', '$title (${tr('open_market', lg)})'),
        onShare: () => showShareCard(context, title: '$title ${tr('rs', lg)}', time: p.updatedAt, lines: [
          if (usdOpen?.buy != null) ShareLine('${tr('open_market', lg)} ${tr('buy', lg)}', groupPk(usdOpen!.buy!, decimals: 2)),
          if (usdOpen?.sell != null) ShareLine('${tr('open_market', lg)} ${tr('sell', lg)}', groupPk(usdOpen!.sell!, decimals: 2)),
          if (usdInter != null) ShareLine(tr('interbank', lg), groupPk(usdInter, decimals: 2)),
        ]),
        children: [
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: MiniStat(tr('buy', lg), usdOpen?.buy)),
            Expanded(child: MiniStat(tr('sell', lg), usdOpen?.sell)),
            Expanded(child: MiniStat(tr('interbank', lg), usdInter)),
          ]),
          if (usdOpen != null && usdInter != null) ...[
            const SizedBox(height: 8),
            Text('${tr('open_market', lg)} / ${tr('interbank', lg)}:${pct(Prices.premium(usdOpen.v, usdInter)!)}',
                style: numberStyle(context, size: 13, w: FontWeight.w500, color: cs.onSurfaceVariant)),
          ],
        ],
      ),
      const SizedBox(height: 10),
      Card(
        child: Column(children: [
          for (final c in others) ...[
            RateRow(
              leading: currencyFlags[c] ?? '',
              title: tr(c, lg),
              subtitle: p['OPEN_$c'] != null
                  ? '${tr('open_market', lg)} · ${tr('buy', lg)} / ${tr('sell', lg)}'
                  : tr('interbank', lg),
              value: p.pkrPer(c),
              buy: p['OPEN_$c']?.buy,
              sell: p['OPEN_$c']?.sell,
              change: p.changePct('FX_$c'),
              onTap: () => openDetail(context, p['OPEN_$c'] != null ? 'OPEN_$c' : 'FX_$c', tr(c, lg)),
            ),
            if (c != others.last) const Divider(height: 1, indent: 14, endIndent: 14),
          ],
        ]),
      ),
    ]);
  }
}

class _FuelSection extends StatelessWidget {
  final Prices p;
  const _FuelSection(this.p);
  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionTitle(tr('fuel', lg), Icons.local_gas_station_outlined, color: Colors.deepOrange),
      Card(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 4),
            child: Row(children: [
              Expanded(child: _FuelBig(tr('petrol', lg), p.v('PETROL'), p.changePct('PETROL'),
                  () => openDetail(context, 'PETROL', tr('petrol', lg), unit: tr('per_litre', lg)))),
              Expanded(child: _FuelBig(tr('diesel', lg), p.v('DIESEL'), p.changePct('DIESEL'),
                  () => openDetail(context, 'DIESEL', tr('diesel', lg), unit: tr('per_litre', lg)))),
              IconButton(
                icon: const Icon(Icons.share_outlined, size: 20),
                onPressed: () => showShareCard(context, title: tr('fuel', lg), time: p.updatedAt, lines: [
                  if (p.v('PETROL') != null) ShareLine('${tr('petrol', lg)} ${tr('per_litre', lg)}', money(p.v('PETROL')!, lg)),
                  if (p.v('DIESEL') != null) ShareLine('${tr('diesel', lg)} ${tr('per_litre', lg)}', money(p.v('DIESEL')!, lg)),
                ]),
              ),
            ]),
          ),
          Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 10), child: Align(alignment: AlignmentDirectional.centerStart, child: MetaLine(p['PETROL']))),
          const Divider(height: 1),
          RateRow(
            leading: '🛢️',
            title: tr('brent', lg),
            subtitle: tr('per_barrel', lg),
            value: p.v('BRENT_USD'),
            usd: true,
            intl: true,
            change: p.changePct('BRENT_USD'),
            onTap: () => openDetail(context, 'BRENT_USD', tr('brent', lg), unit: tr('per_barrel', lg), usd: true),
          ),
          const Divider(height: 1, indent: 14, endIndent: 14),
          RateRow(
            leading: '🛢️',
            title: tr('wti', lg),
            subtitle: tr('per_barrel', lg),
            value: p.v('WTI_USD'),
            usd: true,
            intl: true,
            change: p.changePct('WTI_USD'),
            onTap: () => openDetail(context, 'WTI_USD', tr('wti', lg), unit: tr('per_barrel', lg), usd: true),
          ),
        ]),
      ),
    ]);
  }
}

class _FuelBig extends StatelessWidget {
  final String label;
  final double? value;
  final double? change;
  final VoidCallback onTap;
  const _FuelBig(this.label, this.value, this.change, this.onTap);
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: TextStyle(fontSize: 14, color: Theme.of(context).colorScheme.onSurfaceVariant)),
          Text(value == null ? '—' : groupPk(value!, decimals: 2), style: bigNumber(context, size: 28)),
          Text('${tr('rs', lg)} ${tr('per_litre', lg)}', style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ChangeChip(change),
        ]),
      );
}
