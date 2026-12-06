// Rate Wala price server (Cloudflare Worker).
// Every 15 minutes it collects prices and saves them; phones read /v1/prices.

import { collectAll } from './sources.js';
import { pkDate } from './extract.js';
import { adminPage } from './admin.js';
import { fetchMandiRows, mergeMandi } from './mandi.js';

const HISTORY_DAYS = 400;
const MANUAL_SRC = 'Rate Wala team';

const json = (data, status = 200, maxAge = 60) => new Response(JSON.stringify(data), {
  status,
  headers: {
    'Content-Type': 'application/json; charset=utf-8',
    'Access-Control-Allow-Origin': '*',
    'Cache-Control': `public, max-age=${maxAge}`,
  },
});

async function getJson(env, key, fallback) {
  return (await env.RATES.get(key, 'json')) ?? fallback;
}

/**
 * Merge freshly collected rates into the previous ones.
 * - Sources that failed this run keep their last good value (with its old time).
 * - changedAt records when a value last actually changed.
 * - A manual override wins until a source reports a change newer than the override.
 */
export function mergeRates(prev, fresh, overrides, now = Date.now()) {
  const out = { ...prev };
  for (const id of Object.keys(out)) {
    if (out[id].src === MANUAL_SRC && !overrides[id]) delete out[id];
  }
  for (const [id, e] of Object.entries(fresh)) {
    const old = prev[id];
    const same = old && old.v === e.v && old.buy === e.buy && old.sell === e.sell && old.src === e.src;
    out[id] = { ...e, changedAt: same ? (old.changedAt ?? old.t) : now };
  }
  for (const [id, o] of Object.entries(overrides)) {
    const cur = out[id];
    if (!cur || cur.src === MANUAL_SRC || (cur.changedAt ?? 0) <= o.t) {
      out[id] = { ...o, src: MANUAL_SRC, changedAt: o.t };
    }
  }
  return out;
}

export function updateHistory(history, rates, now = Date.now()) {
  const d = pkDate(now);
  const r = Object.fromEntries(Object.entries(rates).map(([k, e]) => [k, e.v]));
  const h = history.filter((x) => x.d !== d);
  h.push({ d, r });
  h.sort((a, b) => (a.d < b.d ? -1 : 1));
  return h.slice(-HISTORY_DAYS);
}

async function refresh(env) {
  const [latest, overrides, history] = await Promise.all([
    getJson(env, 'latest', { rates: {} }),
    getJson(env, 'overrides', {}),
    getJson(env, 'history', []),
  ]);
  const [{ rates: fresh, log }, mandiRows] = await Promise.all([
    collectAll(),
    fetchMandiRows().catch((e) => { return { error: e.message }; }),
  ]);
  if (Array.isArray(mandiRows)) {
    const mandi = mergeMandi(await getJson(env, 'mandi', null), mandiRows);
    await env.RATES.put('mandi', JSON.stringify(mandi));
    if (!mandiRows.length) log.push('mandi: AMIS page loaded but no rows found');
  } else {
    log.push(`mandi: ${mandiRows.error}`);
  }
  const rates = mergeRates(latest.rates, fresh, overrides);
  const now = Date.now();
  await Promise.all([
    env.RATES.put('latest', JSON.stringify({ updatedAt: now, rates })),
    env.RATES.put('history', JSON.stringify(updateHistory(history, rates, now))),
    env.RATES.put('log', JSON.stringify({ at: now, found: Object.keys(fresh), problems: log })),
  ]);
  return { found: Object.keys(fresh).length, problems: log };
}

function previousDay(history) {
  const today = pkDate(Date.now());
  const older = history.filter((x) => x.d < today);
  return older.length ? older[older.length - 1] : null;
}

async function handle(request, env, ctx) {
  const url = new URL(request.url);
  const path = url.pathname.replace(/\/+$/, '') || '/';

  if (request.method === 'OPTIONS') {
    return new Response(null, { headers: { 'Access-Control-Allow-Origin': '*', 'Access-Control-Allow-Headers': '*' } });
  }

  if (path === '/v1/prices') {
    const [latest, history] = await Promise.all([
      getJson(env, 'latest', { updatedAt: 0, rates: {} }),
      getJson(env, 'history', []),
    ]);
    const prev = previousDay(history);
    return json({ ...latest, prev: prev ? { d: prev.d, r: prev.r } : null });
  }

  if (path === '/v1/mandi') {
    return json(await getJson(env, 'mandi', { updatedAt: 0, cities: {} }), 200, 300);
  }

  if (path === '/v1/history') {
    const days = Math.min(parseInt(url.searchParams.get('days') || '30', 10) || 30, HISTORY_DAYS);
    const ids = url.searchParams.get('ids')?.split(',').filter(Boolean);
    const history = (await getJson(env, 'history', [])).slice(-days);
    const out = ids
      ? history.map((x) => ({ d: x.d, r: Object.fromEntries(ids.filter((i) => i in x.r).map((i) => [i, x.r[i]])) }))
      : history;
    return json({ days: out }, 200, 600);
  }

  // ----- Admin (password protected) -----
  const keyOk = (k) => env.ADMIN_KEY && k === env.ADMIN_KEY;

  if (path === '/admin' && request.method === 'GET') {
    const [latest, log] = await Promise.all([getJson(env, 'latest', { rates: {} }), getJson(env, 'log', null)]);
    return new Response(adminPage(latest, log), { headers: { 'Content-Type': 'text/html; charset=utf-8' } });
  }

  if (path === '/admin' && request.method === 'POST') {
    const form = await request.formData();
    if (!keyOk(form.get('key'))) return new Response('Wrong admin password', { status: 403 });
    const overrides = await getJson(env, 'overrides', {});
    const action = form.get('action');
    if (action === 'refresh') {
      const r = await refresh(env);
      return new Response(`Refreshed. Found ${r.found} prices.\n\nProblems:\n${r.problems.join('\n')}`, { headers: { 'Content-Type': 'text/plain; charset=utf-8' } });
    }
    const id = String(form.get('id') || '').trim().toUpperCase();
    if (!/^[A-Z0-9_]{2,30}$/.test(id)) return new Response('Bad rate id', { status: 400 });
    if (action === 'clear') {
      delete overrides[id];
    } else {
      const v = parseFloat(form.get('v'));
      if (!(v > 0)) return new Response('Enter a price', { status: 400 });
      const buy = parseFloat(form.get('buy'));
      const sell = parseFloat(form.get('sell'));
      overrides[id] = { v, t: Date.now(), ...(buy > 0 ? { buy } : {}), ...(sell > 0 ? { sell } : {}) };
    }
    await env.RATES.put('overrides', JSON.stringify(overrides));
    // Apply immediately so phones see it.
    const latest = await getJson(env, 'latest', { rates: {} });
    const rates = mergeRates(latest.rates, {}, overrides);
    if (action === 'clear' && latest.rates[id]?.src === MANUAL_SRC) delete rates[id];
    await env.RATES.put('latest', JSON.stringify({ updatedAt: Date.now(), rates }));
    return Response.redirect(new URL('/admin?saved=' + id, url).toString(), 303);
  }

  if (path === '/') return json({ app: 'Rate Wala', endpoints: ['/v1/prices', '/v1/history?days=30', '/v1/mandi'] });
  return json({ error: 'not found' }, 404);
}

export default {
  fetch: handle,
  async scheduled(event, env, ctx) {
    ctx.waitUntil(refresh(env));
  },
};
