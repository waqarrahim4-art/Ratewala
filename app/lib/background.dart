// Background work (Android): refresh prices about every hour,
// update the home screen widget, and fire price alerts.
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:home_widget/home_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import 'data.dart';
import 'format.dart';
import 'l10n.dart';
import 'state.dart';

const _task = 'ratewala_refresh';
final _notes = FlutterLocalNotificationsPlugin();

@pragma('vm:entry-point')
void backgroundDispatcher() {
  Workmanager().executeTask((task, _) async {
    try {
      final p = await Api.fetch();
      final sp = await SharedPreferences.getInstance();
      final lang = sp.getString('lang') ?? 'en';
      await updateHomeWidget(p, lang);
      await checkAlerts(p, lang, sp);
    } catch (_) {
      // No internet: try again next time.
    }
    return true;
  });
}

Future<void> initBackground() async {
  if (kIsWeb) return;
  await _notes.initialize(
    settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
  );
  await Workmanager().initialize(backgroundDispatcher);
  await Workmanager().registerPeriodicTask(
    _task,
    _task,
    frequency: const Duration(hours: 1),
    constraints: Constraints(networkType: NetworkType.connected),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
  );
}

Future<void> requestNotificationPermission() async {
  await _notes
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
      ?.requestNotificationsPermission();
}

Future<void> checkAlerts(Prices p, String lang, SharedPreferences sp) async {
  final alerts = AppState.loadAlerts(sp);
  var changed = false;
  for (final a in alerts) {
    final v = p.v(a.rateId);
    if (!a.active || v == null || !a.hit(v)) continue;
    a.active = false; // fire once
    changed = true;
    final name = tr(alertableRates[a.rateId] ?? a.rateId, lang);
    await _notes.show(
      id: a.id.hashCode,
      title: '${tr('alert_hit', lang)}: $name',
      body: '$name ${tr('now', lang)} ${money(v, lang, usd: a.rateId.endsWith('_USD'))}',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails('alerts', 'Price alerts', importance: Importance.high, priority: Priority.high),
      ),
    );
  }
  if (changed) await sp.setString('alerts', jsonEncode(alerts.map((a) => a.toJson()).toList()));
}

/// Sends the latest numbers to the Android home screen widget.
Future<void> updateHomeWidget(Prices p, String lang) async {
  String m(double? v) => v == null ? '—' : money(v, 'en', symbol: false);
  await Future.wait([
    HomeWidget.saveWidgetData('gold_label', '${tr('gold_24k', lang)} (${tr('tola', lang)})'),
    HomeWidget.saveWidgetData('gold_value', m(p.goldTola24)),
    HomeWidget.saveWidgetData('usd_label', '${tr('USD', lang)} (${tr('open_market', lang)})'),
    HomeWidget.saveWidgetData('usd_value', m(p.pkrPer('USD'))),
    HomeWidget.saveWidgetData('petrol_label', tr('petrol', lang)),
    HomeWidget.saveWidgetData('petrol_value', m(p.v('PETROL'))),
    HomeWidget.saveWidgetData('updated', '${tr('updated', lang)} ${timeOfDay(p.updatedAt)}'),
  ]);
  await HomeWidget.updateWidget(androidName: 'RateWidgetProvider', qualifiedAndroidName: 'pk.ratewala.rate_wala.RateWidgetProvider');
}
