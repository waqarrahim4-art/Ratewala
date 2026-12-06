import 'package:flutter_test/flutter_test.dart';
import 'package:rate_wala/data.dart';
import 'package:rate_wala/format.dart';

Prices sample() => Prices.fromJson({
      'updatedAt': 0,
      'rates': {
        'XAU_USD': {'v': 4000, 'src': 'x', 't': 0},
        'XAG_USD': {'v': 50, 'src': 'x', 't': 0},
        'FX_USD': {'v': 280, 'src': 'x', 't': 0},
        'FX_SAR': {'v': 74.5, 'src': 'x', 't': 0},
        'OPEN_USD': {'v': 282, 'buy': 281, 'sell': 283, 'src': 'x', 't': 0},
        'GOLD_TOLA_24K': {'v': 430000, 'src': 'x', 't': 0},
        'SILVER_TOLA': {'v': 5000, 'src': 'x', 't': 0},
      },
      'prev': {'d': '2026-11-29', 'r': {'GOLD_TOLA_24K': 425000}},
    });

void main() {
  test('Pakistani number grouping', () {
    expect(groupPk(430000), '4,30,000');
    expect(groupPk(12345678), '1,23,45,678');
    expect(groupPk(999), '999');
    expect(groupPk(282.5, decimals: 2), '282.50');
    expect(money(430000, 'en'), 'Rs 4,30,000');
  });

  test('karat prices come from LOCAL 24K rate', () {
    final p = sample();
    expect(p.goldTolaKarat(22), closeTo(430000 * 22 / 24, 0.01));
    expect(p.gold10g24, closeTo(430000 / 11.6638 * 10, 0.01));
  });

  test('international per tola and premium', () {
    final p = sample();
    final intl = p.intlTola('gold')!;
    expect(intl, closeTo(4000 / 31.1035 * 11.6638 * 280, 0.01));
    expect(Prices.premium(430000, intl)!, closeTo((430000 - intl) / intl * 100, 1e-9));
  });

  test('change since yesterday', () {
    expect(sample().changePct('GOLD_TOLA_24K'), closeTo(5000 / 425000 * 100, 1e-9));
    expect(sample().changePct('FX_USD'), isNull);
  });

  test('currency converter', () {
    final p = sample();
    expect(p.convert(100, 'USD', 'PKR'), 28200); // open market
    expect(p.convert(100, 'USD', 'PKR', open: false), 28000); // interbank
    expect(p.convert(282, 'PKR', 'USD'), closeTo(1, 1e-9));
    expect(p.convert(1, 'USD', 'SAR', open: false), closeTo(280 / 74.5, 1e-9));
  });

  test('zakat uses silver nisab 52.5 tola', () {
    final p = sample();
    final small = zakat(p: p, cash: 100000);
    expect(small.nisab, 52.5 * 5000);
    expect(small.payable, isFalse);
    final big = zakat(p: p, goldTola: 2, goldKarat: 22, cash: 500000, debts: 100000);
    final total = 2 * 430000 * 22 / 24 + 500000 - 100000;
    expect(big.total, closeTo(total, 0.01));
    expect(big.due, closeTo(total * 0.025, 0.01));
  });

  test('weight units', () {
    expect(toGrams(1, 'tola'), 11.6638);
    expect(toGrams(12, 'masha'), closeTo(11.6638, 1e-9));
    expect(toGrams(96, 'ratti'), closeTo(11.6638, 1e-9));
  });

  test('world market closed on weekends', () {
    expect(globalMarketClosed(DateTime.utc(2026, 12, 6, 12)), isTrue); // Sunday noon
    expect(globalMarketClosed(DateTime.utc(2026, 12, 5, 12)), isTrue); // Saturday
    expect(globalMarketClosed(DateTime.utc(2026, 12, 6, 23, 30)), isFalse); // Sunday night, reopened
    expect(globalMarketClosed(DateTime.utc(2026, 12, 4, 12)), isFalse); // Friday midday
  });
}
