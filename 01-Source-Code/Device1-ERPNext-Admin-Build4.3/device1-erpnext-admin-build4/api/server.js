'use strict';
/* Freddy Fazbear's Pizzeria API. No dependencies; data lives in one JSON file (DATA_DIR/db.json). */
const http = require('http'), fs = require('fs'), path = require('path');
const PORT = +process.env.PORT || 4000;
const DATA = process.env.DATA_DIR || path.join(__dirname, 'data');
const SEED = process.env.SEED_DIR || path.join(__dirname, 'seed');
const DB_FILE = path.join(DATA, 'db.json');
const VAT_RATE = 0.12; // Philippine standard VAT. Change here if your rate differs.
fs.mkdirSync(DATA, { recursive: true });

/* ---------- Seed data (menu + inventory definitions come from the mounted ./data folder) ---------- */
function readSeed(name) {
  try {
    const j = JSON.parse(fs.readFileSync(path.join(SEED, name), 'utf8'));
    return Array.isArray(j) ? j : (j.data || j.items || j.message || []);
  } catch (e) { console.warn('Seed file not read:', name, '-', e.message); return []; }
}
const menu = readSeed('menu_items.json').map(r => ({
  item_code: r.item_code, item_name: r.item_name,
  item_group: String(r.item_group || '').toLowerCase(),
  selling_price_in_php: Number(r.selling_price_in_php ?? r.standard_rate ?? 0),
  item_description: r.item_description || r.description || '',
  image: r.image || r.image_url || ''
})).filter(r => r.item_code);
const menuByCode = Object.fromEntries(menu.map(m => [m.item_code, m]));
const invDefs = readSeed('inventory_items.json').map(r => ({
  item_code: r.item_code || r.code || r.name || r.item_name,
  item_name: r.item_name || r.name || r.item_code,
  uom: r.uom || r.stock_uom || r.unit || '',
  category: r.category || r.item_group || r.group || 'Other',
  stock_qty: Number(r.stock_qty ?? r.actual_qty ?? r.qty ?? r.quantity ?? r.stock ?? 0),
  reorder_level: Number(r.reorder_level ?? r.reorder_qty ?? r.reorder_point ?? r.min_stock ?? 0)
})).filter(r => r.item_code);
console.log(`Loaded ${menu.length} menu items and ${invDefs.length} inventory items`);

/* ---------- Persistence ---------- */
let db = { seq: 0, orders: [], availability: {}, inventory: {}, employees: [], empSeq: 0, restocks: [], restockSeq: 0 };
try { db = { ...db, ...JSON.parse(fs.readFileSync(DB_FILE, 'utf8')) }; } catch (e) { console.log('Starting with a fresh database'); }
function save() {
  const tmp = DB_FILE + '.tmp';
  fs.writeFileSync(tmp, JSON.stringify(db));
  fs.renameSync(tmp, DB_FILE);
}

/* ---------- Recipes, stock and the ERPNext Stock Entry queue ---------- */
const recipes = (() => { try { return JSON.parse(fs.readFileSync(path.join(SEED, 'recipes.json'), 'utf8')); } catch (e) { return {}; } })();
const round3 = n => Math.round(n * 1000) / 1000;
const stockOf = c => db.inventory[c] ?? invDefs.find(i => i.item_code === c)?.stock_qty ?? 0;
function enqueue(kind, order_no, items, rates) {
  if (!erp.enabled || !items.length) return;
  (db.erpQueue = db.erpQueue || []).push({ kind, order_no, items, rates, ref: 'RST-' + kind.toUpperCase() + '-' + (order_no || 'X') + '-' + Date.now(), attempts: 0 });
}
function deductStock(o) { // runs once, when an order is paid
  if (o.sample || o.stock_used) return;
  const need = {};
  for (const l of o.items) for (const [c, q] of Object.entries(recipes[l.item_code] || {})) need[c] = (need[c] || 0) + q * l.qty;
  o.stock_used = {};
  for (const c in need) { const take = Math.min(stockOf(c), round3(need[c])); if (take > 0) { db.inventory[c] = round3(stockOf(c) - take); o.stock_used[c] = take; } }
  enqueue('issue', o.order_no, Object.entries(o.stock_used).map(([item_code, qty]) => ({ item_code, qty })));
}
function restoreStock(o) { // void: put the ingredients back locally and in ERPNext
  if (!o.stock_used || o.stock_restored) return;
  o.stock_restored = true;
  const items = Object.entries(o.stock_used).map(([item_code, qty]) => ({ item_code, qty }));
  for (const i of items) db.inventory[i.item_code] = round3(stockOf(i.item_code) + i.qty);
  const q = db.erpQueue || [], k = q.findIndex(e => e.kind === 'issue' && e.order_no === o.order_no && !e.attempts);
  if (k >= 0) q.splice(k, 1); else enqueue('receipt', o.order_no, items, o.issue_rates);
}
async function runQueue() {
  for (const e of [...(db.erpQueue || [])]) {
    try {
      const r = await erp.stockEntry(e);
      const o = db.orders.find(v => v.order_no === e.order_no);
      if (o && e.kind === 'issue') o.issue_rates = r.rates;
      db.erpQueue = db.erpQueue.filter(v => v !== e); save();
    } catch (err) { e.attempts++; e.error = err.message.slice(0, 200); erp.fail(err); }
  }
  save();
}

