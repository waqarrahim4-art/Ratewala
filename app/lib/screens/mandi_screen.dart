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

  String _unit(String u) => tr(
    u == 'dozen'
        ? 'per_dozen'
        : u == '100pcs'
        ? 'per_100pcs'
        : 'per_kg',
    lg,
  );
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
      edgeOffset: MediaQuery.paddingOf(context).top,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          GreenHeader(
            title: tr('mandi_title', lg),
            subtitle: tr('mandi_sub', lg),
            trailing: selected != null && items.isNotEmpty
                ? HeaderButton(
                    tooltip: tr('share', lg),
                    onTap: () => showShareCard(
                      context,
                      title: '${tr('mandi_share_title', lg)} · $selected',
                      time: d!.updatedAt,
                      lines: [for (final i in items.take(8)) ShareLine('${_name(i)} (${_unit(i.unit)})', rs(i.v))],
                    ),
                    child: const Icon(Icons.ios_share_rounded),
                  )
                : null,
            bottom: d == null
                ? null
                : Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            style: const TextStyle(color: Colors.white),
                            cursorColor: Colors.white,
                            decoration: InputDecoration(
                              hintText: tr('search_item', lg),
                              hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 13),
                              prefixIcon: Icon(Icons.search_rounded, color: Colors.white.withValues(alpha: 0.8)),
                              filled: true,
                              fillColor: Colors.white.withValues(alpha: 0.13),
                              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(color: Colors.white54),
                              ),
                            ),
                            onChanged: (v) => setState(() => query = v.trim()),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Material(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => _pickCity(context, cities, selected),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.location_on_rounded, size: 18, color: brandGreen),
                                  const SizedBox(width: 4),
                                  Text(
                                    selected ?? '',
                                    style: const TextStyle(color: brandGreen, fontWeight: FontWeight.w700, fontFamily: 'Inter'),
                                  ),
                                  const Icon(Icons.expand_more_rounded, size: 18, color: brandGreen),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (d?.sample == true) Banner2(tr('sample', lg), color: Colors.deepOrange, icon: Icons.science_outlined),
                if (offline && d != null) Banner2(tr('offline', lg), color: Colors.orange.shade800, icon: Icons.wifi_off),
                const SizedBox(height: 14),
                if (d == null)
                  Padding(
                    padding: const EdgeInsets.only(top: 60),
                    child: Center(child: loading ? const CircularProgressIndicator() : Text(tr('no_data', lg))),
                  )
                else ...[
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: Column(
                      key: ValueKey('$selected|$query'),
                      children: [
                        for (var n = 0; n < items.length; n++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: FadeSlideIn(
                              index: n,
                              child: _MandiRow(
                                item: items[n],
                                name: _name(items[n]),
                                subName: lg == 'ur' ? items[n].name : items[n].ur,
                                unit: _unit(items[n].unit),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${tr('source', lg)}: ${d.src}  ·  ${tr('updated', lg)} ${timeOfDay(d.updatedAt)}',
                    style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(height: 4),
                  Text(tr('mandi_note', lg), style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _pickCity(BuildContext context, List<String> cities, String? selected) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        builder: (context, sc) => Column(
          children: [
            Text(tr('city', lg), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Expanded(
              child: ListView(
                controller: sc,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final c in cities)
                        ChoiceChip(
                          label: Text(c, style: const TextStyle(fontFamily: 'Inter')),
                          selected: c == selected,
                          onSelected: (_) {
                            _setCity(c);
                            Navigator.pop(context);
                          },
                        ),
                    ],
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

class _MandiRow extends StatelessWidget {
  final MandiItem item;
  final String name;
  final String? subName;
  final String unit;
  const _MandiRow({required this.item, required this.name, required this.subName, required this.unit});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
        child: Row(
          children: [
            ProduceAvatar(item.name, size: 46),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  if (subName != null) Text(subName!, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(_MandiScreenState.rs(item.v), style: numberStyle(context, size: 18, w: FontWeight.w800)),
                    const SizedBox(width: 4),
                    Text(unit, style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant)),
                  ],
                ),
                if (item.prev != null && item.prev != item.v)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${tr('yesterday', lg)} ${groupPk(item.prev!, decimals: item.prev! == item.prev!.roundToDouble() ? 0 : 1)}  ',
                          style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
                        ),
                        ChangeChip(item.changePct),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
