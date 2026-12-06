import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data.dart';
import '../format.dart';
import '../l10n.dart';
import '../main.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/rate_cards.dart';
import '../widgets/share_card.dart';
import 'detail_screen.dart';

const _sparkIds = ['GOLD_TOLA_24K', 'OPEN_USD', 'PETROL', 'SILVER_TOLA', 'DIESEL', 'FX_USD'];

class RatesScreen extends StatefulWidget {
  const RatesScreen({super.key});
  @override
  State<RatesScreen> createState() => _RatesScreenState();
}

class _RatesScreenState extends State<RatesScreen> {
  int filter = 0; // 0 all, 1 gold, 2 currency, 3 fuel
  Map<String, List<double>> spark = {};
  MandiData? mandi;
  String? mandiCity;

  @override
  void initState() {
    super.initState();
    _extras();
  }

  Future<void> _extras() async {
    try {
      final h = await Api.historyMany(_sparkIds, 14);
      if (mounted) setState(() => spark = h);
    } catch (_) {}
    try {
      final sp = await SharedPreferences.getInstance();
      mandiCity = sp.getString('mandi_city');
      mandi = await MandiApi.loadCached();
      if (mounted) setState(() {});
      mandi = await MandiApi.fetch();
      if (mounted) setState(() {});
    } catch (_) {}
  }

  Future<void> _refresh() async {
    await appState.refresh();
    await _extras();
  }

