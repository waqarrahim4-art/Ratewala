import { test } from 'node:test';
import assert from 'node:assert/strict';
import { htmlToText, findNear, findPairNear, intlPerTolaPkr } from '../src/extract.js';
import { parseCrude, parseGold, parseSilver, parseOpenMarket, parseFuel, collectAll } from '../src/sources.js';
import worker, { mergeRates, updateHistory } from '../src/index.js';
import { parseAmisChanges, mergeMandi, splitName } from '../src/mandi.js';

const goldHtml = `<table><tr><th>Gold</th><th>Price</th></tr>
<tr><td>24K per Tola</td><td>Rs. 4,52,300</td></tr>
<tr><td>24K per 10 Gram</td><td>Rs. 3,87,780</td></tr>
<tr><td>22K per Tola</td><td>Rs. 4,14,600</td></tr>
<tr><td>Updated 30-11-2026</td></tr></table>`;

test('parseGold reads local 24K tola and 10g', () => {
  const r = parseGold(htmlToText(goldHtml), 440000);
  assert.equal(r.tola, 452300);
  assert.equal(r.g10, 387780);
});

test('parseGold rejects numbers far from reality', () => {
  assert.equal(parseGold(htmlToText('<td>per tola</td><td>12,000</td>'), 440000), null);
});

test('parseSilver', () => {
  const r = parseSilver(htmlToText('<td>Silver per tola</td><td>Rs 5,320</td><td>10 gram</td><td>4,561</td>'), 5000);
  assert.deepEqual(r, { tola: 5320, g10: 4561 });
});

test('open market buy/sell pairs', () => {
  const html = '<tr><td>US Dollar</td><td>USD</td><td>282.10</td><td>283.60</td></tr><tr><td>Saudi Riyal</td><td>SAR</td><td>74.90</td><td>75.60</td></tr>';
  const r = parseOpenMarket(htmlToText(html), { FX_USD: { v: 281 }, FX_SAR: { v: 74.9 } });
  assert.deepEqual(r.USD, { buy: 282.1, sell: 283.6 });
  assert.deepEqual(r.SAR, { buy: 74.9, sell: 75.6 });
});

test('fuel: Investify style (current price first)', () => {
  const t = htmlToText('<div>Petrol (Super)</div><div>Rs 313.00</div><div>per litre</div><div>+2.00 was Rs 311.00</div><div>High Speed Diesel</div><div>Rs 341.00</div><div>was Rs 342.00</div>');
  assert.deepEqual(parseFuel(t, 'first'), { petrol: 313, diesel: 341 });
});

test('fuel: PakWheels table (old, new)', () => {
  const t = htmlToText('<tr><td>Petrol (Super)</td><td>PKR 311.0</td><td></td><td>PKR 313.0</td><td>2</td></tr><tr><td>High Speed Diesel</td><td>PKR 342.0</td><td></td><td>PKR 341.0</td><td>1</td></tr>');
  assert.deepEqual(parseFuel(t, 'second'), { petrol: 313, diesel: 341 });
});

test('intl per tola', () => {
  assert.ok(Math.abs(intlPerTolaPkr(2000, 280) - 2000 / 31.1035 * 11.6638 * 280) < 0.01);
});

test('findPairNear / findNear basics', () => {
  assert.equal(findNear('price per tola 2026 is 300,000', /tola/, 100000, 500000), 300000);
  assert.equal(findPairNear('Euro 300 301', /Euro/, 250, 350).sell, 301);
});

test('mergeRates keeps old values, overrides win until source changes', () => {
  const prev = { A: { v: 1, src: 's', t: 1, changedAt: 1 }, B: { v: 5, src: 's', t: 1, changedAt: 1 } };
  const m1 = mergeRates(prev, { A: { v: 1, src: 's', t: 10 } }, { A: { v: 9, t: 5 } }, 10);
  assert.equal(m1.A.v, 9); // override newer than last change
  assert.equal(m1.B.v, 5); // kept from before
  const m2 = mergeRates(m1, { A: { v: 2, src: 's', t: 20 } }, { A: { v: 9, t: 5 } }, 20);
  assert.equal(m2.A.v, 2); // source changed after override
  const m3 = mergeRates({ P: { v: 3, src: 'Rate Wala team', t: 1 } }, {}, {}, 30);
  assert.equal(m3.P, undefined); // cleared manual price disappears
});

test('updateHistory keeps one row per day', () => {
  let h = updateHistory([], { A: { v: 1 } }, Date.UTC(2026, 10, 1, 3));
  h = updateHistory(h, { A: { v: 2 } }, Date.UTC(2026, 10, 1, 9));
  h = updateHistory(h, { A: { v: 3 } }, Date.UTC(2026, 10, 2, 9));
  assert.deepEqual(h.map((x) => [x.d, x.r.A]), [['2026-11-01', 2], ['2026-11-02', 3]]);
});

