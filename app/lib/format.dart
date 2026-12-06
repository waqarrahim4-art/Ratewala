// Number and time formatting.
import 'package:intl/intl.dart';

import 'l10n.dart';

/// Pakistani style grouping: 4,30,000
String groupPk(double v, {int decimals = 0}) {
  final neg = v < 0;
  final fixed = v.abs().toStringAsFixed(decimals);
  final parts = fixed.split('.');
  var s = parts[0];
  if (s.length > 3) {
    final last3 = s.substring(s.length - 3);
    var rest = s.substring(0, s.length - 3);
    final groups = <String>[];
    while (rest.length > 2) {
      groups.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) groups.insert(0, rest);
    s = '${groups.join(',')},$last3';
  }
  return '${neg ? '-' : ''}$s${parts.length > 1 ? '.${parts[1]}' : ''}';
}

/// "Rs 4,30,000" or "$4,000.00". Small numbers keep 2 decimals.
String money(double v, String lang, {bool usd = false, bool symbol = true}) {
  final dec = v.abs() < 1000 ? 2 : 0;
  if (usd) return '\$${NumberFormat('#,##0.00').format(v)}';
  final n = groupPk(v, decimals: dec);
  if (!symbol) return n;
  return lang == 'ur' ? '$n ${tr('rs', lang)}' : 'Rs $n';
}

// Wrapped in left-to-right marks so '+0.58%' doesn't flip in Urdu.
String pct(double v) => '\u200E${v >= 0 ? '+' : ''}${v.toStringAsFixed(2)}%\u200E';

String timeOfDay(DateTime t) => DateFormat('d MMM, h:mm a').format(t);

String ago(DateTime t, String lang) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 2) return tr('just_now', lang);
  if (d.inMinutes < 60) return '${d.inMinutes} ${tr('mins_ago', lang)}';
  if (d.inHours < 48) return '${d.inHours} ${tr('hours_ago', lang)}';
  return '${d.inDays} ${tr('days_ago', lang)}';
}

/// Global gold, silver and oil markets close from Friday ~22:00 UTC to Sunday ~23:00 UTC.
/// During that time the international price is Friday's closing price.
bool globalMarketClosed([DateTime? now]) {
  final u = (now ?? DateTime.now()).toUtc();
  if (u.weekday == DateTime.saturday) return true;
  if (u.weekday == DateTime.friday && u.hour >= 22) return true;
  if (u.weekday == DateTime.sunday && u.hour < 23) return true;
  return false;
}
