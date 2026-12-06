import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data.dart';
import '../format.dart';
import '../l10n.dart';
import '../main.dart';
import '../theme.dart';
import '../widgets/common.dart';

class ToolsScreen extends StatelessWidget {
  const ToolsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final p = appState.prices;
        if (p == null) return Center(child: Text(tr('no_data', lg)));
        return DefaultTabController(
          length: 3,
          child: Column(
            children: [
              GreenHeader(
                title: tr('tab_tools', lg),
                subtitle: tr('tools_sub', lg),
                bottom: Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Container(
                    height: 40,
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.13), borderRadius: BorderRadius.circular(14)),
                    child: TabBar(
                      indicatorSize: TabBarIndicatorSize.tab,
                      dividerColor: Colors.transparent,
                      indicator: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(11)),
                      indicatorPadding: const EdgeInsets.all(3),
                      labelColor: brandGreen,
                      unselectedLabelColor: Colors.white,
                      labelStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                      tabs: [
                        Tab(text: tr('gold', lg)),
                        Tab(text: tr('currency', lg)),
                        Tab(text: tr('zakat', lg)),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(child: TabBarView(children: [GoldCalc(p), Converter(p), ZakatCalc(p)])),
            ],
          ),
        );
      },
    );
  }
}

double _num(TextEditingController c) => double.tryParse(c.text.replaceAll(',', '').trim()) ?? 0;

Widget numField(TextEditingController c, String label, VoidCallback onChanged) => Padding(
  padding: const EdgeInsets.only(bottom: 12),
  child: TextField(
    controller: c,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
    style: const TextStyle(fontFamily: numberFont, fontSize: 18, fontWeight: FontWeight.w600),
    decoration: InputDecoration(labelText: label),
    onChanged: (_) => onChanged(),
  ),
);

class ResultBox extends StatelessWidget {
  final String label;
  final String value;
  final String? sub;
  final Color? color;
  const ResultBox(this.label, this.value, {super.key, this.sub, this.color});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 4, bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: (color ?? cs.primary).withValues(alpha: 0.10), borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: cs.onSurfaceVariant)),
          Text(value, style: bigNumber(context, size: 30)),
          if (sub != null) Text(sub!, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
        ],
      ),
    );
  }
}

// ---------------- Gold calculator ----------------
class GoldCalc extends StatefulWidget {
  final Prices p;
  const GoldCalc(this.p, {super.key});
  @override
  State<GoldCalc> createState() => _GoldCalcState();
}

class _GoldCalcState extends State<GoldCalc> {
  final weight = TextEditingController(text: '1');
  final making = TextEditingController();
  String unit = 'tola';
  int karat = 24;
  bool silver = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final grams = toGrams(_num(weight), unit);
    final perGram = silver ? (p.silverTola == null ? null : p.silverTola! / tolaGrams) : p.goldPerGram(karat);
    final value = perGram == null ? null : perGram * grams + _num(making);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SegmentedButton<bool>(
          segments: [
            ButtonSegment(value: false, label: Text(tr('gold', lg))),
            ButtonSegment(value: true, label: Text(tr('silver', lg))),
          ],
          selected: {silver},
          onSelectionChanged: (s) => setState(() => silver = s.first),
        ),
        const SizedBox(height: 16),
        numField(weight, tr('weight', lg), () => setState(() {})),
        Text(tr('unit', lg)),
        Wrap(
          spacing: 8,
          children: [
            for (final u in ['tola', 'gram', 'masha', 'ratti'])
              ChoiceChip(label: Text(tr(u, lg)), selected: unit == u, onSelected: (_) => setState(() => unit = u)),
          ],
        ),
        if (!silver) ...[
          const SizedBox(height: 10),
          Text(tr('karat', lg)),
          Wrap(
            spacing: 8,
            children: [
              for (final k in [24, 22, 21, 18])
                ChoiceChip(label: Text('${k}K'), selected: karat == k, onSelected: (_) => setState(() => karat = k)),
            ],
          ),
        ],
        const SizedBox(height: 14),
        numField(making, tr('making_charges', lg), () => setState(() {})),
        ResultBox(
          tr('value', lg),
          value == null ? '—' : money(value, lg),
          sub:
              '${groupPk(grams, decimals: 3)} ${tr('gram', lg)}'
              '${perGram == null ? '' : '  ·  ${money(perGram * tolaGrams, lg)} ${tr('per_tola', lg)}'}',
        ),
      ],
    );
  }
}