// ---- end to end with fake internet ----
function fakeFetch(map) {
  return async (url) => {
    for (const [k, body] of Object.entries(map)) {
      if (url.includes(k)) return new Response(body);
    }
    return new Response('nope', { status: 404 });
  };
}

const fakeNet = {
  'gold-api.com/price/XAU': JSON.stringify({ price: 2650 }),
  'gold-api.com/price/XAG': JSON.stringify({ price: 31 }),
  'BZ%3DF': JSON.stringify({ chart: { result: [{ meta: { regularMarketPrice: 73.1 } }] } }),
  'CL%3DF': JSON.stringify({ chart: { result: [{ meta: { regularMarketPrice: 69.4 } }] } }),
  'open.er-api.com': JSON.stringify({ result: 'success', rates: { USD: 1 / 280.5, SAR: 1 / 74.7, AED: 1 / 76.4, GBP: 1 / 355 } }),
  'hamariweb.com/finance/gold_rate': goldHtml.replace('4,52,300', '2,82,000').replace('3,87,780', '2,41,770'),
  'hamariweb.com/finance/silver_rate': '<td>per tola</td><td>3,390</td>',
  'forex.pk/open-market-rates': '<tr><td>US Dollar</td><td>282.10</td><td>283.60</td></tr>',
  'amis.pk': '<table><tr><td>Lahore</td><td>Potato Fresh</td><td>4300</td><td>4800</td><td>-500</td></tr><tr><td>Lahore</td><td>Banana(DOZEN)</td><td>140</td><td>138</td><td>+2</td></tr></table>',
  'investify.pk/petrol': '<div>Petrol (Super)</div><div>Rs 262.59</div><div>High Speed Diesel</div><div>Rs 270.15</div>',
};

test('collectAll with fake internet', async () => {
  const { rates, log } = await collectAll(fakeFetch(fakeNet));
  assert.equal(rates.XAU_USD.v, 2650);
  assert.equal(rates.FX_USD.v, 280.5);
  assert.equal(rates.GOLD_TOLA_24K.v, 282000);
  assert.equal(rates.GOLD_TOLA_24K.src, 'Hamariweb (Sarafa)');
  assert.equal(rates.SILVER_TOLA.v, 3390);
  assert.equal(rates.OPEN_USD.sell, 283.6);
  assert.equal(rates.PETROL.v, 262.59);
  assert.equal(rates.BRENT_USD.v, 73.1);
  assert.ok(Array.isArray(log));
});

test('worker endpoints', async () => {
  const store = new Map();
  const env = {
    ADMIN_KEY: 'secret',
    RATES: {
      async get(k, t) { const v = store.get(k); return v == null ? null : t === 'json' ? JSON.parse(v) : v; },
      async put(k, v) { store.set(k, v); },
    },
  };
  const realFetch = globalThis.fetch;
  globalThis.fetch = fakeFetch(fakeNet);
  try {
    const jobs = [];
    await worker.scheduled({}, env, { waitUntil: (p) => jobs.push(p) });
    await Promise.all(jobs);
  } finally { globalThis.fetch = realFetch; }

  const res = await worker.fetch(new Request('https://x/v1/prices'), env, {});
  const body = await res.json();
  assert.equal(body.rates.GOLD_TOLA_24K.v, 282000);

  const form = new FormData();
  form.set('key', 'secret'); form.set('id', 'PETROL'); form.set('v', '255.5'); form.set('action', 'set');
  const r2 = await worker.fetch(new Request('https://x/admin', { method: 'POST', body: form }), env, {});
  assert.equal(r2.status, 303);
  const b2 = await (await worker.fetch(new Request('https://x/v1/prices'), env, {})).json();
  assert.equal(b2.rates.PETROL.v, 255.5);
  assert.equal(b2.rates.PETROL.src, 'Rate Wala team');

  const bad = new FormData(); bad.set('key', 'nope'); bad.set('id', 'PETROL'); bad.set('v', '1');
  assert.equal((await worker.fetch(new Request('https://x/admin', { method: 'POST', body: bad }), env, {})).status, 403);

  const h = await (await worker.fetch(new Request('https://x/v1/history?days=7&ids=FX_USD'), env, {})).json();
  assert.equal(h.days.length, 1);
  assert.deepEqual(Object.keys(h.days[0].r), ['FX_USD']);
});

test('gold.pk ticker row (bid/ask per tola)', () => {
  const t = htmlToText('<td>Gold Rates</td><td>XAUP</td><td>408800</td><td>409800</td><td>Silver Rates</td><td>XAGP</td><td>6774</td><td>6794</td><td>as on Sunday 6th of December 2026</td>');
  assert.equal(parseGold(t, 395000).tola, 408800);
  assert.equal(parseSilver(t, 4800).tola, 6774);
});

