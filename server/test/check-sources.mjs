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
if (missing.length) { console.log('Missing essential prices: ' + missing); process.exit(1); }
