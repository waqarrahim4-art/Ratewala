// SAMPLE prices used only when no server address is set (design previews).
// These are NOT real rates; the app shows a clear "sample" banner with them.
import 'dart:math';

import 'data.dart';

final _now = DateTime.now().millisecondsSinceEpoch;

String get sampleJson => '''
{"updatedAt": $_now, "rates": {
 "XAU_USD": {"v": 4000, "src": "gold-api.com", "t": $_now},
 "XAG_USD": {"v": 50, "src": "gold-api.com", "t": $_now},
 "BRENT_USD": {"v": 65.2, "src": "Yahoo Finance", "t": $_now},
 "WTI_USD": {"v": 61.4, "src": "Yahoo Finance", "t": $_now},
 "FX_USD": {"v": 281.2, "src": "ExchangeRate-API", "t": $_now},
 "FX_SAR": {"v": 74.95, "src": "ExchangeRate-API", "t": $_now},
 "FX_AED": {"v": 76.55, "src": "ExchangeRate-API", "t": $_now},
 "FX_GBP": {"v": 371.4, "src": "ExchangeRate-API", "t": $_now},
 "FX_EUR": {"v": 325.8, "src": "ExchangeRate-API", "t": $_now},
 "FX_CAD": {"v": 201.3, "src": "ExchangeRate-API", "t": $_now},
 "FX_AUD": {"v": 183.6, "src": "ExchangeRate-API", "t": $_now},
 "FX_KWD": {"v": 917.2, "src": "ExchangeRate-API", "t": $_now},
 "FX_QAR": {"v": 77.2, "src": "ExchangeRate-API", "t": $_now},
 "FX_OMR": {"v": 730.4, "src": "ExchangeRate-API", "t": $_now},
 "FX_CNY": {"v": 39.6, "src": "ExchangeRate-API", "t": $_now},
 "FX_MYR": {"v": 66.9, "src": "ExchangeRate-API", "t": $_now},
 "FX_JPY": {"v": 1.86, "src": "ExchangeRate-API", "t": $_now},
 "OPEN_USD": {"v": 282.85, "buy": 282.1, "sell": 283.6, "src": "Forex.pk (Open market)", "t": $_now},
 "OPEN_SAR": {"v": 75.25, "buy": 74.9, "sell": 75.6, "src": "Forex.pk (Open market)", "t": $_now},
 "OPEN_AED": {"v": 77.1, "buy": 76.75, "sell": 77.45, "src": "Forex.pk (Open market)", "t": $_now},
 "OPEN_GBP": {"v": 374.0, "buy": 372.5, "sell": 375.5, "src": "Forex.pk (Open market)", "t": $_now},
 "OPEN_EUR": {"v": 327.9, "buy": 326.8, "sell": 329.0, "src": "Forex.pk (Open market)", "t": $_now},
 "GOLD_TOLA_24K": {"v": 430000, "src": "Hamariweb (Sarafa)", "t": $_now},
 "GOLD_10G_24K": {"v": 368660, "src": "Hamariweb (Sarafa)", "t": $_now},
 "SILVER_TOLA": {"v": 5350, "src": "Hamariweb (Sarafa)", "t": $_now},
 "SILVER_10G": {"v": 4587, "src": "Hamariweb (Sarafa)", "t": $_now},
 "PETROL": {"v": 265.45, "src": "Rate Wala team", "t": $_now},
 "DIESEL": {"v": 275.10, "src": "Rate Wala team", "t": $_now}
},
"prev": {"d": "yesterday", "r": {"GOLD_TOLA_24K": 427500, "OPEN_USD": 282.95, "SILVER_TOLA": 5300, "XAU_USD": 3985, "PETROL": 265.45, "DIESEL": 275.10, "BRENT_USD": 65.9}}
}
''';

List<HistoryPoint> sampleHistory(String id, int days) {
  final rnd = Random(id.hashCode);
  final base = switch (id) {
    'GOLD_TOLA_24K' => 430000.0,
    'SILVER_TOLA' => 5350.0,
    'XAU_USD' => 4000.0,
    'OPEN_USD' => 282.85,
    'PETROL' => 265.45,
    'DIESEL' => 275.1,
    'BRENT_USD' => 65.2,
    _ => 100.0,
  };
  final today = DateTime.now();
  var v = base * 0.97;
  return [
    for (var i = days - 1; i >= 0; i--)
      HistoryPoint(today.subtract(Duration(days: i)), v = i == 0 ? base : v * (1 + (rnd.nextDouble() - 0.45) * 0.012)),
  ];
}
