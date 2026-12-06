// Price data: models, server calls, offline cache, and the maths.
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'config.dart';
import 'sample_data.dart';

const double tolaGrams = 11.6638;
const double ozGrams = 31.1035;
const double mashaGrams = tolaGrams / 12;
const double rattiGrams = mashaGrams / 8;

const currencyCodes = ['USD', 'SAR', 'AED', 'GBP', 'EUR', 'CAD', 'AUD', 'KWD', 'QAR', 'OMR', 'CNY', 'MYR', 'JPY'];

const Map<String, String> currencyFlags = {
  'USD': '🇺🇸',
  'SAR': '🇸🇦',
  'AED': '🇦🇪',
  'GBP': '🇬🇧',
  'EUR': '🇪🇺',
  'CAD': '🇨🇦',
  'AUD': '🇦🇺',
  'KWD': '🇰🇼',
  'QAR': '🇶🇦',
  'OMR': '🇴🇲',
  'CNY': '🇨🇳',
  'MYR': '🇲🇾',
  'JPY': '🇯🇵',
  'PKR': '🇵🇰',
};

class Rate {
  final double v;
  final double? buy;
  final double? sell;
  final String src;
  final DateTime t;
  const Rate({required this.v, this.buy, this.sell, required this.src, required this.t});

  factory Rate.fromJson(Map<String, dynamic> j) => Rate(
    v: (j['v'] as num).toDouble(),
    buy: (j['buy'] as num?)?.toDouble(),
    sell: (j['sell'] as num?)?.toDouble(),
    src: j['src'] as String? ?? '',
    t: DateTime.fromMillisecondsSinceEpoch((j['t'] as num).toInt()),
  );
}

class Prices {
  final DateTime updatedAt;
  final Map<String, Rate> rates;
  final Map<String, double> prev; // yesterday's values
  final bool sample;
  const Prices({required this.updatedAt, required this.rates, this.prev = const {}, this.sample = false});

  factory Prices.fromJson(Map<String, dynamic> j, {bool sample = false}) {
    final rates = <String, Rate>{};
    (j['rates'] as Map<String, dynamic>? ?? {}).forEach((k, v) => rates[k] = Rate.fromJson(v));
    final prev = <String, double>{};
    final p = j['prev'];
    if (p is Map && p['r'] is Map) {
      (p['r'] as Map).forEach((k, v) => prev[k as String] = (v as num).toDouble());
    }
    return Prices(
      updatedAt: DateTime.fromMillisecondsSinceEpoch((j['updatedAt'] as num? ?? 0).toInt()),
      rates: rates,
      prev: prev,
      sample: sample,
    );
  }

  Rate? operator [](String id) => rates[id];
  double? v(String id) => rates[id]?.v;

  /// Change since yesterday in percent, or null.
  double? changePct(String id) {
    final now = v(id), before = prev[id];
    if (now == null || before == null || before == 0) return null;
    return (now - before) / before * 100;
  }

  // ----- Gold & silver -----
  double? get goldTola24 => v('GOLD_TOLA_24K');
  double? get gold10g24 => v('GOLD_10G_24K') ?? (goldTola24 == null ? null : goldTola24! / tolaGrams * 10);

  /// Lower karat from the LOCAL 24K rate (by purity), never from the global price.
  double? goldTolaKarat(int karat) => goldTola24 == null ? null : goldTola24! * karat / 24;
  double? goldPerGram(int karat) => goldTola24 == null ? null : goldTola24! / tolaGrams * karat / 24;

  double? get silverTola => v('SILVER_TOLA');
  double? get silver10g => v('SILVER_10G') ?? (silverTola == null ? null : silverTola! / tolaGrams * 10);

  /// International price converted to Rs per tola (for comparison only).
  double? intlTola(String metal) {
    final usdOz = v(metal == 'gold' ? 'XAU_USD' : 'XAG_USD');
    final usd = v('FX_USD');
    if (usdOz == null || usd == null) return null;
    return usdOz / ozGrams * tolaGrams * usd;
  }

  /// How much higher (or lower) the local price is than the international one, in %.
  static double? premium(double? local, double? intl) {
    if (local == null || intl == null || intl == 0) return null;
    return (local - intl) / intl * 100;
  }

  // ----- Currency -----
  /// Rupees for 1 unit. Prefers open market (average of buy/sell) when asked.
  double? pkrPer(String code, {bool open = true}) {
    if (code == 'PKR') return 1;
    if (open) {
      final o = rates['OPEN_$code'];
      if (o != null) return o.v;
    }
    return v('FX_$code');
  }

  double? convert(double amount, String from, String to, {bool open = true}) {
    final a = pkrPer(from, open: open), b = pkrPer(to, open: open);
    if (a == null || b == null || b == 0) return null;
    return amount * a / b;
  }
}

class HistoryPoint {
  final DateTime d;
  final double v;
  HistoryPoint(this.d, this.v);
}

class Api {
  static const _cacheKey = 'prices_cache_v1';

  static Future<Prices?> loadCached() async {
    final sp = await SharedPreferences.getInstance();
    final s = sp.getString(_cacheKey);
    if (s == null) return null;
    try {
      return Prices.fromJson(jsonDecode(s));
    } catch (_) {
      return null;
    }
  }

