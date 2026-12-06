import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../l10n.dart';
import '../main.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/common.dart';

class AlertsScreen extends StatelessWidget {
  const AlertsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final alerts = appState.alerts;
        return Scaffold(
          backgroundColor: Colors.transparent,
          floatingActionButton: FloatingActionButton.extended(
            icon: const Icon(Icons.add_alert_outlined),
            label: Text(tr('add_alert', lg)),
            onPressed: () => showDialog(context: context, builder: (_) => const _AddAlertDialog()),
          ),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 100),
            children: [
              GreenHeader(title: tr('alerts_title', lg), subtitle: tr('alerts_sub', lg)),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: Column(
                  children: [
                    if (alerts.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 40),
                        child: Column(
                          children: [
                            Icon(Icons.notifications_active_outlined, size: 56, color: Theme.of(context).colorScheme.primary),
                            const SizedBox(height: 12),
                            Text(tr('no_alerts', lg), textAlign: TextAlign.center),
                          ],
                        ),
                      ),
                    for (final a in alerts)
                      Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: Icon(a.above ? Icons.trending_up : Icons.trending_down, color: a.above ? upColor : downColor),
                          title: Text(tr(alertableRates[a.rateId] ?? a.rateId, lg)),
                          subtitle: Text(
                            '${tr(a.above ? 'goes_above' : 'goes_below', lg)} ${money(a.target, lg, usd: a.rateId.endsWith('_USD'))}'
                            '${appState.prices?.v(a.rateId) == null ? '' : '\n${tr('now', lg)}: ${money(appState.prices!.v(a.rateId)!, lg, usd: a.rateId.endsWith('_USD'))}'}',
                          ),
                          isThreeLine: true,
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Switch(value: a.active, onChanged: (v) => appState.toggleAlert(a.id, v)),
                              IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => appState.removeAlert(a.id)),
                            ],
                          ),
                        ),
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
}

class _AddAlertDialog extends StatefulWidget {
  const _AddAlertDialog();
  @override
  State<_AddAlertDialog> createState() => _AddAlertDialogState();
}

class _AddAlertDialogState extends State<_AddAlertDialog> {
  String rateId = 'GOLD_TOLA_24K';
  bool above = true;
  final target = TextEditingController();

  @override
  void initState() {
    super.initState();
    _prefill();
  }

  void _prefill() {
    final v = appState.prices?.v(rateId);
    target.text = v == null ? '' : v.toStringAsFixed(v < 1000 ? 2 : 0);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(tr('add_alert', lg)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tr('alert_when', lg)),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: rateId,
            isExpanded: true,
            items: [for (final e in alertableRates.entries) DropdownMenuItem(value: e.key, child: Text(tr(e.value, lg)))],
            onChanged: (v) => setState(() {
              rateId = v!;
              _prefill();
            }),
          ),
          const SizedBox(height: 10),
          SegmentedButton<bool>(
            segments: [
              ButtonSegment(value: true, label: Text(tr('goes_above', lg)), icon: const Icon(Icons.arrow_upward)),
              ButtonSegment(value: false, label: Text(tr('goes_below', lg)), icon: const Icon(Icons.arrow_downward)),
            ],
            selected: {above},
            onSelectionChanged: (s) => setState(() => above = s.first),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: target,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
            style: const TextStyle(fontFamily: numberFont, fontSize: 20, fontWeight: FontWeight.w700),
            decoration: InputDecoration(labelText: tr('price', lg)),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('cancel', lg))),
        FilledButton(
          onPressed: () {
            final t = double.tryParse(target.text);
            if (t == null || t <= 0) return;
            appState.addAlert(PriceAlert(id: DateTime.now().microsecondsSinceEpoch.toString(), rateId: rateId, above: above, target: t));
            Navigator.pop(context);
          },
          child: Text(tr('save', lg)),
        ),
      ],
    );
  }
}
