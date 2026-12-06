// Debug helper: loads candidate pages (same normal request as the server makes)
// and prints the text near a keyword, so we can see how each page shows prices.
import { htmlToText } from '../src/extract.js';
import { getText } from '../src/sources.js';

for (const spec of process.argv.slice(2)) {
  const [url, ...kws] = spec.split('|');
  try {
    const body = await getText(url);
    if (kws[0] === 'LINKS') {
      const links = [...new Set([...body.matchAll(/href=["']([^"']+)["']/gi)].map((m) => m[1]))];
      console.log(`\n##### LINKS ${url}\n` + links.join('\n'));
      continue;
    }
    const t = body.includes('<') ? htmlToText(body) : body;
    console.log(`\n##### OK ${url} len=${body.length}`);
    const re = new RegExp(kws.join("|"), "gi");
    let m, n = 0;
    while ((m = re.exec(t)) && n < 6) {
      console.log('  …' + t.slice(Math.max(0, m.index - 80), m.index + 700));
      n++;
      re.lastIndex = m.index + 700;
    }
    if (!n) console.log('  [keyword not found] ' + t.slice(0, 2500));
  } catch (e) {
    console.log(`\n##### FAIL ${url} ${e.message}`);
  }
}
