// Where every price comes from.
// Rule: international prices come from global APIs. Local Pakistani prices
// (sarafa tola rates, open market currency) come from local sources and are
// NEVER calculated from global prices. Global prices are used only as a
// sanity check to reject obviously wrong numbers.

import {
  htmlToText, findNear, findPairNear, numbersIn, plausible, intlPerTolaPkr, TOLA_GRAMS,
} from './extract.js';

export const CURRENCIES = [
  // code, names used on Pakistani rate pages
  ['USD', 'US\\s*Dollar|USD'],
  ['SAR', 'Saudi\\s*Riyal|SAR'],
  ['AED', 'U\\.?A\\.?E\\.?\\s*Dirham|Emirati\\s*Dirham|AED'],
  ['GBP', 'British\\s*Pound|UK\\s*Pound|Pound\\s*Sterling|GBP'],
  ['EUR', 'Euro|EUR'],
  ['CAD', 'Canadian\\s*Dollar|CAD'],
  ['AUD', 'Australian\\s*Dollar|AUD'],
  ['KWD', 'Kuwaiti\\s*Dinar|KWD'],
  ['QAR', 'Qatari\\s*Riyal|QAR'],
  ['OMR', 'Omani\\s*Riyal|OMR'],
  ['CNY', 'Chinese\\s*Yuan|CNY'],
  ['MYR', 'Malaysian\\s*Ringgit|MYR'],
  ['JPY', 'Japanese\\s*Yen|JPY'],
];

const UA = 'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130 Mobile Safari/537.36';

export async function getText(url, fetchImpl = fetch) {
  const res = await fetchImpl(url, {
    headers: { 'User-Agent': UA, Accept: 'text/html,application/json;q=0.9,*/*;q=0.8' },
    cf: { cacheTtl: 60 },
  });
  if (!res.ok) throw new Error(`${url} -> HTTP ${res.status}`);
  return res.text();
}

const entry = (v, src, extra = {}) => ({ v: Math.round(v * 100) / 100, src, t: Date.now(), ...extra });

// ---------- International (USD) ----------

async function yahoo(symbol, f) {
  const j = JSON.parse(await getText(`https://query1.finance.yahoo.com/v8/finance/chart/${encodeURIComponent(symbol)}?range=1d&interval=15m`, f));
  const p = j?.chart?.result?.[0]?.meta?.regularMarketPrice;
  if (!(p > 0)) throw new Error(`no price for ${symbol}`);
  return p;
}

/** Brent / WTI from Investify's crude page title: "Brent $91.49, WTI $83.08". */
export function parseCrude(text, which) {
  return findNear(text, new RegExp(`${which}\\s*\\$`), 10, 300, 30);
}
async function investifyCrude(which, f) {
  const v = parseCrude(htmlToText(await getText('https://www.investify.pk/crude-oil-price', f)), which);
  if (v == null) throw new Error('no crude price on page');
  return v;
}

async function stooq(symbol, f) {
  const csv = await getText(`https://stooq.com/q/l/?s=${symbol}&f=sd2t2ohlcv&h&e=csv`, f);
  const row = csv.trim().split('\n')[1]?.split(',');
  const close = parseFloat(row?.[6]);
  if (!(close > 0)) throw new Error(`no price for ${symbol}`);
  return close;
}

export const intlSources = [
  {
    id: 'XAU_USD', label: 'Gold (USD/oz)',
    tries: [
      ['gold-api.com', async (f) => JSON.parse(await getText('https://api.gold-api.com/price/XAU', f)).price],
      ['Yahoo Finance', (f) => yahoo('GC=F', f)],
      ['Stooq', (f) => stooq('xauusd', f)],
    ],
    range: [500, 20000],
  },
  {
    id: 'XAG_USD', label: 'Silver (USD/oz)',
    tries: [
      ['gold-api.com', async (f) => JSON.parse(await getText('https://api.gold-api.com/price/XAG', f)).price],
      ['Yahoo Finance', (f) => yahoo('SI=F', f)],
      ['Stooq', (f) => stooq('xagusd', f)],
    ],
    range: [5, 500],
  },
  {
    id: 'BRENT_USD', label: 'Brent crude (USD/barrel)',
    tries: [
      ['Yahoo Finance', (f) => yahoo('BZ=F', f)],
      ['Investify', (f) => investifyCrude('Brent', f)],
    ],
    range: [10, 300],
  },
  {
    id: 'WTI_USD', label: 'WTI crude (USD/barrel)',
    tries: [
      ['Yahoo Finance', (f) => yahoo('CL=F', f)],
      ['Investify', (f) => investifyCrude('WTI', f)],
    ],
    range: [10, 300],
  },
];