  /// Gets fresh prices from our server and saves them for offline use.
  static Future<Prices> fetch() async {
    if (apiBase.isEmpty) return Prices.fromJson(jsonDecode(sampleJson), sample: true);
    final res = await http.get(Uri.parse('$apiBase/v1/prices')).timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) throw Exception('Server error ${res.statusCode}');
    final body = utf8.decode(res.bodyBytes);
    final p = Prices.fromJson(jsonDecode(body));
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_cacheKey, body);
    return p;
  }

  /// Last [days] daily values for several rates at once (for small charts).
  static Future<Map<String, List<double>>> historyMany(List<String> ids, int days) async {
    if (apiBase.isEmpty) {
      return {for (final id in ids) id: sampleHistory(id, days).map((e) => e.v).toList()};
    }
    final res = await http.get(Uri.parse('$apiBase/v1/history?days=$days&ids=${ids.join(',')}')).timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) throw Exception('Server error ${res.statusCode}');
    final j = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    final out = {for (final id in ids) id: <double>[]};
    for (final row in (j['days'] as List)) {
      final r = row['r'] as Map;
      for (final id in ids) {
        final v = r[id];
        if (v != null) out[id]!.add((v as num).toDouble());
      }
    }
    return out;
  }

  static Future<List<HistoryPoint>> history(String id, int days) async {
    if (apiBase.isEmpty) return sampleHistory(id, days);
    final res = await http.get(Uri.parse('$apiBase/v1/history?days=$days&ids=$id')).timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) throw Exception('Server error ${res.statusCode}');
    final j = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    final out = <HistoryPoint>[];
    for (final row in (j['days'] as List)) {
      final v = (row['r'] as Map)[id];
      if (v != null) out.add(HistoryPoint(DateTime.parse(row['d']), (v as num).toDouble()));
    }
    return out;
  }
}

// ----- Zakat -----
class ZakatResult {
  final double total, nisab, due;
  bool get payable => total >= nisab;
  ZakatResult(this.total, this.nisab, this.due);
}

/// Silver-based nisab (52.5 tola), common in Pakistan.
ZakatResult zakat({
  required Prices p,
  double goldTola = 0,
  int goldKarat = 24,
  double silverTola = 0,
  double cash = 0,
  double business = 0,
  double receivable = 0,
  double debts = 0,
}) {
  final goldValue = goldTola * (p.goldTolaKarat(goldKarat) ?? 0);
  final silverValue = silverTola * (p.silverTola ?? 0);
  final total = (goldValue + silverValue + cash + business + receivable - debts).clamp(0, double.infinity).toDouble();
  final nisab = 52.5 * (p.silverTola ?? 0);
  final due = total >= nisab && nisab > 0 ? total * 0.025 : 0.0;
  return ZakatResult(total, nisab, due);
}

/// Grams for a weight in a traditional unit.
double toGrams(double w, String unit) => switch (unit) {
  'tola' => w * tolaGrams,
  'masha' => w * mashaGrams,
  'ratti' => w * rattiGrams,
  _ => w,
};

// ----- Mandi (wholesale vegetables & fruits) -----
class MandiItem {
  final String name; // English
  final String? ur; // Urdu name if known
  final double v; // today, per unit
  final double? prev; // yesterday, per unit
  final String unit; // kg | dozen | 100pcs
  final String d; // date reported (YYYY-MM-DD)
  MandiItem(this.name, this.ur, this.v, this.prev, this.unit, this.d);

  double? get changePct => prev == null || prev == 0 ? null : (v - prev!) / prev! * 100;
}

class MandiData {
  final DateTime updatedAt;
  final String src;
  final Map<String, List<MandiItem>> cities;
  final bool sample;
  MandiData(this.updatedAt, this.src, this.cities, {this.sample = false});

  factory MandiData.fromJson(Map<String, dynamic> j, {bool sample = false}) {
    final cities = <String, List<MandiItem>>{};
    (j['cities'] as Map<String, dynamic>? ?? {}).forEach((city, items) {
      final list = <MandiItem>[];
      (items as Map<String, dynamic>).forEach((name, e) {
        list.add(MandiItem(name, e['ur'], (e['v'] as num).toDouble(), (e['prev'] as num?)?.toDouble(), e['unit'] ?? 'kg', e['d'] ?? ''));
      });
      list.sort((a, b) => a.name.compareTo(b.name));
      cities[city] = list;
    });
    return MandiData(
      DateTime.fromMillisecondsSinceEpoch((j['updatedAt'] as num? ?? 0).toInt()),
      j['src'] as String? ?? 'AMIS Punjab',
      cities,
      sample: sample,
    );
  }

  /// Cities sorted with the biggest markets first.
  List<String> get cityNames {
    const big = ['Lahore', 'Rawalpindi', 'Faisalabad', 'Multan', 'Gujranwala', 'Sialkot', 'Sargodha', 'Bahawalpur', 'Sahiwal', 'Okara'];
    final names = cities.keys.toList();
    names.sort((a, b) {
      final ia = big.indexOf(a), ib = big.indexOf(b);
      if (ia != -1 || ib != -1) return (ia == -1 ? 99 : ia).compareTo(ib == -1 ? 99 : ib);
      return a.compareTo(b);
    });
    return names;
  }
}

class MandiApi {
  static const _cacheKey = 'mandi_cache_v1';

  static Future<MandiData?> loadCached() async {
    final s = (await SharedPreferences.getInstance()).getString(_cacheKey);
    if (s == null) return null;
    try {
      return MandiData.fromJson(jsonDecode(s));
    } catch (_) {
      return null;
    }
  }

  static Future<MandiData> fetch() async {
    if (apiBase.isEmpty) return MandiData.fromJson(jsonDecode(sampleMandiJson), sample: true);
    final res = await http.get(Uri.parse('$apiBase/v1/mandi')).timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) throw Exception('Server error ${res.statusCode}');
    final body = utf8.decode(res.bodyBytes);
    final m = MandiData.fromJson(jsonDecode(body));
    await (await SharedPreferences.getInstance()).setString(_cacheKey, body);
    return m;
  }
}
