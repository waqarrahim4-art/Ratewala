import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../data.dart';
import '../format.dart';
import '../l10n.dart';
import '../main.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/share_card.dart';

/// One price, big, with a 7 / 30 day chart.
class DetailScreen extends StatefulWidget {
  final String rateId;
  final String title;
  final String unit;
  final bool usd;
  const DetailScreen({super.key, required this.rateId, required this.title, this.unit = '', this.usd = false});
  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  int days = 7;
  Future<List<HistoryPoint>>? future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() => future = Api.history(widget.rateId, days);

  @override
  Widget build(BuildContext context) {
    final p = appState.prices;
    final r = p?[widget.rateId];
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          if (r != null)
            IconButton(
              icon: const Icon(Icons.share_outlined),
              onPressed: () => showShareCard(
                context,
                title: widget.title,
                time: r.t,
                lines: [
                  ShareLine(widget.unit.isEmpty ? tr('price', lg) : widget.unit, money(r.v, lg, usd: widget.usd)),
                  if (r.buy != null) ShareLine(tr('buy', lg), groupPk(r.buy!, decimals: 2)),
                  if (r.sell != null) ShareLine(tr('sell', lg), groupPk(r.sell!, decimals: 2)),
                ],
              ),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(r == null ? '—' : money(r.v, lg, usd: widget.usd), style: bigNumber(context, size: 42)),
          if (widget.unit.isNotEmpty) Text(widget.unit, style: TextStyle(color: cs.onSurfaceVariant)),
          const SizedBox(height: 6),
          Row(children: [ChangeChip(p?.changePct(widget.rateId), showLabel: true)]),
          if (r?.buy != null) ...[
            const SizedBox(height: 10),
            Text(
              '${tr('buy', lg)} ${groupPk(r!.buy!, decimals: 2)}   ·   ${tr('sell', lg)} ${groupPk(r.sell!, decimals: 2)}',
              style: numberStyle(context, size: 16),
            ),
          ],
          const SizedBox(height: 8),
          MetaLine(r),
          if (widget.usd) const MarketClosedNote(),
          const SizedBox(height: 20),
          SegmentedButton<int>(
            segments: [
              ButtonSegment(value: 7, label: Text(tr('days7', lg))),
              ButtonSegment(value: 30, label: Text(tr('days30', lg))),
            ],
            selected: {days},
            onSelectionChanged: (s) => setState(() {
              days = s.first;
              _load();
            }),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 240,
            child: FutureBuilder<List<HistoryPoint>>(
              future: future,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
                final pts = snap.data ?? [];
                if (pts.length < 2) return Center(child: Text(tr('no_history', lg), textAlign: TextAlign.center));
                return _Chart(pts, usd: widget.usd);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Chart extends StatelessWidget {
  final List<HistoryPoint> pts;
  final bool usd;
  const _Chart(this.pts, {required this.usd});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final values = pts.map((e) => e.v).toList();
    final minV = values.reduce((a, b) => a < b ? a : b);
    final maxV = values.reduce((a, b) => a > b ? a : b);
    final pad = (maxV - minV) * 0.15 + maxV * 0.001;
    final up = values.last >= values.first;
    final color = up ? upColor : downColor;
    return Directionality(
      textDirection: TextDirection.ltr, // charts always read left to right (old → new)
      child: LineChart(
        LineChartData(
          minY: minV - pad,
          maxY: maxV + pad,
          gridData: FlGridData(
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) => FlLine(color: cs.outlineVariant.withValues(alpha: 0.4), strokeWidth: 1),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 64,
                getTitlesWidget: (v, meta) => meta.max == v || meta.min == v
                    ? const SizedBox.shrink()
                    : Text(
                        usd ? v.toStringAsFixed(0) : groupPk(v, decimals: v < 1000 ? 1 : 0),
                        style: numberStyle(context, size: 10, w: FontWeight.w500, color: cs.onSurfaceVariant),
                      ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: (pts.length / 4).ceilToDouble(),
                getTitlesWidget: (v, meta) {
                  final i = v.toInt();
                  if (i < 0 || i >= pts.length) return const SizedBox.shrink();
                  final d = pts[i].d;
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      '${d.day}/${d.month}',
                      style: numberStyle(context, size: 10, w: FontWeight.w500, color: cs.onSurfaceVariant),
                    ),
                  );
                },
              ),
            ),
          ),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipItems: (spots) => spots
                  .map(
                    (s) => LineTooltipItem(
                      '${pts[s.x.toInt()].d.day}/${pts[s.x.toInt()].d.month}\n${usd ? '\$${s.y.toStringAsFixed(2)}' : groupPk(s.y, decimals: s.y < 1000 ? 2 : 0)}',
                      const TextStyle(fontFamily: numberFont, color: Colors.white, fontWeight: FontWeight.w700),
                    ),
                  )
                  .toList(),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: [for (var i = 0; i < pts.length; i++) FlSpot(i.toDouble(), pts[i].v)],
              isCurved: true,
              preventCurveOverShooting: true,
              color: color,
              barWidth: 3,
              dotData: FlDotData(show: pts.length <= 10),
              belowBarData: BarAreaData(show: true, color: color.withValues(alpha: 0.10)),
            ),
          ],
        ),
      ),
    );
  }
}