// ---------- Interbank currency (PKR per 1 unit) ----------

export async function interbank(f) {
  const tries = [
    ['ExchangeRate-API', async () => {
      const j = JSON.parse(await getText('https://open.er-api.com/v6/latest/PKR', f));
      if (j.result !== 'success') throw new Error('er-api failed');
      return j.rates; // units of X per 1 PKR
    }],
    ['Currency API', async () => {
      const j = JSON.parse(await getText('https://latest.currency-api.pages.dev/v1/currencies/pkr.json', f));
      return Object.fromEntries(Object.entries(j.pkr).map(([k, v]) => [k.toUpperCase(), v]));
    }],
  ];
  for (const [src, fn] of tries) {
    try {
      const perPkr = await fn();
      const out = {};
      for (const [code] of CURRENCIES) {
        const r = perPkr[code];
        if (r > 0) out[`FX_${code}`] = entry(1 / r, src);
      }
      if (out.FX_USD && out.FX_USD.v > 100 && out.FX_USD.v < 1000) return out;
    } catch (e) { /* try next */ }
  }
  return {};
}

// ---------- Local Pakistani sources ----------

export const LOCAL_GOLD_PAGES = [
  ['Gold.pk (Sarafa)', 'https://gold.pk/'],
  ['Hamariweb (Sarafa)', 'https://hamariweb.com/finance/gold_rate/'],
  ['UrduPoint (Sarafa)', 'https://www.urdupoint.com/business/gold-rates-in-pakistan.html'],
  ['Forex.pk (Sarafa)', 'https://www.forex.pk/gold-rates-in-pakistan.php'],
];

export const LOCAL_SILVER_PAGES = [
  ['Gold.pk (Sarafa)', 'https://gold.pk/'],
  ['Hamariweb (Sarafa)', 'https://hamariweb.com/finance/silver_rate/'],
  ['UrduPoint (Sarafa)', 'https://www.urdupoint.com/business/silver-rates-in-pakistan.html'],
];

export const OPEN_MARKET_PAGES = [
  ['Investify (Open market)', 'https://www.investify.pk/dollar-rate-in-pakistan'],
  ['Forex.pk (Open market)', 'https://www.forex.pk/open-market-rates.asp'],
  ['Hamariweb (Open market)', 'https://hamariweb.com/finance/forex/open_market_rates.aspx'],
  ['UrduPoint (Open market)', 'https://www.urdupoint.com/business/open-market-currency-rates.html'],
];

// Since July 2026 OGRA sets petrol/diesel prices DAILY. These pages republish
// the OGRA notification. Each entry: [name, url, which number after the label is today's price].
export const FUEL_PAGES = [
  ['OGRA via Investify', 'https://www.investify.pk/petrol-price-in-pakistan', 'first'],
  ['OGRA via PakWheels', 'https://www.pakwheels.com/petroleum-prices-in-pakistan', 'second'], // table: old price, new price
];

/** Read local 24K gold per tola and per 10 grams from a page's text. */
export function parseGold(text, refTola) {
  const lo = refTola ? refTola * 0.8 : 100000;
  const hi = refTola ? refTola * 1.3 : 3000000;
  const xp = findPairNear(text, /XAUP/, lo, hi, 60);
  const tola =
    (xp ? xp.buy : null) ??
    findNear(text, /24\s*K(arat)?[^0-9|]{0,40}(per\s*)?tola/, lo, hi) ??
    findNear(text, /tola[^0-9|]{0,30}24\s*K/, lo, hi) ??
    findNear(text, /(per|1)\s*tola/, lo, hi) ??
    findNear(text, /tola/, lo, hi);
  if (tola == null) return null;
  const g10lo = (lo * 10) / TOLA_GRAMS;
  const g10hi = (hi * 10) / TOLA_GRAMS;
  const g10 =
    findNear(text, /24\s*K(arat)?[^0-9|]{0,40}10\s*g(ram)?s?/, g10lo, g10hi) ??
    findNear(text, /10\s*g(ram)?s?/, g10lo, g10hi);
  return { tola, g10 };
}

export function parseSilver(text, refTola) {
  const lo = refTola ? refTola * 0.7 : 500;
  const hi = refTola ? refTola * 1.5 : 100000;
  const xp = findPairNear(text, /XAGP/, lo, hi, 60);
  const tola = (xp ? xp.buy : null) ?? findNear(text, /(per|1)\s*tola/, lo, hi) ?? findNear(text, /tola/, lo, hi);
  if (tola == null) return null;
  const g10 = findNear(text, /10\s*g(ram)?s?/, (lo * 10) / TOLA_GRAMS, (hi * 10) / TOLA_GRAMS);
  return { tola, g10 };
}