/* ---------- Employees, time clock, payroll estimate ---------- */
const cleanPin = v => { v = String(v ?? '').trim(); if (v && !/^\d{4}$/.test(v)) throw httpErr(400, 'pin_must_be_4_digits'); return v; };
const hoursOf = (s, now = Date.now()) => Math.max(0, ((s.out ? Date.parse(s.out) : now) - Date.parse(s.in)) / 3600e3);
function pubEmp(e) {
  if (!e.code) e.code = 'EMP-' + String(e.id).padStart(3, '0');
  e.shifts = e.shifts || []; if (e.rate === undefined) { e.rate = 0; e.rate_type = 'Hourly'; }
  const { pin, fails, lock_until, ...rest } = e, hours = e.shifts.reduce((t, s) => t + hoursOf(s), 0), open = e.shifts.find(s => !s.out);
  const gross = e.rate_type === 'Daily' ? e.shifts.length * e.rate : hours * e.rate;
  return { ...rest, shifts: e.shifts.slice(0, 40), has_pin: !!pin, clocked_in: !!open, since: open ? open.in : null,
    total_hours: round2(hours), shift_count: e.shifts.length, gross_pay: round2(gross) };
}
function clockEmp(e, action, manual) {
  e.shifts = e.shifts || []; const open = e.shifts.find(s => !s.out), now = new Date().toISOString();
  if (action === 'in') { if (open) throw httpErr(409, 'already_clocked_in'); e.shifts.unshift({ id: Date.now().toString(36), in: now, out: null, manual }); hrQueue('checkin', e, 'IN', now); }
  else if (action === 'out') { if (!open) throw httpErr(409, 'not_clocked_in'); open.out = now; hrQueue('checkin', e, 'OUT', now); }
  else throw httpErr(400, 'bad_action');
  e.shifts = e.shifts.slice(0, 500);
}
function portalAuth(b) {
  const e = db.employees.find(v => (v.code || '').toUpperCase() === String(b.code || '').trim().toUpperCase());
  if (e && e.lock_until > Date.now()) throw httpErr(429, 'too_many_attempts');
  if (!e || (e.pin && String(b.pin || '') !== e.pin)) { if (e) { e.fails = (e.fails || 0) + 1; if (e.fails >= 5) { e.lock_until = Date.now() + 60000; e.fails = 0; } save(); } throw httpErr(401, 'bad_credentials'); }
  e.fails = 0; return e;
}
function hrQueue(kind, e, log_type, time) { if (erp.enabled) { (db.hrQueue = db.hrQueue || []).push({ kind, emp_id: e.id, log_type, time, attempts: 0 }); e.erp_sync = e.erp_name ? e.erp_sync : 'pending'; } }
async function runHr() { // Employee and Check-in records for ERPNext HRMS; dropped after 5 failed tries so it never blocks anything
  for (const e of db.employees) if (!e.erp_name && !e.erp_sync) hrQueue('employee', e);
  for (const q of [...(db.hrQueue || [])]) {
    const e = db.employees.find(v => v.id === q.emp_id); const done = () => { db.hrQueue = db.hrQueue.filter(v => v !== q); };
    if (!e) { done(); continue; }
    try {
      if (!e.erp_name) e.erp_name = (await erp.createEmployee(e)).name;
      if (q.kind === 'checkin') await erp.checkin(e.erp_name, q.log_type, q.time);
      e.erp_sync = 'synced'; done();
    } catch (err) { if (++q.attempts >= 5) { e.erp_sync = 'unavailable'; e.erp_error = err.message.slice(0, 160); done(); } }
  }
  save();
}