test('open market rejects a wide, wrong buy/sell pair', () => {
  const t = htmlToText('<td>US Dollar</td><td>280.90</td><td>305.90</td><td>US Dollar</td><td>281.20</td><td>282.70</td>');
  assert.deepEqual(parseOpenMarket(t, { FX_USD: { v: 276 } }).USD, { buy: 281.2, sell: 282.7 });
});

test('crude from page title', () => {
  const t = htmlToText('<title>Crude Oil Price Today: Brent $91.49, WTI $83.08 | In PKR</title>');
  assert.equal(parseCrude(t, 'Brent'), 91.49);
  assert.equal(parseCrude(t, 'WTI'), 83.08);
});

test('open market: Investify dollar table', () => {
  const t = htmlToText('<p>Today one US dollar sells for Rs 280.90 in the open market, and dealers buy it at Rs 277.55.</p><table><tr><td>US Dollar</td><td>USD /PKR</td><td>277.55</td><td>280.90</td><td>276.35</td></tr><tr><td>Saudi Riyal SAR /PKR</td><td>74.10</td><td>74.80</td><td>73.62</td></tr></table>');
  const r = parseOpenMarket(t, { FX_USD: { v: 276.35 }, FX_SAR: { v: 73.62 } });
  assert.deepEqual(r.USD, { buy: 277.55, sell: 280.9 });
  assert.deepEqual(r.SAR, { buy: 74.1, sell: 74.8 });
});

const amisHtml = `<table><tr><th>City</th><th>Commodity</th><th>Today's FQP/Average Price</th><th>Yesterday's FQP/Average Price</th><th>Change in Price</th><th>Price Direction</th></tr>
<tr><td>Lahore</td><td>Potato Fresh</td><td>4300</td><td>4800</td><td>-500</td><td><img></td></tr>
<tr><td>Lahore</td><td>Lady Finger/Okra (بھنڈی توری)</td><td>20500</td><td>19500</td><td>+1000</td><td></td></tr>
<tr><td>Gujranwala</td><td>Brinjal</td><td>7650</td><td>6950</td><td>+700</td><td></td></tr>
<tr><td>Lahore</td><td>Kinnow (100Pcs)</td><td>1900</td><td>2000</td><td>-100</td><td></td></tr></table>`;

test('AMIS daily change rows', () => {
  const rows = parseAmisChanges(htmlToText(amisHtml));
  assert.equal(rows.length, 4);
  assert.deepEqual(rows[0], { city: 'Lahore', item: 'Potato Fresh', today: 4300, yesterday: 4800 });
  assert.equal(rows[2].city, 'Gujranwala');
});

test('mandi merge: per kg, Urdu names, keeps unchanged items', () => {
  const rows = parseAmisChanges(htmlToText(amisHtml));
  const m1 = mergeMandi(null, rows, Date.UTC(2026, 11, 6, 6));
  assert.deepEqual(m1.cities.Lahore['Potato Fresh'], { v: 43, prev: 48, unit: 'kg', ur: 'آلو (نیا)', d: '2026-12-06' });
  assert.equal(m1.cities.Lahore['Lady Finger/Okra'].ur, 'بھنڈی توری');
  assert.equal(m1.cities.Lahore['Kinnow'].unit, '100pcs');
  assert.equal(m1.cities.Lahore['Kinnow'].v, 1900);
  const m2 = mergeMandi(m1, [{ city: 'Lahore', item: 'Onion', today: 9500, yesterday: 9000 }], Date.UTC(2026, 11, 7, 6));
  assert.equal(m2.cities.Lahore['Potato Fresh'].v, 43); // kept
  assert.equal(m2.cities.Lahore.Onion.ur, 'پیاز');
  const m3 = mergeMandi(m2, [], Date.UTC(2026, 11, 30, 6));
  assert.deepEqual(m3.cities, {}); // old items dropped
});

test('splitName', () => {
  assert.deepEqual(splitName('Garlic (China)'), { en: 'Garlic (China)', ur: null });
});

test('worker serves mandi', async () => {
  const store = new Map();
  const env = { RATES: { async get(k, t) { const v = store.get(k); return v == null ? null : t === 'json' ? JSON.parse(v) : v; }, async put(k, v) { store.set(k, v); } } };
  const realFetch = globalThis.fetch;
  globalThis.fetch = fakeFetch(fakeNet);
  try { const jobs = []; await worker.scheduled({}, env, { waitUntil: (p) => jobs.push(p) }); await Promise.all(jobs); }
  finally { globalThis.fetch = realFetch; }
  const m = await (await worker.fetch(new Request('https://x/v1/mandi'), env, {})).json();
  assert.equal(m.cities.Lahore['Potato Fresh'].v, 43);
  assert.equal(m.cities.Lahore.Banana.unit, 'dozen');
});