  List<double> _sparkFor(String id, double? now) {
    final s = [...?spark[id]];
    if (now != null && (s.isEmpty || s.last != now)) s.add(now);
    return s;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final p = appState.prices;
        final filters = [tr('all', lg), tr('gold', lg), tr('currency', lg), tr('fuel', lg), tr('tab_mandi', lg)];
        return RefreshIndicator(
          onRefresh: _refresh,
          edgeOffset: MediaQuery.paddingOf(context).top,
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Stack(
                children: [
                  GreenHeader(
                    title: tr('app_name', lg),
                    subtitle: p == null ? tr('hello', lg) : '${tr('updated', lg)} ${ago(p.updatedAt, lg)}',
                    extraBottom: 70,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        HeaderButton(
                          onTap: appState.loading ? null : _refresh,
                          child: appState.loading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                                )
                              : const Icon(Icons.refresh_rounded),
                        ),
                        HeaderButton(
                          onTap: () => appState.setLang(lg == 'ur' ? 'en' : 'ur'),
                          child: Text(
                            lg == 'ur' ? 'EN' : 'اردو',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: lg == 'ur' ? 13 : 15,
                              fontWeight: FontWeight.w700,
                              fontFamily: lg == 'ur' ? 'Inter' : 'Nastaliq',
                              height: 1,
                            ),
                          ),
                        ),
                      ],
                    ),
                    bottom: Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        clipBehavior: Clip.none,
                        child: Row(
                          children: [
                            for (var i = 0; i < filters.length; i++)
                              _Pill(
                                filters[i],
                                on: i == filter,
                                onTap: () {
                                  if (i == 4) {
                                    currentTab.value = 1;
                                  } else {
                                    setState(() => filter = i);
                                  }
                                },
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (p != null)
                    Padding(
                      padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 150, 16, 0),
                      child: FadeSlideIn(child: _GoldHero(p, _sparkFor('GOLD_TOLA_24K', p.goldTola24))),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (p?.sample == true) Banner2(tr('sample', lg), color: Colors.deepOrange, icon: Icons.science_outlined),
                    if (appState.offline && p != null) Banner2(tr('offline', lg), color: Colors.orange.shade800, icon: Icons.wifi_off),
                    if (p == null)
                      Padding(
                        padding: const EdgeInsets.only(top: 80),
                        child: Center(child: appState.loading ? const CircularProgressIndicator() : Text(tr('no_data', lg))),
                      )
                    else
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 350),
                        switchInCurve: Curves.easeOutCubic,
                        transitionBuilder: (child, a) => FadeTransition(
                          opacity: a,
                          child: SlideTransition(
                            position: Tween(begin: const Offset(0, 0.04), end: Offset.zero).animate(a),
                            child: child,
                          ),
                        ),
                        child: KeyedSubtree(key: ValueKey(filter), child: _body(context, p)),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _body(BuildContext context, Prices p) {
    final cs = Theme.of(context).colorScheme;
    final footer = Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Text(tr('about_text', lg), style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant)),
    );
    switch (filter) {
      case 1:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FadeSlideIn(child: _GoldSection(p)),
            FadeSlideIn(index: 1, child: _SilverSection(p)),
            footer,
          ],
        );
      case 2:
        return Column(
          children: [
            FadeSlideIn(child: _CurrencySection(p)),
            footer,
          ],
        );
      case 3:
        return Column(
          children: [
            FadeSlideIn(child: _FuelSection(p)),
            footer,
          ],
        );
    }
    final usd = p['OPEN_USD'];
    final tiles = [
      _Tile(
        icon: Text(currencyFlags['USD'] ?? '', style: const TextStyle(fontSize: 15)),
        label: tr('USD', lg),
        value: usd?.v ?? p.v('FX_USD'),
        decimals: 2,
        change: p.changePct('OPEN_USD'),
        spark: _sparkFor('OPEN_USD', usd?.v),
        onTap: () => openDetail(context, 'OPEN_USD', '${tr('USD', lg)} (${tr('open_market', lg)})'),
      ),
      _Tile(
        icon: const Icon(Icons.local_gas_station_rounded, size: 17, color: Color(0xFFC2410C)),
        label: tr('petrol', lg),
        value: p.v('PETROL'),
        decimals: 2,
        change: p.changePct('PETROL'),
        spark: _sparkFor('PETROL', p.v('PETROL')),
        onTap: () => openDetail(context, 'PETROL', tr('petrol', lg), unit: tr('per_litre', lg)),
      ),
      _Tile(
        icon: const Icon(Icons.circle, size: 15, color: Color(0xFF9AA7B0)),
        label: '${tr('silver', lg)} · ${tr('tola', lg)}',
        value: p.silverTola,
        decimals: 0,
        change: p.changePct('SILVER_TOLA'),
        spark: _sparkFor('SILVER_TOLA', p.silverTola),
        onTap: () => openDetail(context, 'SILVER_TOLA', tr('silver', lg), unit: tr('per_tola', lg)),
      ),
      _Tile(
        icon: const Icon(Icons.local_shipping_rounded, size: 17, color: Color(0xFF475569)),
        label: tr('diesel', lg),
        value: p.v('DIESEL'),
        decimals: 2,
        change: p.changePct('DIESEL'),
        spark: _sparkFor('DIESEL', p.v('DIESEL')),
        onTap: () => openDetail(context, 'DIESEL', tr('diesel', lg), unit: tr('per_litre', lg)),
      ),
    ];
    final others = currencyCodes.where((c) => c != 'USD').take(5).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 14),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.32,
          children: [for (var i = 0; i < tiles.length; i++) FadeSlideIn(index: i + 1, child: tiles[i])],
        ),
        if (mandi != null) FadeSlideIn(index: 5, child: _MandiStrip(mandi!, mandiCity)),
        FadeSlideIn(
          index: 6,
          child: _ListBlock(
            title: tr('other_currencies', lg),
            onMore: () => setState(() => filter = 2),
            children: [
              for (final c in others)
                RateRow(
                  leading: currencyFlags[c] ?? '',
                  title: tr(c, lg),
                  subtitle: p['OPEN_$c'] != null ? tr('open_market', lg) : tr('interbank', lg),
                  value: p.pkrPer(c),
                  change: p.changePct('FX_$c'),
                  onTap: () => openDetail(context, p['OPEN_$c'] != null ? 'OPEN_$c' : 'FX_$c', tr(c, lg)),
                ),
            ],
          ),
        ),
        FadeSlideIn(
          index: 7,
          child: _ListBlock(
            title: tr('international', lg),
            children: [
              RateRow(
                leading: '🌍',
                title: tr('intl_gold', lg),
                subtitle: tr('per_oz', lg),
                value: p.v('XAU_USD'),
                usd: true,
                intl: true,
                change: p.changePct('XAU_USD'),
                onTap: () => openDetail(context, 'XAU_USD', tr('intl_gold', lg), unit: tr('per_oz', lg), usd: true),
              ),
              RateRow(
                leading: '🥈',
                title: tr('intl_silver', lg),
                subtitle: tr('per_oz', lg),
                value: p.v('XAG_USD'),
                usd: true,
                intl: true,
                change: p.changePct('XAG_USD'),
                onTap: () => openDetail(context, 'XAG_USD', tr('intl_silver', lg), unit: tr('per_oz', lg), usd: true),
              ),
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
            ],
          ),
        ),
        footer,
      ],
    );
  }
}

