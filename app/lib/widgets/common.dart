import 'dart:math' as math;

import 'package:flutter/services.dart';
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
    child: Row(
      children: [
        Icon(icon, size: 22, color: color ?? Theme.of(context).colorScheme.primary),
        const SizedBox(width: 8),
        Text(text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
      ],
    ),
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
      padding: const EdgeInsetsDirectional.fromSTEB(5, 3, 9, 3),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(c > 0 ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded, size: 17, color: color),
          Text(pct(c), style: numberStyle(context, size: 12, color: color)),
          if (showLabel) Text('  ${tr('today_change', lg)}', style: TextStyle(fontSize: 12, color: color)),
        ],
      ),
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
      style: TextStyle(fontSize: 12, color: stale ? Colors.orange.shade800 : Theme.of(context).colorScheme.onSurfaceVariant),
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
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${tr('intl_in_pkr', lg)} ($unitLabel)', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                Text(money(intl!, lg), style: numberStyle(context, size: 15)),
              ],
            ),
          ),
          if (prem != null)
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(tr('local_premium', lg), style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                Text(pct(prem), style: numberStyle(context, size: 15, color: prem >= 0 ? brandGold : cs.primary)),
              ],
            ),
        ],
      ),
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
    child: Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: 13, color: color, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

/// Green gradient header used at the top of every tab. Reaches under the status bar.
class GreenHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget? bottom;
  final double extraBottom; // room for a card that overlaps the header
  const GreenHeader({super.key, required this.title, this.subtitle, this.trailing, this.bottom, this.extraBottom = 0});

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Container(
        padding: EdgeInsets.fromLTRB(20, top + 14, 20, 18 + extraBottom),
        decoration: const BoxDecoration(
          gradient: headerGradient,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            PositionedDirectional(
              end: -80,
              top: -top - 60,
              child: IgnorePointer(
                child: Container(
                  width: 230,
                  height: 230,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(colors: [goldLight.withValues(alpha: 0.35), goldLight.withValues(alpha: 0)]),
                  ),
                ),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white, height: 1.5),
                          ),
                          if (subtitle != null)
                            Text(subtitle!, style: TextStyle(fontSize: 13, color: Colors.white.withValues(alpha: 0.75))),
                        ],
                      ),
                    ),
                    ?trailing,
                  ],
                ),
                ?bottom,
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Round see-through button that sits on the green header.
class HeaderButton extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final String? tooltip;
  const HeaderButton({super.key, required this.child, this.onTap, this.tooltip});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(start: 8),
    child: Material(
      color: Colors.white.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: SizedBox(
          height: 42,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 11),
            child: Center(
              child: IconTheme(
                data: const IconThemeData(color: Colors.white, size: 21),
                child: child,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Fades and slides a widget in when it first appears. [index] staggers a list.
class FadeSlideIn extends StatefulWidget {
  final Widget child;
  final int index;
  const FadeSlideIn({super.key, required this.child, this.index = 0});
  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(milliseconds: 520));
  late final Animation<double> a = CurvedAnimation(parent: c, curve: Curves.easeOutCubic);

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: 40 + 70 * math.min(widget.index, 8)), () {
      if (mounted) c.forward();
    });
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: a,
    child: SlideTransition(
      position: Tween(begin: const Offset(0, 0.12), end: Offset.zero).animate(a),
      child: widget.child,
    ),
  );
}

/// Shrinks a little while pressed, like a real button.
class Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  const Pressable({super.key, required this.child, this.onTap});
  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool down = false;
  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTapDown: widget.onTap == null ? null : (_) => setState(() => down = true),
    onTapUp: widget.onTap == null ? null : (_) => setState(() => down = false),
    onTapCancel: () => setState(() => down = false),
    onTap: widget.onTap == null
        ? null
        : () {
            HapticFeedback.selectionClick();
            widget.onTap!();
          },
    child: AnimatedScale(scale: down ? 0.97 : 1, duration: const Duration(milliseconds: 120), curve: Curves.easeOut, child: widget.child),
  );
}

/// A number that counts up to its value, and glides to the new value when it changes.
class AnimatedNumber extends StatelessWidget {
  final double value;
  final String Function(double) format;
  final TextStyle style;
  const AnimatedNumber(this.value, {super.key, required this.format, required this.style});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: value * 0.97, end: value),
    duration: const Duration(milliseconds: 900),
    curve: Curves.easeOutCubic,
    builder: (_, v, _) => Text(format(v), style: style, maxLines: 1),
  );
}

