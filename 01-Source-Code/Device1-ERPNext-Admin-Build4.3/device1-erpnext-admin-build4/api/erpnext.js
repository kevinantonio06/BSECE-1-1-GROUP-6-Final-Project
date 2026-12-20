'use strict';
/* ERPNext REST helper. All settings come from environment variables. */
const E = process.env;
const URL_ = (E.ERPNEXT_URL || '').replace(/\/+$/, '');
const enabled = !!(URL_ && E.ERPNEXT_API_KEY && E.ERPNEXT_API_SECRET);
const status = { enabled, last_error: null };

async function call(method, path, body) {
  const res = await fetch(URL_ + path, {
    method, signal: AbortSignal.timeout(8000),
    headers: { Authorization: `token ${E.ERPNEXT_API_KEY}:${E.ERPNEXT_API_SECRET}`, Accept: 'application/json', 'Content-Type': 'application/json' },
    body: body && JSON.stringify(body)
  });
  const j = await res.json().catch(() => ({}));
  if (!res.ok) throw new Error(`${method} ${decodeURIComponent(path.split('?')[0])} -> ${res.status} ${String(j.exception || j._server_messages || '').slice(0, 300)}`);
  return j.data;
}
const doc = d => '/api/resource/' + encodeURIComponent(d);
const list = (d, fields, filters) => call('GET', `${doc(d)}?limit_page_length=500&fields=${encodeURIComponent(JSON.stringify(fields))}&filters=${encodeURIComponent(JSON.stringify(filters))}`);
const create = (d, body) => call('POST', doc(d), body);
const fail = e => { status.last_error = e.message; console.warn('ERPNext:', e.message); };

/* Overlay ERPNext names and prices on the local menu (images and groups stay local). */
async function refreshMenu(menu) {
  const codes = menu.map(m => m.item_code);
  const items = await list('Item', ['item_code', 'item_name', 'standard_rate'], [['item_code', 'in', codes], ['disabled', '=', 0]]);
  const prices = await list('Item Price', ['item_code', 'price_list_rate'], [['item_code', 'in', codes], ['price_list', '=', E.ERPNEXT_PRICE_LIST || 'Standard Selling']]);
  for (const m of menu) {
    const it = items.find(v => v.item_code === m.item_code); if (!it) continue;
    const price = prices.find(v => v.item_code === m.item_code)?.price_list_rate || it.standard_rate;
    m.item_name = it.item_name; if (price > 0) m.selling_price_in_php = price;
  }
}
async function stockLevels(codes) {
  const bins = await list('Bin', ['item_code', 'actual_qty'], [['warehouse', '=', E.ERPNEXT_WAREHOUSE], ['item_code', 'in', codes]]);
  return Object.fromEntries(bins.map(b => [b.item_code, b.actual_qty]));
}
async function setStock(code, qty) {
  const now = (await stockLevels([code]))[code];
  if (now === qty || (now === undefined && qty === 0)) return;
  const row = { item_code: code, warehouse: E.ERPNEXT_WAREHOUSE, qty };
  if (!now) row.valuation_rate = 1; // placeholder cost when there is no stock yet
  await create('Stock Reconciliation', { company: E.ERPNEXT_COMPANY, purpose: 'Stock Reconciliation', items: [row], docstatus: 1 });
}
/* One submitted Sales Invoice per paid, completed order. po_no prevents duplicates on retry. */
async function sendOrder(o) {
  const ref = 'REST-' + Date.parse(o.created);
  const found = await list('Sales Invoice', ['name'], [['po_no', '=', ref], ['docstatus', '!=', 2]]);
  if (found.length) return found[0].name;
  const inv = { company: E.ERPNEXT_COMPANY, customer: E.ERPNEXT_CUSTOMER || 'Walk-in Customer', po_no: ref,
    remarks: `Restaurant order #${o.order_no} (${o.payment.method})`, ignore_pricing_rule: 1, update_stock: 0, docstatus: 1,
    items: o.items.map(i => ({ item_code: i.item_code, qty: i.qty, rate: i.rate })) };
  if (o.discount) Object.assign(inv, { apply_discount_on: 'Net Total', discount_amount: o.discount.amount });
  if (o.tax && E.ERPNEXT_VAT_ACCOUNT) inv.taxes = [{ charge_type: 'Actual', account_head: E.ERPNEXT_VAT_ACCOUNT, description: 'VAT 12%', tax_amount: o.tax }];
  return (await create('Sales Invoice', inv)).name;
}
/* Stock Entries: Material Issue (order paid) and Material Receipt (restock or void). remarks holds a unique ref, so a retry never duplicates. */
async function valuation(codes) {
  const bins = await list('Bin', ['item_code', 'valuation_rate'], [['warehouse', '=', E.ERPNEXT_WAREHOUSE], ['item_code', 'in', codes]]);
  return Object.fromEntries(bins.filter(b => b.valuation_rate > 0).map(b => [b.item_code, b.valuation_rate]));
}
async function stockEntry(e) {
  const found = await list('Stock Entry', ['name'], [['remarks', '=', e.ref], ['docstatus', '!=', 2]]);
  if (found.length) return { name: found[0].name, rates: {} };
  const issue = e.kind === 'issue', type = issue ? 'Material Issue' : 'Material Receipt';
  const rates = issue ? {} : { ...(await valuation(e.items.map(i => i.item_code))), ...(e.rates || {}) };
  const d = await create('Stock Entry', { stock_entry_type: type, purpose: type, company: E.ERPNEXT_COMPANY, remarks: e.ref, docstatus: 1,
    items: e.items.map(i => issue ? { item_code: i.item_code, qty: i.qty, s_warehouse: E.ERPNEXT_WAREHOUSE }
      : { item_code: i.item_code, qty: i.qty, t_warehouse: E.ERPNEXT_WAREHOUSE, basic_rate: rates[i.item_code] || Number(E.ERPNEXT_VALUATION_RATE || 1) }) });
  return { name: d.name, rates: Object.fromEntries((d.items || []).map(i => [i.item_code, i.basic_rate || i.valuation_rate])) };
}
const ping = () => call('GET', '/api/method/frappe.auth.get_logged_user');
/* Best effort: needs the HRMS app on the ERPNext site. Failures never affect orders. */
const hrTime = iso => new Date(Date.parse(iso) + Number(E.ERPNEXT_TZ_OFFSET || 8) * 3600e3).toISOString().slice(0, 19).replace('T', ' ');
const createEmployee = e => create('Employee', { first_name: e.name, gender: E.ERPNEXT_EMP_GENDER || 'Other', date_of_birth: '2000-01-01',
  date_of_joining: new Date().toISOString().slice(0, 10), company: E.ERPNEXT_COMPANY, status: 'Active', designation: undefined });
const checkin = (emp, log_type, time) => create('Employee Checkin', { employee: emp, log_type, time: hrTime(time) });
module.exports = { createEmployee, checkin, enabled, status, list, create, fail, refreshMenu, stockLevels, setStock, sendOrder, stockEntry, ping };
