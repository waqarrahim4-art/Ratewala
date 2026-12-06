import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data.dart';
import '../format.dart';
import '../l10n.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/share_card.dart';

/// Daily wholesale vegetable & fruit prices by city.
class MandiScreen extends StatefulWidget {
  const MandiScreen({super.key});
  @override
  State<MandiScreen> createState() => _MandiScreenState();
}

class _MandiScreenState extends State<MandiScreen> {
  MandiData? data;
  bool loading = true;
  bool offline = false;
  String? city;
  String query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final sp = await SharedPreferences.getInstance();
    city ??= sp.getString('mandi_city');
    data ??= await MandiApi.loadCached();
    if (mounted) setState(() {});
    try {
      data = await MandiApi.fetch();
      offline = false;
    } catch (_) {
      offline = true;
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> _setCity(String c) async {
    setState(() => city = c);
    (await SharedPreferences.getInstance()).setString('mandi_city', c);
  }

  /// Mandi rates: no ".00" for whole rupees.
  static String rs(double v) {
    final n = groupPk(v, decimals: v == v.roundToDouble() ? 0 : 1);
    return lg == 'ur' ? '$n ${tr('rs', lg)}' : 'Rs $n';
  }

  String _unit(String u) => tr(u == 'dozen' ? 'per_dozen' : u == '100pcs' ? 'per_100pcs' : 'per_kg', lg);
  String _name(MandiItem i) => lg == 'ur' && i.ur != null ? i.ur! : i.name;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final d = data;
    final cities = d?.cityNames ?? const <String>[];
    final selected = (city != null && cities.contains(city)) ? city! : (cities.isNotEmpty ? cities.first : null);
    var items = selected == null ? <MandiItem>[] : d!.cities[selected]!;
    if (query.isNotEmpty) {
      final q = query.toLowerCase();
      items = items.where((i) => i.name.toLowerCase().contains(q) || (i.ur ?? '').contains(query)).toList();
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tr('mandi_title', lg), style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
                Text(tr('mandi_sub', lg), style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant)),
              ]),
            ),
            if (selected != null && items.isNotEmpty)
              IconButton(
                icon: const Icon(Icons.share_outlined),
                onPressed: () => showShareCard(
                  context,
                  title: '${tr('mandi_share_title', lg)} · $selected',
                  time: d!.updatedAt,
                  lines: [
                    for (final i in items.take(8)) ShareLine('${_name(i)} (${_unit(i.unit)})', rs(i.v)),
                  ],
                ),
              ),
          ]),
          if (d?.sample == true) Banner2(tr('sample', lg), color: Colors.deepOrange, icon: Icons.science_outlined),
          if (offline && d != null) Banner2(tr('offline', lg), color: Colors.orange.shade800, icon: Icons.wifi_off),
          const SizedBox(height: 12),
          if (d == null)
            Padding(
              padding: const EdgeInsets.only(top: 60),
              child: Center(child: loading ? const CircularProgressIndicator() : Text(tr('no_data', lg))),
            )
          else ...[
            Row(children: [
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<String>(
                  initialValue: selected,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: tr('city', lg), prefixIcon: const Icon(Icons.location_on_outlined)),
                  items: [for (final c in cities) DropdownMenuItem(value: c, child: Text(c))],
                  onChanged: (v) => _setCity(v!),
                ),
              ),
            ]),
            const SizedBox(height: 10),
            TextField(
              decoration: InputDecoration(hintText: tr('search_item', lg), prefixIcon: const Icon(Icons.search)),
              onChanged: (v) => setState(() => query = v.trim()),
            ),
            const SizedBox(height: 12),
            Card(
              child: Column(children: [
                for (final i in items) ...[
                  _MandiRow(item: i, name: _name(i), subName: lg == 'ur' ? i.name : i.ur, unit: _unit(i.unit)),
                  if (i != items.last) const Divider(height: 1, indent: 14, endIndent: 14),
                ],
              ]),
            ),
            const SizedBox(height: 10),
            Text('${tr('source', lg)}: ${d.src}  ·  ${tr('updated', lg)} ${timeOfDay(d.updatedAt)}',
                style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
            const SizedBox(height: 4),
            Text(tr('mandi_note', lg), style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant)),
          ],
        ],
      ),
    );
  }
}

class _MandiRow extends StatelessWidget {
  final MandiItem item;
  final String name;
  final String? subName;
  final String unit;
  const _MandiRow({required this.item, required this.name, required this.subName, required this.unit});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            if (subName != null) Text(subName!, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
          ]),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
            Text(_MandiScreenState.rs(item.v), style: numberStyle(context, size: 18)),
            const SizedBox(width: 4),
            Text(unit, style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant)),
          ]),
          if (item.prev != null && item.prev != item.v)
            Row(mainAxisSize: MainAxisSize.min, children: [
              Text('${tr('yesterday', lg)} ${groupPk(item.prev!, decimals: item.prev! == item.prev!.roundToDouble() ? 0 : 1)}  ',
                  style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant)),
              ChangeChip(item.changePct),
            ]),
        ]),
      ]),
    );
  }
}
