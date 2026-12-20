'use strict';
/* Run once: creates any missing Items and the walk-in customer in ERPNext. Safe to re-run. */
const fs = require('fs'), path = require('path'), erp = require('./erpnext');
const read = f => JSON.parse(fs.readFileSync(path.join(process.env.SEED_DIR || '/seed', f), 'utf8'));
const UOM = { pcs: 'Nos', kg: 'Kg', L: 'Litre' };
(async () => {
  if (!erp.enabled) throw new Error('ERPNEXT_URL / KEY / SECRET are not set');
  const group = process.env.ERPNEXT_ITEM_GROUP || 'Products';
  const all = [...read('menu_items.json').map(m => ({ item_code: m.item_code, item_name: m.item_name, item_group: group, stock_uom: 'Nos', is_stock_item: 0, standard_rate: m.selling_price_in_php })),
    ...read('inventory_items.json').map(i => ({ item_code: i.item_code, item_name: i.item_name, item_group: group, stock_uom: UOM[i.uom] || 'Nos', is_stock_item: 1 }))];
  const have = new Set((await erp.list('Item', ['item_code'], [['item_code', 'in', all.map(a => a.item_code)]])).map(i => i.item_code));
  for (const a of all) if (!have.has(a.item_code)) await erp.create('Item', a).then(() => console.log('created', a.item_code), e => console.log(e.message));
  const customer = process.env.ERPNEXT_CUSTOMER || 'Walk-in Customer';
  if (!(await erp.list('Customer', ['name'], [['name', '=', customer]])).length)
    await erp.create('Customer', { customer_name: customer, customer_type: 'Individual' });
  console.log('Setup done');
})().catch(e => { console.error(e.message); process.exit(1); });
