// Pure helper functions for reading prices out of web pages.
// No network here, so they can be unit tested.

export const TOLA_GRAMS = 11.6638;
export const OZ_GRAMS = 31.1035;

/** Turn an HTML page into plain text with one space between words. */
export function htmlToText(html) {
  return html
    .replace(/<script[\s\S]*?<\/script>/gi, ' ')
    .replace(/<style[\s\S]*?<\/style>/gi, ' ')
    .replace(/<\/(td|th|tr|div|p|li|span|h\d)>/gi, ' | ')
    .replace(/<[^>]+>/g, ' ')
    .replace(/&nbsp;/g, ' ')
    .replace(/&amp;/g, '&')
    .replace(/&#8360;|&#x20a8;/gi, 'Rs')
    .replace(/\s+/g, ' ');
}

/** All numbers in a piece of text, e.g. "Rs. 2,85,300.50" -> 285300.5 */
export function numbersIn(text) {
  const out = [];
  const re = /\d[\d,]*(?:\.\d+)?/g;
  let m;
  while ((m = re.exec(text))) {
    const n = parseFloat(m[0].replace(/,/g, ''));
    if (!Number.isNaN(n)) out.push({ n, at: m.index });
  }
  return out;
}

/**
 * Find a price near a keyword. Looks at the text after each keyword match
 * (window chars) and returns the first number inside [min, max].
 * The range is a sanity filter only (to skip dates, phone numbers etc.);
 * the value itself always comes from the page.
 */
export function findNear(text, keyword, min, max, window = 160) {
  const re = keyword instanceof RegExp ? new RegExp(keyword.source, 'gi') : new RegExp(keyword, 'gi');
  let m;
  while ((m = re.exec(text))) {
    const slice = text.slice(m.index, m.index + window);
    for (const { n } of numbersIn(slice.slice(m[0].length))) {
      if (n >= min && n <= max) return n;
    }
  }
  return null;
}

/** Like findNear but returns the first two numbers in range (e.g. buying, selling). */
export function findPairNear(text, keyword, min, max, window = 120) {
  const re = keyword instanceof RegExp ? new RegExp(keyword.source, 'gi') : new RegExp(keyword, 'gi');
  let m;
  while ((m = re.exec(text))) {
    const slice = text.slice(m.index + m[0].length, m.index + window);
    const nums = numbersIn(slice).map((x) => x.n).filter((n) => n >= min && n <= max);
    // Buy and sell sit next to each other and differ by only a few percent.
    for (let i = 0; i + 1 < nums.length; i++) {
      const a = nums[i], b = nums[i + 1];
      if (Math.max(a, b) / Math.min(a, b) <= 1.04) return { buy: Math.min(a, b), sell: Math.max(a, b) };
    }
  }
  return null;
}

/** Is local value within a plausible band around a reference? Used only to reject garbage. */
export function plausible(value, reference, low = 0.8, high = 1.3) {
  if (value == null) return false;
  if (reference == null) return true;
  return value >= reference * low && value <= reference * high;
}

/** International price per tola in PKR (for comparison/premium only). */
export function intlPerTolaPkr(usdPerOz, pkrPerUsd) {
  return (usdPerOz / OZ_GRAMS) * TOLA_GRAMS * pkrPerUsd;
}

/** Pakistan date (YYYY-MM-DD) for a timestamp. */
export function pkDate(ms) {
  return new Date(ms + 5 * 3600 * 1000).toISOString().slice(0, 10);
}
