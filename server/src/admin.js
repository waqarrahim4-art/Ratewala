// Simple admin page: lets the owner type a price by hand
// (petrol/diesel on announcement day, or when a website breaks).

const esc = (s) => String(s ?? '').replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));

export const EDITABLE = [
  ['PETROL', 'Petrol (Rs/litre)'],
  ['DIESEL', 'High speed diesel (Rs/litre)'],
  ['GOLD_TOLA_24K', 'Gold 24K per tola (Rs)'],
  ['GOLD_10G_24K', 'Gold 24K per 10 gram (Rs)'],
  ['SILVER_TOLA', 'Silver per tola (Rs)'],
  ['SILVER_10G', 'Silver per 10 gram (Rs)'],
  ['OPEN_USD', 'Open market US Dollar (buy/sell)'],
  ['OPEN_SAR', 'Open market Saudi Riyal (buy/sell)'],
  ['OPEN_AED', 'Open market UAE Dirham (buy/sell)'],
  ['OPEN_GBP', 'Open market UK Pound (buy/sell)'],
];

export function adminPage(latest, log) {
  const rows = Object.entries(latest.rates || {}).sort().map(([id, e]) => {
    const t = new Date(e.t).toLocaleString('en-PK', { timeZone: 'Asia/Karachi' });
    const bs = e.buy ? ` (buy ${e.buy} / sell ${e.sell})` : '';
    return `<tr><td>${esc(id)}</td><td><b>${esc(e.v)}</b>${esc(bs)}</td><td>${esc(e.src)}</td><td>${esc(t)}</td></tr>`;
  }).join('');
  const opts = EDITABLE.map(([id, l]) => `<option value="${id}">${esc(l)}</option>`).join('');
  const problems = log?.problems?.length ? `<ul>${log.problems.map((p) => `<li>${esc(p)}</li>`).join('')}</ul>` : '<p>None</p>';
  return `<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Rate Wala admin</title>
<style>body{font-family:system-ui,sans-serif;max-width:760px;margin:auto;padding:16px;background:#fafaf7;color:#1b1b1b}
input,select,button{font-size:16px;padding:8px;margin:4px 0;width:100%;box-sizing:border-box}
button{background:#0f6b4f;color:#fff;border:0;border-radius:6px}.row{display:flex;gap:8px}
table{border-collapse:collapse;width:100%;font-size:14px}td{border-bottom:1px solid #ddd;padding:6px}
fieldset{border:1px solid #ccc;border-radius:8px;margin:12px 0}</style></head><body>
<h1>Rate Wala admin</h1>
<fieldset><legend>Set a price by hand</legend>
<form method="post"><input type="password" name="key" placeholder="Admin password" required>
<select name="id">${opts}</select>
<input name="v" inputmode="decimal" placeholder="Price (for currency: average)">
<div class="row"><input name="buy" inputmode="decimal" placeholder="Buy (optional)"><input name="sell" inputmode="decimal" placeholder="Sell (optional)"></div>
<button name="action" value="set">Save price</button>
<button name="action" value="clear" style="background:#8a3b12">Remove my manual price</button>
</form></fieldset>
<fieldset><legend>Fetch prices now</legend><form method="post"><input type="password" name="key" placeholder="Admin password" required>
<button name="action" value="refresh">Refresh now</button></form></fieldset>
<h2>Problems in last run</h2>${problems}
<h2>Current prices</h2><table>${rows}</table></body></html>`;
}