void openDetail(BuildContext context, String id, String title, {String unit = '', bool usd = false}) {
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => DetailScreen(rateId: id, title: title, unit: unit, usd: usd),
    ),
  );
}

class _Pill extends StatelessWidget {
  final String text;
  final bool on;
  final VoidCallback onTap;
  const _Pill(this.text, {required this.on, required this.onTap});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(end: 8),
    child: GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 7),
        decoration: BoxDecoration(color: on ? Colors.white : Colors.white.withValues(alpha: 0.13), borderRadius: BorderRadius.circular(20)),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 13,
            height: lg == 'ur' ? 1.6 : 1.2,
            fontWeight: FontWeight.w600,
            color: on ? brandGreen : Colors.white,
          ),
        ),
      ),
    ),
  );
}

/// The big gold card that floats over the green header.
class _GoldHero extends StatelessWidget {
  final Prices p;
  final List<double> spark;
  const _GoldHero(this.p, this.spark);
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final g = p.goldTola24;
    final prem = Prices.premium(g, p.intlTola('gold'));
    final up = spark.length < 2 || spark.last >= spark.first;
    final title = tr('gold_24k', lg);
    return Pressable(
      onTap: () => openDetail(context, 'GOLD_TOLA_24K', title, unit: tr('per_tola', lg)),
      child: Card(
        elevation: Theme.of(context).brightness == Brightness.dark ? 0 : 14,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 10, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const GoldBadge(size: 28),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '$title · ${tr('per_tola', lg)}',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: cs.onSurfaceVariant),
                    ),
                  ),
                  ChangeChip(p.changePct('GOLD_TOLA_24K')),
                  IconButton(
                    tooltip: tr('share', lg),
                    visualDensity: VisualDensity.compact,
                    icon: Icon(Icons.ios_share_rounded, size: 19, color: cs.onSurfaceVariant),
                    onPressed: () => showShareCard(
                      context,
                      title: tr('gold', lg),
                      time: p.updatedAt,
                      lines: [
                        if (g != null) ShareLine('24K ${tr('per_tola', lg)}', money(g, lg)),
                        if (p.gold10g24 != null) ShareLine('24K ${tr('per_10g', lg)}', money(p.gold10g24!, lg)),
                        if (p.goldTolaKarat(22) != null) ShareLine('22K ${tr('per_tola', lg)}', money(p.goldTolaKarat(22)!, lg)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: g == null
                      ? Text('—', style: bigNumber(context, size: 38))
                      : AnimatedNumber(g, format: (v) => money(v.roundToDouble(), lg), style: bigNumber(context, size: 38)),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                [
                  if (p.goldTolaKarat(22) != null) '22K ${money(p.goldTolaKarat(22)!, lg)}',
                  if (p.gold10g24 != null) '10g ${money(p.gold10g24!, lg)}',
                ].join('  ·  '),
                style: numberStyle(context, size: 12, w: FontWeight.w500, color: cs.onSurfaceVariant),
              ),
              if (spark.length >= 2) ...[
                const SizedBox(height: 10),
                SizedBox(
                  height: 64,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: Sparkline(spark, color: up ? upColor : downColor, fill: true),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: Row(
                  children: [
                    Expanded(child: MetaLine(p['GOLD_TOLA_24K'])),
                    if (prem != null)
                      Text(
                        '${tr('local_premium', lg)}${pct(prem)}',
                        style: numberStyle(context, size: 11, w: FontWeight.w600, color: const Color(0xFFB08A2A)),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Small square card: label, price, change and a mini chart.
class _Tile extends StatelessWidget {
  final Widget icon;
  final String label;
  final double? value;
  final int decimals;
  final double? change;
  final List<double> spark;
  final VoidCallback onTap;
  const _Tile({
    required this.icon,
    required this.label,
    required this.value,
    required this.decimals,
    required this.change,
    required this.spark,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final up = spark.length < 2 || spark.last >= spark.first;
    return Pressable(
      onTap: onTap,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  icon,
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: cs.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: value == null
                    ? Text('—', style: bigNumber(context, size: 22))
                    : AnimatedNumber(
                        value!,
                        format: (v) => groupPk(v, decimals: decimals),
                        style: bigNumber(context, size: 22),
                      ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  ChangeChip(change),
                  const SizedBox(width: 6),
                  Expanded(
                    child: SizedBox(height: 22, child: Sparkline(spark, color: up ? upColor : downColor)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Mandi today": a row of item cards, tap to open the Mandi tab.
class _MandiStrip extends StatelessWidget {
  final MandiData d;
  final String? city;
  const _MandiStrip(this.d, this.city);

  static const _popular = ['Potato', 'Tomato', 'Onion', 'Garlic', 'Ginger', 'Lemon', 'Apple', 'Banana', 'Kinnow', 'Green Chilli'];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final names = d.cityNames;
    if (names.isEmpty) return const SizedBox.shrink();
    final c = city != null && names.contains(city) ? city! : (names.contains('Lahore') ? 'Lahore' : names.first);
    final all = d.cities[c]!;
    final items = <MandiItem>[];
    for (final k in _popular) {
      final m = all.where((i) => i.name.startsWith(k)).toList();
      if (m.isNotEmpty && !items.contains(m.first)) items.add(m.first);
    }
    for (final i in all) {
      if (items.length >= 8) break;
      if (!items.contains(i)) items.add(i);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHead('${tr('mandi_today', lg)} · $c', onMore: () => currentTab.value = 1),
        SizedBox(
          height: 128,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, i) {
              final it = items[i];
              final name = lg == 'ur' && it.ur != null ? it.ur! : it.name;
              return Pressable(
                onTap: () => currentTab.value = 1,
                child: SizedBox(
                  width: 108,
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ProduceAvatar(it.name, size: 36),
                          const Spacer(),
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                          ),
                          Text(_rs(it.v), style: numberStyle(context, size: 15, w: FontWeight.w800)),
                          Text(
                            tr(
                              it.unit == 'dozen'
                                  ? 'per_dozen'
                                  : it.unit == '100pcs'
                                  ? 'per_100pcs'
                                  : 'per_kg',
                              lg,
                            ),
                            style: TextStyle(fontSize: 10, color: cs.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  static String _rs(double v) {
    final n = groupPk(v, decimals: v == v.roundToDouble() ? 0 : 1);
    return 'Rs $n';
  }
}

class _SectionHead extends StatelessWidget {
  final String text;
  final VoidCallback? onMore;
  const _SectionHead(this.text, {this.onMore});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 20, 0, 8),
    child: Row(
      children: [
        Expanded(
          child: Text(text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        ),
        if (onMore != null)
          TextButton(
            onPressed: onMore,
            style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
            child: Text(tr('see_all', lg), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
          ),
      ],
    ),
  );
}

class _ListBlock extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final VoidCallback? onMore;
  const _ListBlock({required this.title, required this.children, this.onMore});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _SectionHead(title, onMore: onMore),
      Card(
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              children[i],
              if (i < children.length - 1) const Divider(height: 1, indent: 14, endIndent: 14),
            ],
          ],
        ),
      ),
    ],
  );
}

class _GoldSection extends StatelessWidget {
  final Prices p;
  const _GoldSection(this.p);
  @override
  Widget build(BuildContext context) {
    final title = tr('gold_24k', lg);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(tr('gold', lg), Icons.workspace_premium, color: brandGold),
        HeroRateCard(
          title: title,
          value: p.goldTola24,
          unit: tr('per_tola', lg),
          change: p.changePct('GOLD_TOLA_24K'),
          rate: p['GOLD_TOLA_24K'],
          onTap: () => openDetail(context, 'GOLD_TOLA_24K', title, unit: tr('per_tola', lg)),
          onShare: () => showShareCard(
            context,
            title: tr('gold', lg),
            time: p.updatedAt,
            lines: [
              if (p.goldTola24 != null) ShareLine('24K ${tr('per_tola', lg)}', money(p.goldTola24!, lg)),
              if (p.gold10g24 != null) ShareLine('24K ${tr('per_10g', lg)}', money(p.gold10g24!, lg)),
              if (p.goldTolaKarat(22) != null) ShareLine('22K ${tr('per_tola', lg)}', money(p.goldTolaKarat(22)!, lg)),
            ],
          ),
          children: [
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: MiniStat('24K ${tr('per_10g', lg)}', p.gold10g24)),
                Expanded(child: MiniStat('22K ${tr('per_tola', lg)}', p.goldTolaKarat(22))),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: MiniStat('21K ${tr('per_tola', lg)}', p.goldTolaKarat(21))),
                Expanded(child: MiniStat('18K ${tr('per_tola', lg)}', p.goldTolaKarat(18))),
              ],
            ),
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
      ],
    );
  }
}

class _SilverSection extends StatelessWidget {
  final Prices p;
  const _SilverSection(this.p);
  @override
  Widget build(BuildContext context) {
    final title = tr('silver', lg);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(title, Icons.circle_outlined, color: Colors.blueGrey),
        HeroRateCard(
          title: title,
          value: p.silverTola,
          unit: tr('per_tola', lg),
          accent: Colors.blueGrey,
          change: p.changePct('SILVER_TOLA'),
          rate: p['SILVER_TOLA'],
          onTap: () => openDetail(context, 'SILVER_TOLA', title, unit: tr('per_tola', lg)),
          onShare: () => showShareCard(
            context,
            title: title,
            time: p.updatedAt,
            lines: [
              if (p.silverTola != null) ShareLine(tr('per_tola', lg), money(p.silverTola!, lg)),
              if (p.silver10g != null) ShareLine(tr('per_10g', lg), money(p.silver10g!, lg)),
            ],
          ),
          children: [
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: MiniStat(tr('per_10g', lg), p.silver10g)),
                Expanded(child: MiniStat('${tr('intl_silver', lg)} (${tr('per_oz', lg)})', p.v('XAG_USD'), usd: true)),
              ],
            ),
            PremiumRow(local: p.silverTola, intl: p.intlTola('silver'), unitLabel: tr('tola', lg)),
          ],
        ),
      ],
    );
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(tr('currency', lg), Icons.currency_exchange),
        HeroRateCard(
          title: '🇺🇸  $title · ${tr('open_market', lg)}',
          value: usdOpen?.v ?? usdInter,
          unit: '',
          accent: cs.primary,
          change: p.changePct('OPEN_USD'),
          rate: usdOpen ?? p['FX_USD'],
          onTap: () => openDetail(context, 'OPEN_USD', '$title (${tr('open_market', lg)})'),
          onShare: () => showShareCard(
            context,
            title: '$title ${tr('rs', lg)}',
            time: p.updatedAt,
            lines: [
              if (usdOpen?.buy != null) ShareLine('${tr('open_market', lg)} ${tr('buy', lg)}', groupPk(usdOpen!.buy!, decimals: 2)),
              if (usdOpen?.sell != null) ShareLine('${tr('open_market', lg)} ${tr('sell', lg)}', groupPk(usdOpen!.sell!, decimals: 2)),
              if (usdInter != null) ShareLine(tr('interbank', lg), groupPk(usdInter, decimals: 2)),
            ],
          ),
          children: [
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: MiniStat(tr('buy', lg), usdOpen?.buy)),
                Expanded(child: MiniStat(tr('sell', lg), usdOpen?.sell)),
                Expanded(child: MiniStat(tr('interbank', lg), usdInter)),
              ],
            ),
            if (usdOpen != null && usdInter != null) ...[
              const SizedBox(height: 8),
              Text(
                '${tr('open_market', lg)} / ${tr('interbank', lg)}:${pct(Prices.premium(usdOpen.v, usdInter)!)}',
                style: numberStyle(context, size: 13, w: FontWeight.w500, color: cs.onSurfaceVariant),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        Card(
          child: Column(
            children: [
              for (final c in others) ...[
                RateRow(
                  leading: currencyFlags[c] ?? '',
                  title: tr(c, lg),
                  subtitle: p['OPEN_$c'] != null ? '${tr('open_market', lg)} · ${tr('buy', lg)} / ${tr('sell', lg)}' : tr('interbank', lg),
                  value: p.pkrPer(c),
                  buy: p['OPEN_$c']?.buy,
                  sell: p['OPEN_$c']?.sell,
                  change: p.changePct('FX_$c'),
                  onTap: () => openDetail(context, p['OPEN_$c'] != null ? 'OPEN_$c' : 'FX_$c', tr(c, lg)),
                ),
                if (c != others.last) const Divider(height: 1, indent: 14, endIndent: 14),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _FuelSection extends StatelessWidget {
  final Prices p;
  const _FuelSection(this.p);
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(tr('fuel', lg), Icons.local_gas_station_outlined, color: Colors.deepOrange),
        Card(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 8, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: _FuelBig(
                        tr('petrol', lg),
                        p.v('PETROL'),
                        p.changePct('PETROL'),
                        () => openDetail(context, 'PETROL', tr('petrol', lg), unit: tr('per_litre', lg)),
                      ),
                    ),
                    Expanded(
                      child: _FuelBig(
                        tr('diesel', lg),
                        p.v('DIESEL'),
                        p.changePct('DIESEL'),
                        () => openDetail(context, 'DIESEL', tr('diesel', lg), unit: tr('per_litre', lg)),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.share_outlined, size: 20),
                      onPressed: () => showShareCard(
                        context,
                        title: tr('fuel', lg),
                        time: p.updatedAt,
                        lines: [
                          if (p.v('PETROL') != null) ShareLine('${tr('petrol', lg)} ${tr('per_litre', lg)}', money(p.v('PETROL')!, lg)),
                          if (p.v('DIESEL') != null) ShareLine('${tr('diesel', lg)} ${tr('per_litre', lg)}', money(p.v('DIESEL')!, lg)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: Align(alignment: AlignmentDirectional.centerStart, child: MetaLine(p['PETROL'])),
              ),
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
            ],
          ),
        ),
      ],
    );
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
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 14, color: Theme.of(context).colorScheme.onSurfaceVariant)),
        Text(value == null ? '—' : groupPk(value!, decimals: 2), style: bigNumber(context, size: 28)),
        Text(
          '${tr('rs', lg)} ${tr('per_litre', lg)}',
          style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        ChangeChip(change),
      ],
    ),
  );
}