/* ---------- Tables ---------- */
const ACTIVE = o => ['awaiting_payment', 'preparing', 'ready'].includes(o.status);
const takenBy = except => new Set(db.orders.filter(o => ACTIVE(o) && o.order_no !== except).flatMap(o => o.tables || []));
function pickTables(party, except) {
  const used = takenBy(except), [lo, hi] = party <= 2 ? [1, 10] : [11, 20], need = party <= 4 ? 1 : Math.max(2, Math.ceil(party / 4));
  const pool = []; for (let n = lo; n <= hi; n++) if (!used.has(n)) pool.push(n);
  if (pool.length < need) return [];
  for (let i = 0; i + need <= pool.length; i++) if (pool[i + need - 1] - pool[i] === need - 1) return pool.slice(i, i + need);
  return pool.slice(0, need);
}
function cleanTables(arr, except) {
  const t = [...new Set((Array.isArray(arr) ? arr : []).map(Number))].filter(n => Number.isInteger(n) && n >= 1 && n <= 20).sort((a, b) => a - b);
  const used = takenBy(except); if (t.some(n => used.has(n))) throw httpErr(409, 'table_taken', t.filter(n => used.has(n)).join(', '));
  return t;
}
const dineMode = v => /take/i.test(v || '') ? 'Take-out' : /dine/i.test(v || '') ? 'Dine-in' : undefined;
function setTableNote(o) {
  o.table_note = o.order_type === 'Dine-in' && !(o.tables || []).length ? 'No table free: cashier to assign a table'
    : (o.tables || []).length > 1 ? 'Combined tables: please confirm with staff' : undefined;
}

/* ---------- ERPNext ---------- */
const erp = require('./erpnext');
let syncing = false;
async function syncErp() {
  if (!erp.enabled || syncing) return;
  syncing = true;
  try {
    await erp.refreshMenu(menu);
    await runQueue();
    await runHr();
    for (const o of db.orders.filter(v => v.erp_pending)) {
      try { o.erp_invoice = await erp.sendOrder(o); delete o.erp_pending; save(); } catch (e) { erp.fail(e); }
    }
  } catch (e) { erp.fail(e); }
  syncing = false;
}
syncErp(); setInterval(syncErp, 30000);

/* ---------- Helpers ---------- */
const round2 = n => Math.round(n * 100) / 100;
const httpErr = (code, error, detail) => Object.assign(new Error(error), { code, detail });
function send(res, code, body) {
  const s = body === undefined ? '' : JSON.stringify(body);
  res.writeHead(code, { 'Content-Type': 'application/json; charset=utf-8', 'Cache-Control': 'no-store' });
  res.end(s);
}
function readBody(req) {
  return new Promise((resolve, reject) => {
    let d = ''; req.on('data', c => { d += c; if (d.length > 1e6) { reject(httpErr(413, 'too_large')); req.destroy(); } });
    req.on('end', () => { try { resolve(d ? JSON.parse(d) : {}); } catch (e) { reject(httpErr(400, 'bad_json')); } });
    req.on('error', reject);
  });
}

/* Prices and tax always come from the server, never from the client.
   Senior Citizen / PWD orders are VAT-exempt (and get the statutory 20% discount),
   matching Philippine rules; everyone else pays VAT on top of the subtotal. */
