// Runs the real price collection against the live internet and prints results.
// Used by the "Check price sources" GitHub workflow.
import { collectAll } from '../src/sources.js';

const { rates, log } = await collectAll();
console.log('=== Prices found ===');
for (const [id, e] of Object.entries(rates).sort()) {
  console.log(`${id.padEnd(16)} ${String(e.v).padStart(12)}${e.buy ? ` (buy ${e.buy} / sell ${e.sell})` : ''}  <- ${e.src}`);
}
console.log('\n=== Problems ===');
for (const l of log) console.log('- ' + l);
const must = ['XAU_USD', 'XAG_USD', 'FX_USD'];
const missing = must.filter((m) => !rates[m]);
if (missing.length) { console.log("Missing essential prices: " + missing); process.exitCode = 1; }

// Mandi (AMIS Punjab)
import { fetchMandiRows, mergeMandi } from '../src/mandi.js';
try {
  const rows = await fetchMandiRows();
  const m = mergeMandi(null, rows);
  console.log(`\n=== Mandi: ${rows.length} rows, ${Object.keys(m.cities).length} cities ===`);
  for (const [city, items] of Object.entries(m.cities).slice(0, 3)) {
    console.log(city + ': ' + Object.entries(items).slice(0, 6).map(([k, e]) => `${k}${e.ur ? ` (${e.ur})` : ''} Rs ${e.v}/${e.unit}`).join(', '));
  }
} catch (e) { console.log('Mandi failed: ' + e.message); }
