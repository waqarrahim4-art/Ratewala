// App-wide state: language, theme, prices, alerts.
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'background.dart';
import 'data.dart';

class PriceAlert {
  final String id;
  final String rateId;
  final bool above;
  final double target;
  bool active;
  PriceAlert({required this.id, required this.rateId, required this.above, required this.target, this.active = true});

  Map<String, dynamic> toJson() => {'id': id, 'rateId': rateId, 'above': above, 'target': target, 'active': active};
  factory PriceAlert.fromJson(Map<String, dynamic> j) => PriceAlert(
        id: j['id'],
        rateId: j['rateId'],
        above: j['above'],
        target: (j['target'] as num).toDouble(),
        active: j['active'] ?? true,
      );

  bool hit(double value) => above ? value >= target : value <= target;
}

/// Rates people can set alerts on, with their name key in l10n.
const alertableRates = <String, String>{
  'GOLD_TOLA_24K': 'gold_24k',
  'SILVER_TOLA': 'silver_tola',
  'OPEN_USD': 'USD',
  'OPEN_SAR': 'SAR',
  'OPEN_AED': 'AED',
  'OPEN_GBP': 'GBP',
  'PETROL': 'petrol',
  'DIESEL': 'diesel',
  'XAU_USD': 'intl_gold',
  'BRENT_USD': 'brent',
};

class AppState extends ChangeNotifier {
  String? lang; // null until chosen on first launch
  ThemeMode themeMode = ThemeMode.system;
  Prices? prices;
  bool loading = false;
  bool offline = false;
  List<PriceAlert> alerts = [];

  bool get urdu => lang == 'ur';

  Future<void> init() async {
    final sp = await SharedPreferences.getInstance();
    lang = sp.getString('lang');
    themeMode = ThemeMode.values[sp.getInt('theme') ?? 0];
    alerts = loadAlerts(sp);
    prices = await Api.loadCached();
    notifyListeners();
    refresh();
  }

  static List<PriceAlert> loadAlerts(SharedPreferences sp) {
    try {
      return (jsonDecode(sp.getString('alerts') ?? '[]') as List).map((e) => PriceAlert.fromJson(e)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> refresh() async {
    loading = true;
    notifyListeners();
    try {
      prices = await Api.fetch();
      offline = false;
      if (!kIsWeb) await updateHomeWidget(prices!, lang ?? 'en');
    } catch (_) {
      offline = true;
    }
    loading = false;
    notifyListeners();
  }

  Future<void> setLang(String l) async {
    lang = l;
    (await SharedPreferences.getInstance()).setString('lang', l);
    notifyListeners();
    if (!kIsWeb && prices != null) await updateHomeWidget(prices!, l);
  }

  Future<void> setTheme(ThemeMode m) async {
    themeMode = m;
    (await SharedPreferences.getInstance()).setInt('theme', m.index);
    notifyListeners();
  }

  Future<void> _saveAlerts() async {
    (await SharedPreferences.getInstance()).setString('alerts', jsonEncode(alerts.map((a) => a.toJson()).toList()));
    notifyListeners();
  }

  Future<void> addAlert(PriceAlert a) async {
    alerts.add(a);
    await _saveAlerts();
    if (!kIsWeb) await requestNotificationPermission();
  }

  Future<void> removeAlert(String id) async {
    alerts.removeWhere((a) => a.id == id);
    await _saveAlerts();
  }

  Future<void> toggleAlert(String id, bool on) async {
    alerts.firstWhere((a) => a.id == id).active = on;
    await _saveAlerts();
  }
}