function build(body, { sample = false, skipStock = false } = {}) {
  const items = []; let subtotal = 0;
  for (const l of (Array.isArray(body.items) ? body.items : [])) {
    const m = menuByCode[l.item_code];
    if (!m) throw httpErr(400, 'unknown_item', l.item_code);
    if (!sample && !skipStock && db.availability[m.item_code] === false) throw httpErr(409, 'sold_out', m.item_name);
    const qty = Math.max(1, Math.min(99, parseInt(l.qty, 10) || 1));
    items.push({
      item_code: m.item_code, item_name: m.item_name, qty, rate: m.selling_price_in_php, image: m.image || '',
      mods: (Array.isArray(l.mods) ? l.mods : []).slice(0, 10).map(s => String(s).slice(0, 40)),
      note: String(l.note || '').slice(0, 140)
    });
    subtotal += qty * m.selling_price_in_php;
  }
  if (!items.length) throw httpErr(400, 'empty_order');
  const d = body.discount;
  const discount = d && (d.type === 'Senior' || d.type === 'PWD') ? { type: d.type, pct: 20, amount: round2(subtotal * 0.2) } : null;
  const taxable = round2(subtotal - (discount ? discount.amount : 0));
  const tax = discount ? 0 : round2(taxable * VAT_RATE); // VAT-exempt for Senior/PWD
  return { items, subtotal: round2(subtotal), discount, tax, tax_rate: discount ? 0 : VAT_RATE, total: round2(taxable + tax) };
}
function cleanPayment(p, total) {
  if (!p) return null;
  if (!['Cash', 'GCash', 'PayPal'].includes(p.method)) throw httpErr(400, 'bad_payment_method');
  if (p.method === 'Cash' && !(Number(p.tendered) >= total)) throw httpErr(400, 'cash_too_low');
  const out = { method: p.method, paid: true, amount: total, paid_at: new Date().toISOString() };
  if (p.reference) out.reference = String(p.reference).slice(0, 60);
  if (p.tendered != null) out.tendered = Number(p.tendered);
  if (p.change != null) out.change = Number(p.change);
  return out;
}
const STATUSES = ['awaiting_payment', 'preparing', 'ready', 'completed', 'cancelled'];
const str = (v, n) => String(v ?? '').slice(0, n);
const num = v => { const n = Number(v); return Number.isFinite(n) ? n : 0; };