// ---------------- Currency converter ----------------
class Converter extends StatefulWidget {
  final Prices p;
  const Converter(this.p, {super.key});
  @override
  State<Converter> createState() => _ConverterState();
}

class _ConverterState extends State<Converter> {
  final amount = TextEditingController(text: '100');
  String from = 'USD', to = 'PKR';
  bool open = true;

  DropdownButtonFormField<String> _picker(String label, String value, ValueChanged<String> onCh) => DropdownButtonFormField<String>(
    initialValue: value,
    isExpanded: true,
    decoration: InputDecoration(labelText: label),
    items: [
      for (final c in ['PKR', ...currencyCodes])
        DropdownMenuItem(
          value: c,
          child: Text('${currencyFlags[c]}  $c · ${tr(c, lg)}', overflow: TextOverflow.ellipsis),
        ),
    ],
    onChanged: (v) => onCh(v!),
  );

  @override
  Widget build(BuildContext context) {
    final r = widget.p.convert(_num(amount), from, to, open: open);
    final one = widget.p.convert(1, from, to, open: open);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        numField(amount, tr('amount', lg), () => setState(() {})),
        Row(
          children: [
            Expanded(child: _picker(tr('from', lg), from, (v) => setState(() => from = v))),
            IconButton(
              icon: const Icon(Icons.swap_horiz),
              onPressed: () => setState(() {
                final t = from;
                from = to;
                to = t;
              }),
            ),
            Expanded(child: _picker(tr('to', lg), to, (v) => setState(() => to = v))),
          ],
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(tr('use_open', lg)),
          subtitle: Text(open ? tr('open_market', lg) : tr('interbank', lg)),
          value: open,
          onChanged: (v) => setState(() => open = v),
        ),
        ResultBox(
          '${groupPk(_num(amount), decimals: 2)} $from =',
          r == null ? '—' : '${groupPk(r, decimals: 2)} $to',
          sub: one == null ? null : '1 $from = ${one < 0.01 ? one.toStringAsFixed(5) : groupPk(one, decimals: 4)} $to',
        ),
      ],
    );
  }
}

// ---------------- Zakat ----------------
class ZakatCalc extends StatefulWidget {
  final Prices p;
  const ZakatCalc(this.p, {super.key});
  @override
  State<ZakatCalc> createState() => _ZakatCalcState();
}

class _ZakatCalcState extends State<ZakatCalc> {
  final gold = TextEditingController();
  final silver = TextEditingController();
  final cash = TextEditingController();
  final business = TextEditingController();
  final receivable = TextEditingController();
  final debts = TextEditingController();
  int karat = 24;

  @override
  Widget build(BuildContext context) {
    void up() => setState(() {});
    final z = zakat(
      p: widget.p,
      goldTola: _num(gold),
      goldKarat: karat,
      silverTola: _num(silver),
      cash: _num(cash),
      business: _num(business),
      receivable: _num(receivable),
      debts: _num(debts),
    );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        numField(gold, tr('gold_tola', lg), up),
        Wrap(
          spacing: 8,
          children: [
            Text('${tr('gold_karat', lg)}:  '),
            for (final k in [24, 22, 21, 18])
              ChoiceChip(label: Text('${k}K'), selected: karat == k, onSelected: (_) => setState(() => karat = k)),
          ],
        ),
        const SizedBox(height: 12),
        numField(silver, tr('silver_tola_w', lg), up),
        numField(cash, tr('cash', lg), up),
        numField(business, tr('business', lg), up),
        numField(receivable, tr('loans_given', lg), up),
        numField(debts, tr('debts', lg), up),
        ResultBox(tr('total_wealth', lg), money(z.total, lg), sub: '${tr('nisab', lg)}: ${money(z.nisab, lg)}'),
        ResultBox(tr('zakat_due', lg), z.payable ? money(z.due, lg) : '—', sub: z.payable ? null : tr('below_nisab', lg), color: brandGold),
        Text(tr('zakat_note', lg), style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
      ],
    );
  }
}