export function parseOpenMarket(text, interbankRates) {
  const out = {};
  for (const [code, names] of CURRENCIES) {
    const ref = interbankRates[`FX_${code}`]?.v;
    if (!ref) continue;
    const pair = findPairNear(text, new RegExp(`\\b(${names})\\b`), ref * 0.9, ref * 1.15);
    if (pair) out[code] = pair;
  }
  return out;
}

/** Numbers in [min,max] right after a label; pick the first or second one. */
function nthNear(text, label, which, min = 100, max = 800, window = 80) {
  const re = new RegExp(label.source, 'gi');
  let m;
  while ((m = re.exec(text))) {
    const nums = numbersIn(text.slice(m.index + m[0].length, m.index + window)).map((x) => x.n).filter((n) => n >= min && n <= max);
    const v = which === 'second' ? nums[1] : nums[0];
    if (v != null) return v;
  }
  return null;
}

export function parseFuel(text, which = 'first') {
  const petrol = nthNear(text, /Petrol\s*\(Super\)/, which) ?? nthNear(text, /Premier\s*Motor\s*Gasoline/, which);
  const diesel = nthNear(text, /High\s*Speed\s*Diesel/, which);
  return { petrol, diesel };
}

/** Try each page in turn; first one that parses wins. */
async function firstWorking(pages, parse, f, log) {
  for (const [src, url] of pages) {
    try {
      const result = parse(htmlToText(await getText(url, f)));
      if (result) return { src, result };
      log.push(`${src}: page loaded but no price found`);
    } catch (e) {
      log.push(`${src}: ${e.message}`);
    }
  }
  return null;
}

/**
 * Collect everything. Returns { rates, log }.
 * `f` is the fetch function (swappable in tests).
 */
export async function collectAll(f = fetch) {
  const log = [];
  const rates = {};

  // 1. International + interbank in parallel
  const intl = await Promise.all(intlSources.map(async (s) => {
    for (const [src, fn] of s.tries) {
      try {
        const v = Number(await fn(f));
        if (v >= s.range[0] && v <= s.range[1]) return [s.id, entry(v, src)];
        log.push(`${s.id} ${src}: out of range ${v}`);
      } catch (e) { log.push(`${s.id} ${src}: ${e.message}`); }
    }
    return null;
  }));
  for (const x of intl) if (x) rates[x[0]] = x[1];
  Object.assign(rates, await interbank(f));
  if (!rates.FX_USD) log.push('interbank: all sources failed');

  const usd = rates.FX_USD?.v;
  const goldRef = rates.XAU_USD && usd ? intlPerTolaPkr(rates.XAU_USD.v, usd) : null;
  const silverRef = rates.XAG_USD && usd ? intlPerTolaPkr(rates.XAG_USD.v, usd) : null;

  // 2. Local sources in parallel
  const [gold, silver, open, fuel] = await Promise.all([
    firstWorking(LOCAL_GOLD_PAGES, (t) => parseGold(t, goldRef), f, log),
    firstWorking(LOCAL_SILVER_PAGES, (t) => parseSilver(t, silverRef), f, log),
    firstWorking(OPEN_MARKET_PAGES, (t) => {
      const r = parseOpenMarket(t, rates);
      return r.USD ? r : null;
    }, f, log),
    (async () => {
      for (const [src, url, which] of FUEL_PAGES) {
        const got = await firstWorking([[src, url]], (t) => {
          const r = parseFuel(t, which);
          return r.petrol && r.diesel ? r : null;
        }, f, log);
        if (got) return got;
      }
      return null;
    })(),
  ]);

  if (gold) {
    rates.GOLD_TOLA_24K = entry(gold.result.tola, gold.src);
    if (gold.result.g10) rates.GOLD_10G_24K = entry(gold.result.g10, gold.src);
  }
  if (silver) {
    rates.SILVER_TOLA = entry(silver.result.tola, silver.src);
    if (silver.result.g10) rates.SILVER_10G = entry(silver.result.g10, silver.src);
  }
  if (open) {
    for (const [code, p] of Object.entries(open.result)) {
      rates[`OPEN_${code}`] = entry((p.buy + p.sell) / 2, open.src, { buy: p.buy, sell: p.sell });
    }
  }
  if (fuel) {
    rates.PETROL = entry(fuel.result.petrol, fuel.src);
    rates.DIESEL = entry(fuel.result.diesel, fuel.src);
  }
  return { rates, log };
}

export { plausible };