/* ---------- Routes ---------- */
async function handle(req, res) {
  const u = new URL(req.url, 'http://x');
  const p = u.pathname.replace(/\/+$/, '') || '/';
  const m = req.method;
  const q = u.searchParams;
  if (m === 'OPTIONS') { res.writeHead(204); return res.end(); }
  if (!p.startsWith('/api/v1')) return send(res, 404, { error: 'not_found' });
  const r = p.slice('/api/v1'.length) || '/';
  let x;

  if (m === 'GET' && r === '/health') {
    let ok = false; const now = Date.now();
    if (erp.enabled) { if (!global.pingAt || now - global.pingAt > 10000) { global.pingAt = now; try { await erp.ping(); global.pingOk = true; } catch (e) { global.pingOk = false; erp.fail(e); } } ok = global.pingOk; }
    return send(res, 200, { ok: true, now: new Date().toISOString(), menu: menu.length, orders: db.orders.length, api: true, erpnext: ok, erpnext_enabled: erp.enabled, queue: (db.erpQueue || []).length });
  }
  if (m === 'POST' && r === '/health/probe') { // Server-side node probe avoids browser CORS dependency on other devices
    const b = await readBody(req);
    const targets = b && b.targets && typeof b.targets === 'object' ? b.targets : {};
    const out = {};
    await Promise.all(Object.entries(targets).slice(0, 20).map(async ([k, rawUrl]) => {
      try {
        const u = new URL(String(rawUrl));
        const h = u.hostname;
        const allowed = /^100\.(6[4-9]|[7-9]\d|1[01]\d|12[0-7])\.\d+\.\d+$/.test(h) || h === 'localhost' || h === '127.0.0.1';
        if (!allowed || !/^https?:$/.test(u.protocol)) { out[k] = false; return; }
        if (k === 'kong' && !/\/api\/v1\/health\/?$/.test(u.pathname)) u.pathname = '/api/v1/health';
        const r2 = await fetch(u.href, { method: 'GET', redirect: 'manual', signal: AbortSignal.timeout(6000) });
        try { await r2.arrayBuffer(); } catch (e) {}
        out[k] = r2.status === 200;
      } catch (e) { out[k] = false; }
    }));
    return send(res, 200, out);
  }
  if (m === 'GET' && r === '/erpnext/status') return send(res, 200, { ...erp.status, pending: db.orders.filter(o => o.erp_pending).length });
  if (m === 'GET' && r === '/menu') return send(res, 200, menu);
  if (m === 'GET' && r === '/availability') return send(res, 200, db.availability);

  if (m === 'PUT' && (x = r.match(/^\/availability\/([^/]+)$/))) {
    const code = decodeURIComponent(x[1]); const b = await readBody(req);
    if (!menuByCode[code]) throw httpErr(404, 'unknown_item');
    b.available === false ? db.availability[code] = false : delete db.availability[code];
    save(); return send(res, 200, db.availability);
  }

  if (m === 'GET' && r === '/orders') {
    let l = db.orders;
    if (q.get('active')) l = l.filter(o => o.status === 'preparing' || o.status === 'ready');
    if (q.get('unpaid')) l = l.filter(o => !o.payment && o.status !== 'cancelled');
    if (q.get('status')) { const s = q.get('status').split(','); l = l.filter(o => s.includes(o.status)); }
    if (q.get('since')) { const t = new Date(q.get('since')).getTime(); if (t) l = l.filter(o => new Date(o.created).getTime() >= t); }
    return send(res, 200, l);
  }
  if (m === 'POST' && r === '/orders') {
    const b = await readBody(req);
    const source = ['kiosk', 'pos'].includes(b.source) ? b.source : 'kiosk';
    const t = build(b);
    const o = { order_no: ++db.seq, status: source === 'kiosk' ? 'awaiting_payment' : 'preparing', created: new Date().toISOString(), source,
      order_type: dineMode(b.order_type), eta: String(b.eta || '').slice(0, 20) || undefined, ...t };
    if (o.order_type === 'Dine-in') {
      const party = Math.max(1, Math.min(40, parseInt(b.party_size, 10) || 0)) || undefined; o.party_size = party;
      o.tables = Array.isArray(b.tables) && b.tables.length ? cleanTables(b.tables) : (party ? pickTables(party) : []);
    } else o.tables = [];
    setTableNote(o);
    if (b.payment && source === 'pos') { o.payment = cleanPayment(b.payment, o.total); deductStock(o); }
    db.orders.push(o); save(); if (db.erpQueue?.length) runQueue().catch(erp.fail); return send(res, 201, o);
  }
  if (m === 'POST' && r === '/orders/bulk') { // demo data for the Admin page
    const b = await readBody(req); const made = [];
    for (const s of (Array.isArray(b.orders) ? b.orders.slice(0, 200) : [])) {
      const t = build(s, { sample: true }); const created = new Date(s.created);
      const o = { order_no: ++db.seq, status: 'completed', created: isNaN(created) ? new Date().toISOString() : created.toISOString(),
        source: 'sample', sample: true, ...t, payment: { method: 'Cash', paid: true, amount: t.total, paid_at: new Date().toISOString() } };
      db.orders.push(o); made.push(o.order_no);
    }
    save(); return send(res, 201, { created: made.length });
  }
  if (m === 'DELETE' && r === '/orders') {
    if (!q.get('sample')) throw httpErr(400, 'only_sample_orders_can_be_deleted');
    const before = db.orders.length; db.orders = db.orders.filter(o => !o.sample); save();
    return send(res, 200, { removed: before - db.orders.length });
  }
  if (m === 'POST' && r === '/orders/reset') { // Admin: wipe every order and restart numbering at #001
    db.orders = []; db.seq = 0; save(); return send(res, 200, { ok: true, seq: db.seq });
  }
  if (m === 'PATCH' && (x = r.match(/^\/orders\/(\d+)$/))) {
    const o = db.orders.find(v => v.order_no === +x[1]); if (!o) throw httpErr(404, 'order_not_found');
    const b = await readBody(req);
    if (b.items) Object.assign(o, build(b, { skipStock: true }));
    if (o.status === 'cancelled' && (b.status !== 'cancelled' || b.payment)) throw httpErr(409, 'order_voided');
    if (b.order_type && dineMode(b.order_type) && !o.payment) {
      o.order_type = dineMode(b.order_type);
      if (o.order_type === 'Take-out') o.tables = []; else if (!(o.tables || []).length) o.tables = pickTables(o.party_size || 2, o.order_no);
    }
    if (b.party_size !== undefined) o.party_size = Math.max(1, Math.min(40, parseInt(b.party_size, 10) || 1));
    if (b.tables !== undefined && o.order_type === 'Dine-in') o.tables = cleanTables(b.tables, o.order_no);
    setTableNote(o);
    if (b.rush !== undefined) o.rush = !!b.rush;
    if (b.status && o.status === 'awaiting_payment' && !b.payment && b.status !== 'cancelled') throw httpErr(409, 'payment_required');
    if (b.status) {
      if (!STATUSES.includes(b.status)) throw httpErr(400, 'bad_status');
      if (b.status === 'ready' && o.status !== 'ready') o.ready_at = new Date().toISOString();
      if (b.status === 'completed' && o.status !== 'completed') o.completed_at = new Date().toISOString();
      o.status = b.status;
    }
    if (b.payment) o.payment = cleanPayment(b.payment, o.total);
    if (o.payment && !o.stock_used && o.status !== 'cancelled') deductStock(o);
    if (o.status === 'cancelled') { o.cancelled_at = o.cancelled_at || new Date().toISOString(); restoreStock(o); }
    if (o.payment && o.status === 'awaiting_payment') { o.status = 'preparing'; o.ordered_at = o.created; o.created = new Date().toISOString(); } // kitchen timer starts at payment
    if (o.status === 'completed' && o.payment && !o.sample && !o.erp_invoice) o.erp_pending = true;
    save(); if (o.erp_pending || db.erpQueue?.length) syncErp(); return send(res, 200, o);
  }

  if (m === 'GET' && r === '/inventory') {
    if (erp.enabled && !(db.erpQueue || []).length) try { const live = await erp.stockLevels(invDefs.map(i => i.item_code));
      for (const c in live) db.inventory[c] = live[c];
      save(); } catch (e) { erp.fail(e); }
    return send(res, 200, invDefs.map(i => ({ ...i, stock_qty: db.inventory[i.item_code] ?? i.stock_qty })));
  }
  if (m === 'PUT' && (x = r.match(/^\/inventory\/([^/]+)$/))) {
    const code = decodeURIComponent(x[1]); const b = await readBody(req);
    if (!invDefs.some(i => i.item_code === code)) throw httpErr(404, 'unknown_inventory_item');
    const qty = Math.max(0, Number(b.stock_qty) || 0);
    if (erp.enabled) try { await erp.setStock(code, qty); } catch (e) { erp.fail(e); throw httpErr(502, 'erpnext_failed', e.message); }
    db.inventory[code] = qty; save();
    return send(res, 200, { item_code: code, stock_qty: db.inventory[code] });
  }

  /* ---------- Restock requests (Admin "Quick Order" on a low-stock item) ---------- */
  if (m === 'GET' && r === '/restocks') return send(res, 200, db.restocks);
  if (m === 'POST' && r === '/restocks') {
    const b = await readBody(req);
    const item = invDefs.find(i => i.item_code === b.item_code);
    if (!item) throw httpErr(404, 'unknown_inventory_item');
    const current = db.inventory[item.item_code] ?? item.stock_qty;
    const normal = invDefs.find(v => v.item_code === item.item_code).stock_qty; // the "normal" stock level from inventory_items.json
    const add = round3(normal > current ? normal - current : (item.reorder_level || 1));
    const rq = { id: ++db.restockSeq, item_code: item.item_code, item_name: item.item_name, requested_qty: add,
      uom: item.uom, status: 'received', requested_at: new Date().toISOString() };
    db.inventory[item.item_code] = round3(current + add);
    enqueue('receipt', 0, [{ item_code: item.item_code, qty: add }]); // Material Receipt in ERPNext
    db.restocks.unshift(rq); save(); if (db.erpQueue?.length) runQueue().catch(erp.fail); return send(res, 201, rq);
  }
  if (m === 'PATCH' && (x = r.match(/^\/restocks\/(\d+)$/))) {
    const rq = db.restocks.find(v => v.id === +x[1]); if (!rq) throw httpErr(404, 'restock_not_found');
    const b = await readBody(req);
    if (b.status) rq.status = str(b.status, 20);
    save(); return send(res, 200, rq);
  }

  /* ---------- Employees ---------- */
  if (m === 'GET' && r === '/employees') return send(res, 200, db.employees.map(pubEmp));
  if (m === 'POST' && r === '/employees') {
    const b = await readBody(req);
    if (!str(b.name, 80)) throw httpErr(400, 'name_required');
    const e = { id: ++db.empSeq, code: 'EMP-' + String(db.empSeq).padStart(3, '0'), name: str(b.name, 80), role: str(b.role, 40), photo: str(b.photo, 300),
      rate: num(b.rate), rate_type: b.rate_type === 'Daily' ? 'Daily' : 'Hourly', pin: cleanPin(b.pin),
      salary: num(b.salary), salary_period: ['Daily', 'Weekly', 'Monthly'].includes(b.salary_period) ? b.salary_period : 'Monthly', logs: [], shifts: [] };
    db.employees.push(e); hrQueue('employee', e); save(); if (erp.enabled) syncErp(); return send(res, 201, pubEmp(e));
  }
  if (m === 'PATCH' && (x = r.match(/^\/employees\/(\d+)$/))) {
    const e = db.employees.find(v => v.id === +x[1]); if (!e) throw httpErr(404, 'employee_not_found');
    const b = await readBody(req);
    if (b.name !== undefined) e.name = str(b.name, 80);
    if (b.role !== undefined) e.role = str(b.role, 40);
    if (b.photo !== undefined) e.photo = str(b.photo, 300);
    if (b.rate !== undefined) e.rate = num(b.rate);
    if (b.rate_type !== undefined) e.rate_type = b.rate_type === 'Daily' ? 'Daily' : 'Hourly';
    if (b.pin !== undefined) e.pin = cleanPin(b.pin);
    if (b.salary !== undefined) e.salary = num(b.salary);
    if (b.salary_period !== undefined && ['Daily', 'Weekly', 'Monthly'].includes(b.salary_period)) e.salary_period = b.salary_period;
    save(); return send(res, 200, pubEmp(e));
  }
  if (m === 'DELETE' && (x = r.match(/^\/employees\/(\d+)$/))) {
    const before = db.employees.length; db.employees = db.employees.filter(v => v.id !== +x[1]);
    if (db.employees.length === before) throw httpErr(404, 'employee_not_found');
    save(); return send(res, 200, { removed: 1 });
  }
  if (m === 'POST' && (x = r.match(/^\/employees\/(\d+)\/clock$/))) { // Admin override
    const e = db.employees.find(v => v.id === +x[1]); if (!e) throw httpErr(404, 'employee_not_found');
    const b = await readBody(req); clockEmp(e, b.action, true); save(); if (erp.enabled) syncErp(); return send(res, 200, pubEmp(e));
  }
  if (m === 'POST' && (r === '/portal/me' || r === '/portal/clock')) { // Employee Portal: ID + PIN on every call
    const b = await readBody(req), e = portalAuth(b);
    if (r === '/portal/clock') { clockEmp(e, b.action, false); save(); if (erp.enabled) syncErp(); }
    return send(res, 200, { ...pubEmp(e), shifts: e.shifts.slice(0, 40).map(v => ({ ...v, hours: round2(hoursOf(v)) })) });
  }
  if (m === 'POST' && (x = r.match(/^\/employees\/(\d+)\/logs$/))) {
    const e = db.employees.find(v => v.id === +x[1]); if (!e) throw httpErr(404, 'employee_not_found');
    const b = await readBody(req);
    if (!str(b.date, 10)) throw httpErr(400, 'date_required');
    const log = { date: str(b.date, 10), time_in: str(b.time_in, 10), time_out: str(b.time_out, 10) };
    e.logs.unshift(log); e.logs = e.logs.slice(0, 60); save(); return send(res, 201, e);
  }
  if (m === 'DELETE' && (x = r.match(/^\/employees\/(\d+)\/logs\/(\d+)$/))) {
    const e = db.employees.find(v => v.id === +x[1]); if (!e) throw httpErr(404, 'employee_not_found');
    const i = +x[2]; if (!e.logs[i]) throw httpErr(404, 'log_not_found');
    e.logs.splice(i, 1); save(); return send(res, 200, e);
  }

  return send(res, 404, { error: 'not_found' });
}

http.createServer((req, res) => {
  handle(req, res).catch(e => {
    if (e.code) return send(res, e.code, { error: e.message, detail: e.detail });
    console.error(e); send(res, 500, { error: 'server_error' });
  });
}).listen(PORT, () => console.log('Restaurant API listening on :' + PORT));