/// Small line chart without axes. Draws itself from left to right.
class Sparkline extends StatelessWidget {
  final List<double> values;
  final Color color;
  final bool fill;
  const Sparkline(this.values, {super.key, required this.color, this.fill = false});
  @override
  Widget build(BuildContext context) {
    if (values.length < 2) return const SizedBox.shrink();
    return Directionality(
      textDirection: TextDirection.ltr,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 1100),
        curve: Curves.easeOutCubic,
        builder: (_, t, _) => CustomPaint(painter: _SparkPainter(values, color, fill, t), size: Size.infinite),
      ),
    );
  }
}

class _SparkPainter extends CustomPainter {
  final List<double> v;
  final Color color;
  final bool fill;
  final double t;
  _SparkPainter(this.v, this.color, this.fill, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final lo = v.reduce(math.min), hi = v.reduce(math.max);
    final span = (hi - lo) == 0 ? 1 : hi - lo;
    final pts = [
      for (var i = 0; i < v.length; i++) Offset(i / (v.length - 1) * size.width, 3 + (1 - (v[i] - lo) / span) * (size.height - 6)),
    ];
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      final p0 = pts[i - 1], p1 = pts[i];
      final mx = (p0.dx + p1.dx) / 2;
      path.cubicTo(mx, p0.dy, mx, p1.dy, p1.dx, p1.dy);
    }
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, -4, size.width * t, size.height + 8));
    if (fill) {
      final area = Path.from(path)
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color.withValues(alpha: 0.22), color.withValues(alpha: 0)],
          ).createShader(Offset.zero & size),
      );
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = fill ? 2.4 : 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SparkPainter o) => o.t != t || o.v != v || o.color != color;
}

/// Gold coloured rounded square, used as the icon for gold.
class GoldBadge extends StatelessWidget {
  final double size;
  const GoldBadge({super.key, this.size = 30});
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(size * 0.32),
      gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFF7D774), Color(0xFFC9962C)]),
    ),
  );
}

/// Picture (emoji) for a mandi item, matched on its English name.
String produceEmoji(String name) {
  final n = name.toLowerCase();
  for (final e in _produce) {
    if (e.$1.any(n.contains)) return e.$2;
  }
  return '🧺';
}

const _produce = <(List<String>, String)>[
  (['potato'], '🥔'),
  (['tomato'], '🍅'),
  (['green onion', 'spring onion'], '🌱'),
  (['onion'], '🧅'),
  (['garlic'], '🧄'),
  (['ginger'], '🫚'),
  (['chilli', 'chili', 'capsicum'], '🌶️'),
  (['shimla', 'bell pepper'], '🫑'),
  (['cauliflower', 'broccoli'], '🥦'),
  (['cabbage', 'spinach', 'lettuce', 'fenugreek', 'methi', 'mustard', 'saag'], '🥬'),
  (['coriander', 'mint', 'dhania', 'herb'], '🌿'),
  (['carrot'], '🥕'),
  (['radish', 'turnip', 'beet'], '🥕'),
  (['peas', 'bean', 'pea '], '🫛'),
  (['brinjal', 'eggplant'], '🍆'),
  (['cucumber', 'lady finger', 'okra', 'gourd', 'tinda', 'tori', 'zucchini', 'kaddu', 'arvi', 'colocasia'], '🥒'),
  (['pumpkin'], '🎃'),
  (['corn', 'maize'], '🌽'),
  (['mushroom'], '🍄'),
  (['lemon', 'lime'], '🍋'),
  (['kinnow', 'orange', 'musambi', 'malta', 'grapefruit', 'mandarin', 'persimmon'], '🍊'),
  (['apple'], '🍎'),
  (['banana'], '🍌'),
  (['guava', 'pear'], '🍐'),
  (['grape'], '🍇'),
  (['mango'], '🥭'),
  (['watermelon'], '🍉'),
  (['melon', 'papaya'], '🍈'),
  (['strawberry'], '🍓'),
  (['cherry', 'cherries'], '🍒'),
  (['peach', 'apricot', 'plum', 'loquat', 'lychee', 'jaman'], '🍑'),
  (['pineapple'], '🍍'),
  (['coconut'], '🥥'),
  (['pomegranate'], '🍎'),
  (['dates', 'khajoor'], '🌴'),
  (['kiwi'], '🥝'),
];

/// Round tinted bubble with the item's picture.
class ProduceAvatar extends StatelessWidget {
  final String name;
  final double size;
  const ProduceAvatar(this.name, {super.key, this.size = 44});
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final e = produceEmoji(name);
    final tint = _tints[e.hashCode % _tints.length];
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: dark ? tint.withValues(alpha: 0.16) : tint.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(size * 0.34),
      ),
      alignment: Alignment.center,
      child: Text(
        e,
        style: TextStyle(fontSize: size * 0.56, height: 1.1, fontFamily: 'Inter'),
      ),
    );
  }

  static const _tints = [Color(0xFF14804A), Color(0xFFC2410C), Color(0xFFB08A2A), Color(0xFFC42B2B), Color(0xFF7C3AED)];
}
