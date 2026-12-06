// Mandi (wholesale market) prices for vegetables and fruits.
// Source: AMIS, Directorate of Agriculture (Economics & Marketing) Punjab.
// Its "Daily Price Change" page lists, per city, each item whose price moved:
//   City | Item | today's price | yesterday's price | change
// Prices are Rs per 100 kg (or per dozen / per 100 pieces when the name says so).
// Items that did not change keep their last known value in our store.

import { getText } from './sources.js';
import { htmlToText, pkDate } from './extract.js';

export const AMIS_URL = 'http://www.amis.pk/Daily%20Market%20Changes.aspx';
const KEEP_DAYS = 10; // drop items not seen for this long

/** Unit of an AMIS item and how to turn its price into that unit. */
export function unitOf(name) {
  if (/\(\s*DOZEN\s*\)/i.test(name)) return { unit: 'dozen', div: 1 };
  if (/\(\s*100\s*Pcs\s*\)/i.test(name)) return { unit: '100pcs', div: 1 };
  return { unit: 'kg', div: 100 };
}

/** "Lady Finger/Okra (بھنڈی توری)" -> { en: 'Lady Finger/Okra', ur: 'بھنڈی توری' } */
export function splitName(name) {
  const ur = name.match(/\(([^)]*[؀-ۿ][^)]*)\)/)?.[1]?.trim();
  const en = name
    .replace(/\(([^)]*[؀-ۿ][^)]*)\)/, '')
    .replace(/\(\s*(DOZEN|100\s*Pcs)\s*\)/i, '') // unit is kept separately
    .replace(/\s+/g, ' ')
    .trim();
  return { en, ur: ur || null };
}

// Urdu names for common items AMIS lists in English only.
const URDU = {
  'Potato Fresh': 'آلو (نیا)', 'Potato Store': 'آلو (سٹور)', 'Potato Sugar free': 'آلو (شوگر فری)',
  Onion: 'پیاز', Tomato: 'ٹماٹر', 'Garlic': 'لہسن', 'Ginger': 'ادرک', Spinach: 'پالک', Brinjal: 'بینگن',
  Cauliflower: 'پھول گوبھی', Cabbage: 'بند گوبھی', Peas: 'مٹر', Turnip: 'شلجم', Radish: 'مولی', Carrot: 'گاجر',
  'Carrot China': 'گاجر (چائنہ)', 'Tinda Desi': 'ٹینڈے', Pumpkin: 'کدو (حلوہ)', 'Green Chilli': 'ہری مرچ',
  'Lemon': 'لیموں', 'Cucumber': 'کھیرا', Mongray: 'مونگرے', Apple: 'سیب', Banana: 'کیلا', Guava: 'امرود',
  Kinnow: 'کینو', Orange: 'مالٹا', Musambi: 'موسمی', Grapefruit: 'چکوترا', Pomegranate: 'انار', Grapes: 'انگور',
  Mango: 'آم', Dates: 'کھجور', Papaya: 'پپیتا', Loquat: 'لوکاٹ', 'Green Onion': 'ہرا پیاز', Mint: 'پودینہ',
  Coriander: 'دھنیا', Fenugreek: 'میتھی', 'Red Chilli Whole': 'لال مرچ', Persimmon: 'جاپانی پھل',
};
export function urduFor(en) {
  if (URDU[en]) return URDU[en];
  const base = Object.keys(URDU).find((k) => en.startsWith(k + ' ') || en.startsWith(k + '('));
  return base ? URDU[base] : null;
}

/** Parse AMIS daily change rows from page text. */
export function parseAmisChanges(text) {
  text = '| ' + text;
  const rows = [];
  const re = /\|\s*([A-Z][A-Za-z().\s]{1,30}?)\s*\|\s*([^|]{2,60}?)\s*\|\s*(\d{1,7})\s*\|\s*(\d{1,7})\s*\|\s*([+-]?\d{1,7})\s*\|/g;
  let m;
  while ((m = re.exec(text))) {
    const [, city, item, today, yest, change] = m;
    const t = +today, y = +yest, c = +change;
    if (Math.abs(t - y - c) > 1) continue; // must add up, else not a data row
    rows.push({ city: city.trim(), item: item.trim(), today: t, yesterday: y });
    re.lastIndex = m.index + m[0].length - 1; // rows share the "|" separator
  }
  return rows;
}

/**
 * Merge today's rows into the stored mandi data.
 * Store shape: { updatedAt, cities: { Lahore: { "Potato Fresh": { v, prev, unit, ur, d } } } }
 * v and prev are per unit (Rs/kg for most items).
 */
export function mergeMandi(store, rows, now = Date.now()) {
  const d = pkDate(now);
  const cities = structuredClone(store?.cities ?? {});
  for (const r of rows) {
    const { unit, div } = unitOf(r.item);
    const { en, ur } = splitName(r.item);
    const key = en;
    (cities[r.city] ??= {})[key] = {
      v: Math.round((r.today / div) * 100) / 100,
      prev: Math.round((r.yesterday / div) * 100) / 100,
      unit,
      ur: ur ?? urduFor(en),
      d,
    };
  }
  // forget items not reported for a long time
  const cutoff = pkDate(now - KEEP_DAYS * 86400000);
  for (const c of Object.keys(cities)) {
    for (const k of Object.keys(cities[c])) if (cities[c][k].d < cutoff) delete cities[c][k];
    if (!Object.keys(cities[c]).length) delete cities[c];
  }
  return { updatedAt: rows.length ? now : store?.updatedAt ?? 0, src: 'AMIS Punjab (Agriculture Dept.)', cities };
}

export async function fetchMandiRows(f = fetch) {
  return parseAmisChanges(htmlToText(await getText(AMIS_URL, f)));
}
