# API Dictionary

**System:** Freddy Fazbear's Pizzeria Restaurant Management System
**Component documented:** Restaurant API on Device 1, Build 4.3
**Source of truth:** `01-Source-Code/Device1-ERPNext-Admin-Build4.3/device1-erpnext-admin-build4/api/server.js` and `api/erpnext.js`
**Document date:** 2026-12-20

## 1. Access paths

| Caller | Base URL | Path handling | Notes |
|---|---|---|---|
| Device 1 Admin dashboard | `http://localhost:3000` or `http://100.105.53.114:3000` | nginx proxies `/api/` to `http://restaurant-api:4000` | Browser calls `/api/v1/...` on the same host |
| Device 2 Kiosk | `http://<current hostname>:8000` | `web/config.js` sets `API_BASE = 'http://' + location.hostname + ':8000'` | Same laptop as Kong |
| Device 3 POS | `http://100.118.239.37:8000` | `web/config.js` sets `KONG_IP` | Through Kong on Device 2 |
| Device 4 KDS | `http://100.118.239.37:8000` | `web/config.js` sets `KONG_IP` | Through Kong on Device 2 |
| Device 5 Monitor | `http://100.118.239.37:8000` | `web/config.js` sets `KONG_IP` | Through Kong on Device 2 |
| Device 6 Employee Portal | `http://100.118.239.37:8000` | `web/config.js` sets `KONG_IP` | Through Kong on Device 2 |
| Direct backend | `http://100.105.53.114:4000` | API listens on port 4000 | Used by Kong upstream and for diagnostics |

All API routes are prefixed with `/api/v1`. The gateway forwards the prefix unchanged because `strip_path: false` in `kong/kong.yml`.

Default port of the API service inside the container: `4000`.

## 2. Conventions

| Item | Value |
|---|---|
| Content type | `application/json; charset=utf-8` for requests with a body and for all responses |
| Response cache | `Cache-Control: no-store` on every JSON response |
| Authentication | None at the transport layer. `/portal/me` and `/portal/clock` verify Employee ID and PIN from the request body |
| Authorization | No role-based authorization. Admin actions rely on the private Tailscale network |
| CORS | Handled at Kong with the `cors` plugin, and by `Access-Control-Allow-Origin: *` in nginx configs. `OPTIONS` returns 204 from the API |
| Request body limit | 1,000,000 characters, above that 413 `too_large` |
| Pricing | Prices, discount, VAT, and totals are always computed by the server from `menu_items.json` |
| VAT rate | 12% for non-exempt orders. Senior Citizen and PWD orders get 20% discount and zero VAT |
| Error body | `{"error": "<code>", "detail": "<optional detail>"}` |
| Unknown route | 404 `{"error":"not_found"}` |
| Unhandled failure | 500 `{"error":"server_error"}` |

### Common status codes

| Code | Meaning |
|---|---|
| 200 | OK |
| 201 | Created |
| 204 | No content, used for `OPTIONS` |
| 400 | Validation error: `bad_json`, `bad_payment_method`, `cash_too_low`, `empty_order`, `unknown_item`, `bad_status`, `bad_action`, `name_required`, `pin_must_be_4_digits`, `date_required`, `only_sample_orders_can_be_deleted` |
| 401 | `bad_credentials` from the Employee Portal |
| 404 | Resource not found |
| 409 | Conflict: `sold_out`, `table_taken`, `order_voided`, `payment_required`, `already_clocked_in`, `not_clocked_in` |
| 413 | Request body too large |
| 429 | `too_many_attempts`, portal lockout after five failed PIN attempts for 60 seconds |
| 502 | `erpnext_failed` when a stock write to ERPNext fails |
| 500 | `server_error` |

### Common object shapes

**Order**

| Field | Type | Notes |
|---|---|---|
| `order_no` | integer | Sequential from 1, formatted as `#001` in the interfaces |
| `status` | string | `awaiting_payment`, `preparing`, `ready`, `completed`, `cancelled` |
| `created` | ISO timestamp | For kiosk orders the kitchen timer starts at payment, then this field is reset and `ordered_at` holds the original creation time |
| `source` | string | `kiosk`, `pos`, or `sample` |
| `order_type` | string | `Dine-in` or `Take-out`, absent if not given |
| `eta` | string | Optional estimated wait text, maximum 20 characters |
| `items` | array | Each entry has `item_code`, `item_name`, `qty`, `rate`, `image`, `mods`, `note` |
| `subtotal` | number | Sum of `qty * rate` |
| `discount` | object or null | `{ "type": "Senior" or "PWD", "pct": 20, "amount": number }` |
| `tax` | number | 12% of taxable amount, zero when a Senior or PWD discount applies |
| `tax_rate` | number | `0.12` or `0` |
| `total` | number | `subtotal - discount.amount + tax`, rounded to 2 decimals |
| `party_size` | integer | Dine-in only |
| `tables` | array of integers | Assigned table numbers from 1 to 20 |
| `table_note` | string | `No table free: cashier to assign a table` or `Combined tables: please confirm with staff` |
| `payment` | object or null | `{ "method", "paid": true, "amount", "paid_at", "reference", "tendered", "change" }` |
| `rush` | boolean | Kitchen priority flag |
| `ready_at` | ISO timestamp | Set when status becomes `ready` |
| `completed_at` | ISO timestamp | Set when status becomes `completed` |
| `cancelled_at` | ISO timestamp | Set when status becomes `cancelled` |
| `stock_used` | object | Map of inventory code to quantity deducted on payment |
| `stock_restored` | boolean | True after a void returned the ingredients |
| `erp_pending` | boolean | True when the order waits for a Sales Invoice |
| `erp_invoice` | string | ERPNext Sales Invoice name after sync |
| `sample` | boolean | True for demo sample orders |
| `ordered_at` | ISO timestamp | Original kiosk creation time after payment resets `created` |

**Menu item**

```json
{
  "item_code": "item_classic_cheese_pizza",
  "item_name": "Classic Cheese Pizza",
  "item_group": "pizza",
  "selling_price_in_php": 350,
  "item_description": "Traditional mozzarella cheese and tomato sauce base.",
  "image": "assets/item_classic_cheese_pizza.jpg"
}
```

**Inventory item**

```json
{
  "item_code": "inv_pizza_dough",
  "item_name": "Pizza Dough Balls",
  "uom": "pcs",
  "category": "Dough & Bakery",
  "stock_qty": 120,
  "reorder_level": 40
}
```

**Restock request**

```json
{
  "id": 3,
  "item_code": "inv_mushrooms",
  "item_name": "Mushrooms",
  "requested_qty": 4,
  "uom": "kg",
  "status": "received",
  "requested_at": "2026-12-20T10:15:00.000Z"
}
```

**Employee, public view returned by the API**

Contains `id`, `code`, `name`, `role`, `photo`, `rate`, `rate_type`, `salary`, `salary_period`, `logs`, `shifts`, `has_pin`, `clocked_in`, `since`, `total_hours`, `shift_count`, `gross_pay`, and optional `erp_name`, `erp_sync`, `erp_error`. The public employee views omit `pin`, `fails`, and `lock_until`. The legacy `/employees/:id/logs` routes return the full internal employee record, PIN included. Each shift is `{ "id", "in", "out", "manual" }`.

## 3. Endpoint summary

| # | Method | Path | Purpose | Primary consumer |
|---|---|---|---|---|
| 1 | GET | `/api/v1/health` | API health, ERPNext status, counts | Admin, launchers, Kong checks |
| 2 | POST | `/api/v1/health/probe` | Server-side HTTP 200 probe of device targets | Device 1 Admin health bar |
| 3 | GET | `/api/v1/erpnext/status` | ERPNext enabled state and error | Diagnostics |
| 4 | GET | `/api/v1/menu` | Menu list with prices and images | Kiosk, Admin, launchers |
| 5 | GET | `/api/v1/availability` | Map of sold-out item codes | Kiosk, POS, Admin |
| 6 | PUT | `/api/v1/availability/:code` | Set item availability | Admin |
| 7 | GET | `/api/v1/orders` | List orders with filters | Kiosk, POS, KDS, Monitor, Admin |
| 8 | POST | `/api/v1/orders` | Create a kiosk or POS order | Kiosk, POS |
| 9 | POST | `/api/v1/orders/bulk` | Create demo sample orders | Admin |
| 10 | DELETE | `/api/v1/orders?sample=1` | Remove sample orders | Admin |
| 11 | POST | `/api/v1/orders/reset` | Wipe orders and restart numbering | Admin |
| 12 | PATCH | `/api/v1/orders/:no` | Update payment, status, items, table, or rush | POS, KDS |
| 13 | GET | `/api/v1/inventory` | Inventory definitions with stock levels | KDS, Admin |
| 14 | PUT | `/api/v1/inventory/:code` | Set stock level | Admin |
| 15 | GET | `/api/v1/restocks` | Restock request history | Admin |
| 16 | POST | `/api/v1/restocks` | Quick restock a low-stock item | Admin |
| 17 | PATCH | `/api/v1/restocks/:id` | Update restock status | No current frontend call found |
| 18 | GET | `/api/v1/employees` | Employee directory without PINs | Admin |
| 19 | POST | `/api/v1/employees` | Create an employee | Admin |
| 20 | PATCH | `/api/v1/employees/:id` | Edit an employee | Admin |
| 21 | DELETE | `/api/v1/employees/:id` | Remove an employee | Admin |
| 22 | POST | `/api/v1/employees/:id/clock` | Admin clock in or clock out override | Admin |
| 23 | POST | `/api/v1/portal/me` | Employee Portal sign in and fetch own record | Employee Portal |
| 24 | POST | `/api/v1/portal/clock` | Employee Portal clock in or clock out | Employee Portal |
| 25 | POST | `/api/v1/employees/:id/logs` | Legacy manual attendance log entry | Admin, legacy |
| 26 | DELETE | `/api/v1/employees/:id/logs/:idx` | Legacy manual attendance log removal | Admin, legacy |

## 4. Endpoint details

### 4.1 Health

#### 1. GET /api/v1/health

Purpose: liveness and summary. Also used by container health checks and launchers.

Headers: none required.
Parameters: none.
Body: none.
Authentication: none.

Response 200:

```json
{
  "ok": true,
  "now": "2026-12-20T10:00:00.000Z",
  "menu": 11,
  "orders": 0,
  "api": true,
  "erpnext": true,
  "erpnext_enabled": true,
  "queue": 0
}
```

- `erpnext` is true only when ERPNext is enabled and the cached ping succeeded. The ping is refreshed at most once every 10 seconds.
- `queue` is the number of pending ERPNext Stock Entry jobs.
- The menu count reflects the number of seeded menu items read at startup.

Status codes: 200.

Used by: Device 1 Admin, Windows and macOS launchers, nginx and Docker health checks, Kong health chip.

#### 2. POST /api/v1/health/probe

Purpose: Device 1 server checks whether target URLs answer HTTP 200. Added in Build 4.3 so the Admin health bar does not depend on CORS from other devices.

Headers: `Content-Type: application/json`.
Body:

```json
{
  "targets": {
    "kong": "http://100.118.239.37:8000",
    "kiosk": "http://100.118.239.37:3000",
    "pos": "http://100.83.133.63:3000"
  }
}
```

Rules from the code:

- Up to 20 targets are processed in parallel.
- Only hostnames matching Tailscale range `100.64.x.x` to `100.127.x.x`, `localhost`, or `127.0.0.1` are accepted. Any other host returns false.
- Only `http` and `https` schemes are accepted.
- When the target key is `kong` and the path is not `/api/v1/health`, the path is rewritten to `/api/v1/health`.
- Each request uses a 6 second timeout and does not follow redirects.
- A target returns true only for HTTP status 200.

Response 200:

```json
{ "kong": true, "kiosk": true, "pos": true }
```

Status codes: 200. Invalid URLs return false inside the map, not an HTTP error.

Used by: Device 1 Admin dashboard health bar.

#### 3. GET /api/v1/erpnext/status

Purpose: ERPNext configuration state and last error.

Response 200:

```json
{
  "enabled": true,
  "last_error": null,
  "pending": 0
}
```

- `enabled` is true only when `ERPNEXT_URL`, `ERPNEXT_API_KEY`, and `ERPNEXT_API_SECRET` are set.
- `last_error` holds the last ERPNext failure message or null.
- `pending` is the number of orders with `erp_pending` true.

Status codes: 200.

Used by: diagnostics and monitoring.

### 4.2 Menu and availability

#### 4. GET /api/v1/menu

Purpose: return the seeded menu with current prices. When ERPNext is enabled the names and prices are refreshed from ERPNext Item and Item Price records at startup and every 30 seconds.

Response 200: array of menu items. Example element:

```json
{
  "item_code": "item_classic_cheese_pizza",
  "item_name": "Classic Cheese Pizza",
  "item_group": "pizza",
  "selling_price_in_php": 350,
  "item_description": "Traditional mozzarella cheese and tomato sauce base.",
  "image": "assets/item_classic_cheese_pizza.jpg"
}
```

Status codes: 200.

Used by: Device 2 Kiosk, Device 1 Admin, launcher connectivity checks.

#### 5. GET /api/v1/availability

Purpose: map of item codes marked unavailable. An absent code is available.

Response 200:

```json
{ "item_chica_s_party_cupcake": false }
```

Status codes: 200.

Used by: Kiosk, POS, Admin.

#### 6. PUT /api/v1/availability/:code

Purpose: mark an item sold out or available.

Path parameter: `code`, the item code, URL encoded.
Headers: `Content-Type: application/json`.
Body:

```json
{ "available": false }
```

Setting `available` to false stores the code as unavailable. Any other value removes the code and makes the item available.

Response 200: the full availability map.

Status codes: 200, 404 `unknown_item`, 400 `bad_json`.

Used by: Admin menu availability panel.

### 4.3 Orders

#### 7. GET /api/v1/orders

Purpose: list orders with optional filters.

Query parameters:

| Parameter | Meaning |
|---|---|
| `active=1` | Only `preparing` and `ready` |
| `unpaid=1` | Orders with no payment and status not `cancelled` |
| `status=preparing,ready` | Comma separated status list |
| `since=<ISO timestamp>` | Orders created at or after the timestamp |

No parameters returns all orders.

Response 200: array of order objects. Example: see section 4.10.

Status codes: 200.

Used by:
- Device 2 Kiosk: `status=preparing` for pickup numbering
- Device 3 POS: `unpaid=1` for the unpaid kiosk order lobby
- Device 4 KDS: `active=1`
- Device 5 Monitor: `active=1`
- Device 1 Admin: `since=` polling for live orders

#### 8. POST /api/v1/orders

Purpose: create an order from the kiosk or the cashier POS.

Headers: `Content-Type: application/json`.
Body fields:

| Field | Type | Required | Notes |
|---|---|---|---|
| `source` | string | no | `kiosk` or `pos`, default `kiosk` |
| `items` | array | yes | Each entry `item_code`, `qty` 1 to 99, optional `mods` array up to 10 strings of 40 characters, optional `note` up to 140 characters |
| `order_type` | string | no | Text containing `dine` or `take`, case insensitive |
| `party_size` | integer | Dine-in only | 1 to 40 |
| `tables` | array | no | If provided and Dine-in, must be free integers 1 to 20 |
| `eta` | string | no | Maximum 20 characters |
| `discount` | object | no | `{ "type": "Senior" }` or `{ "type": "PWD" }`, 20% discount and VAT exempt |
| `payment` | object | POS only | `{ "method": "Cash" or "GCash" or "PayPal", "tendered", "change", "reference" }` |

Behavior:

- Unknown item codes return 400 `unknown_item`.
- Empty item list returns 400 `empty_order`.
- Unavailable items return 409 `sold_out` unless the order is a sample.
- Status is `awaiting_payment` for kiosk orders and `preparing` for POS orders.
- A Dine-in order without explicit tables gets automatic table assignment. Party 1 to 2 chooses from tables 1 to 10. Party 3 and above chooses from tables 11 to 20. Parties above 4 need `ceil(party / 4)` tables, at least 2, and the server prefers contiguous free tables.
- If no table is free `table_note` is set to `No table free: cashier to assign a table`.
- When more than one table is assigned `table_note` is `Combined tables: please confirm with staff`.
- If a POS order includes payment, the payment is validated, status is `preparing`, stock is deducted, and an ERPNext Stock Entry issue is queued.

Example request:

```json
{
  "source": "kiosk",
  "order_type": "Dine-in",
  "party_size": 2,
  "items": [
    { "item_code": "item_classic_cheese_pizza", "qty": 1, "note": "Extra cheese" }
  ]
}
```

Response 201:

```json
{
  "order_no": 1,
  "status": "awaiting_payment",
  "created": "2026-12-20T10:00:00.000Z",
  "source": "kiosk",
  "order_type": "Dine-in",
  "items": [
    {
      "item_code": "item_classic_cheese_pizza",
      "item_name": "Classic Cheese Pizza",
      "qty": 1,
      "rate": 350,
      "image": "assets/item_classic_cheese_pizza.jpg",
      "mods": [],
      "note": "Extra cheese"
    }
  ],
  "subtotal": 350,
  "discount": null,
  "tax": 42,
  "tax_rate": 0.12,
  "total": 392,
  "party_size": 2,
  "tables": [1]
}
```

Status codes: 201, 400 `bad_json`, `empty_order`, `unknown_item`, `bad_payment_method`, `cash_too_low`. 409 `sold_out`, `table_taken`. 413 `too_large`.

Used by: Device 2 Kiosk, Device 3 POS.

#### 9. POST /api/v1/orders/bulk

Purpose: create demo sample orders for the Admin dashboard.

Headers: `Content-Type: application/json`.
Body: `{ "orders": [ ... ] }`. Each entry accepts the same fields as `POST /orders` plus `created` as an ISO date. Maximum 200 entries.
Behavior: sample orders are created with `status: "completed"`, `source: "sample"`, `sample: true`, payment in Cash, and no stock deduction. An invalid date falls back to the current time.

Response 201:

```json
{ "created": 10 }
```

Status codes: 201, 400 `bad_json`, `unknown_item`, `empty_order`.

Used by: Admin dashboard button Load sample orders (demo).

#### 10. DELETE /api/v1/orders?sample=1

Purpose: remove demo sample orders.

Query parameter: `sample` must be present, for example `1`. Any request without it is rejected.

Response 200:

```json
{ "removed": 10 }
```

Status codes: 200, 400 `only_sample_orders_can_be_deleted`.

Used by: Admin dashboard button Remove sample orders.

#### 11. POST /api/v1/orders/reset

Purpose: delete all orders and reset the order counter to 0, so the next order is number 1.

Headers: none.
Body: none or `{}`.

Response 200:

```json
{ "ok": true, "seq": 0 }
```

Status codes: 200.

Used by: Admin dashboard button Reset order numbers to #001.

#### 12. PATCH /api/v1/orders/:no

Purpose: update an existing order. This route drives payment, kitchen progression, voiding, and item edits.

Path parameter: `no`, the order number.

Body fields, all optional:

| Field | Effect |
|---|---|
| `items` | Rebuild the order items, totals, and discount from the same rules as `POST /orders` with stock checks skipped |
| `order_type` | Change dining mode while unpaid. Changing to Take-out clears tables. Changing to Dine-in assigns tables when none exist |
| `party_size` | Set party size 1 to 40 |
| `tables` | Dine-in only. Replace tables after conflict check |
| `rush` | Boolean kitchen priority flag |
| `status` | One of `awaiting_payment`, `preparing`, `ready`, `completed`, `cancelled` |
| `payment` | Apply a payment object |

Rules enforced by the server:

- A cancelled order cannot be reopened and cannot accept payment. Returns 409 `order_voided`.
- A kiosk order in `awaiting_payment` cannot move to another status without a payment object. Returns 409 `payment_required`.
- When a payment is applied and status is still `awaiting_payment`, status becomes `preparing`, `ordered_at` is set to the previous `created`, and `created` is set to now so the kitchen timer starts at payment.
- Stock is deducted once on the first payment application.
- Setting status `cancelled` restores deducted stock and removes or reverses the ERPNext Material Issue.
- Setting status `completed` on a paid, non-sample order sets `erp_pending` true and triggers ERPNext Sales Invoice sync.
- Setting status `ready` fills `ready_at`. Setting `completed` fills `completed_at`.
- Cash payment requires `tendered >= total`. Returns 400 `cash_too_low`.
- Invalid method returns 400 `bad_payment_method`.

Example request. Cashier takes payment then marks the order ready:

```json
{ "payment": { "method": "Cash", "tendered": 500, "change": 108 }, "status": "ready" }
```

Response 200: the updated order object.

Status codes: 200, 400 `bad_json`, `bad_status`, `bad_payment_method`, `cash_too_low`, `unknown_item`, `empty_order`. 404 `order_not_found`. 409 `order_voided`, `payment_required`, `table_taken`. 413 `too_large`.

Used by: Device 3 POS for payment, void, and item edits. Device 4 KDS for rush toggle, ready, and completed.

### 4.4 Inventory and restocking

#### 13. GET /api/v1/inventory

Purpose: inventory definitions and current stock.

Behavior: when ERPNext is enabled and no stock jobs are queued, stock levels are refreshed from the ERPNext Bin list for the configured warehouse.

Response 200:

```json
[
  {
    "item_code": "inv_pizza_dough",
    "item_name": "Pizza Dough Balls",
    "uom": "pcs",
    "category": "Dough & Bakery",
    "stock_qty": 120,
    "reorder_level": 40
  }
]
```

Status codes: 200.

Used by: Device 4 KDS prep stock sidebar, Device 1 Admin inventory panel.

#### 14. PUT /api/v1/inventory/:code

Purpose: set the stock level of one inventory item.

Path parameter: `code`, the inventory item code, URL encoded.
Headers: `Content-Type: application/json`.
Body:

```json
{ "stock_qty": 25 }
```

Behavior: negative values become 0. When ERPNext is enabled the server first posts a Stock Reconciliation to ERPNext. If that fails the local value is not changed and 502 is returned.

Response 200:

```json
{ "item_code": "inv_pizza_dough", "stock_qty": 25 }
```

Status codes: 200, 404 `unknown_inventory_item`, 502 `erpnext_failed`, 400 `bad_json`.

Used by: Admin inventory panel Save action.

#### 15. GET /api/v1/restocks

Purpose: list restock requests, newest first.

Response 200: array of restock request objects. Example in section 2.

Status codes: 200.

Used by: Admin Recent restocks list.

#### 16. POST /api/v1/restocks

Purpose: quick restock of an inventory item. Raises local stock to the normal level from `inventory_items.json`, or adds the reorder level when current stock is already above normal.

Headers: `Content-Type: application/json`.
Body:

```json
{ "item_code": "inv_mushrooms" }
```

Behavior: the restock is stored with status `received`, local stock increases by the added quantity, and an ERPNext Material Receipt job is queued when ERPNext is enabled.

Response 201:

```json
{
  "id": 3,
  "item_code": "inv_mushrooms",
  "item_name": "Mushrooms",
  "requested_qty": 4,
  "uom": "kg",
  "status": "received",
  "requested_at": "2026-12-20T10:15:00.000Z"
}
```

Status codes: 201, 404 `unknown_inventory_item`, 400 `bad_json`.

Used by: Admin inventory quick restock action.

#### 17. PATCH /api/v1/restocks/:id

Purpose: update the status text of a restock request.

Path parameter: `id`, the restock request id.
Headers: `Content-Type: application/json`.
Body:

```json
{ "status": "received" }
```

Response 200: the updated restock request.

Status codes: 200, 404 `restock_not_found`, 400 `bad_json`.

Used by: no current frontend call found in the submitted source. Retained as an API operation.

### 4.5 Employees and attendance

#### 18. GET /api/v1/employees

Purpose: list employees in public form. PIN, failed attempt counter, and lock timestamp are removed.

Response 200: array of employee public objects. Example:

```json
[
  {
    "id": 1,
    "code": "EMP-001",
    "name": "Juan Dela Cruz",
    "role": "Cashier",
    "photo": "",
    "rate": 80,
    "rate_type": "Hourly",
    "salary": 0,
    "salary_period": "Monthly",
    "logs": [],
    "shifts": [
      { "id": "m9x1a2", "in": "2026-12-20T08:00:00.000Z", "out": null, "manual": false }
    ],
    "has_pin": true,
    "clocked_in": true,
    "since": "2026-12-20T08:00:00.000Z",
    "total_hours": 2,
    "shift_count": 1,
    "gross_pay": 160
  }
]
```

Status codes: 200.

Used by: Device 1 Admin Employees Directory.

#### 19. POST /api/v1/employees

Purpose: create an employee.

Headers: `Content-Type: application/json`.
Body:

```json
{
  "name": "Juan Dela Cruz",
  "role": "Cashier",
  "photo": "",
  "rate": 80,
  "rate_type": "Hourly",
  "pin": "1234",
  "salary": 500,
  "salary_period": "Daily"
}
```

Notes:

- `name` is required, maximum 80 characters.
- `code` is generated as `EMP-001`, `EMP-002`, and so on.
- `pin` is optional. When present it must be exactly four digits. Returns 400 `pin_must_be_4_digits` otherwise.
- `rate_type` accepts `Hourly` or `Daily`. Default `Hourly`.
- `salary_period` accepts `Daily`, `Weekly`, or `Monthly`. Default `Monthly`.

Response 201: employee public object.

Status codes: 201, 400 `name_required`, `pin_must_be_4_digits`, `bad_json`.

Used by: Admin Add employee form.

#### 20. PATCH /api/v1/employees/:id

Purpose: edit an employee.

Path parameter: `id`, numeric employee id.
Body: any of `name`, `role`, `photo`, `rate`, `rate_type`, `pin`, `salary`, `salary_period` with the same validation as creation.

Response 200: employee public object.

Status codes: 200, 404 `employee_not_found`, 400 `pin_must_be_4_digits`, `bad_json`.

Used by: Admin Edit Pay and employee edit action.

#### 21. DELETE /api/v1/employees/:id

Purpose: remove an employee.

Response 200:

```json
{ "removed": 1 }
```

Status codes: 200, 404 `employee_not_found`.

Used by: Admin employee Remove action.

#### 22. POST /api/v1/employees/:id/clock

Purpose: Admin override to clock an employee in or out.

Body:

```json
{ "action": "in" }
```

`action` is `in` or `out`. The shift is recorded with `manual: true`. No PIN is required for this admin route.

Response 200: employee public object.

Status codes: 200, 400 `bad_action`, 404 `employee_not_found`, 409 `already_clocked_in` or `not_clocked_in`.

Used by: Admin Time In and Time Out buttons.

#### 23. POST /api/v1/portal/me

Purpose: Employee Portal sign in and fetch own attendance record.

Body:

```json
{ "code": "EMP-001", "pin": "1234" }
```

Notes:

- `code` is compared case-insensitively.
- If the employee has a PIN, the supplied PIN must match.
- Five failed attempts set a 60 second lock and reset the counter. A locked account returns 429 `too_many_attempts`.
- Wrong code or PIN returns 401 `bad_credentials`.
- An employee without a PIN can sign in with the code only.

Response 200: employee public object plus `shifts` with a computed `hours` field per shift.

Status codes: 200, 401 `bad_credentials`, 429 `too_many_attempts`, 400 `bad_json`.

Used by: Device 6 Employee Portal sign in and refresh.

#### 24. POST /api/v1/portal/clock

Purpose: Employee Portal clock in or clock out.

Body:

```json
{ "code": "EMP-001", "pin": "1234", "action": "in" }
```

Same authentication rules as `/portal/me`. Calls the same clock logic and returns the updated record in the same shape as `/portal/me`.

Status codes: 200, 400 `bad_action`, `bad_json`, 401 `bad_credentials`, 409 `already_clocked_in`, `not_clocked_in`, 429 `too_many_attempts`.

Used by: Device 6 Employee Portal Clock In and Clock Out.

#### 25. POST /api/v1/employees/:id/logs

Purpose: legacy manual attendance entry.

Body:

```json
{ "date": "2026-12-20", "time_in": "08:00", "time_out": "17:00" }
```

`date` is required, maximum 10 characters. Logs are prepended and capped at 60 entries.

Response 201: full internal employee object, including fields other endpoints hide.

Status codes: 201, 400 `date_required`, `bad_json`, 404 `employee_not_found`.

Used by: no current frontend call was found in the submitted source. Retained for legacy manual attendance entry. The current portal uses shifts.

#### 26. DELETE /api/v1/employees/:id/logs/:idx

Purpose: remove one legacy attendance log by array index.

Response 200: full internal employee object.

Status codes: 200, 404 `employee_not_found` or `log_not_found`.

## 5. Order status state machine

```mermaid
stateDiagram-v2
  [*] --> awaiting_payment: kiosk POST /orders
  [*] --> preparing: POS POST /orders with payment
  awaiting_payment --> preparing: PATCH payment
  awaiting_payment --> cancelled: POS lobby Void
  preparing --> ready: KDS Bump
  ready --> completed: KDS Picked up
  preparing --> cancelled: POS Void order
  ready --> cancelled: POS Void order
  completed --> [*]
  cancelled --> [*]
```

A kiosk order cannot leave `awaiting_payment` without payment. A cancelled order cannot accept payment or reopen. Stock is deducted on first payment and restored on cancellation.

## 6. ERPNext integration detail

Configured by environment variables on Device 1, never by API callers.

| Variable | Purpose |
|---|---|
| `ERPNEXT_URL` | Base URL of the ERPNext site |
| `ERPNEXT_API_KEY` | API token key |
| `ERPNEXT_API_SECRET` | API token secret |
| `ERPNEXT_COMPANY` | Company used on documents |
| `ERPNEXT_WAREHOUSE` | Warehouse used for Bin, Stock Entry, and Reconciliation |
| `ERPNEXT_CUSTOMER` | Optional, default `Walk-in Customer` |
| `ERPNEXT_VAT_ACCOUNT` | Optional, adds a VAT row to Sales Invoice |
| `ERPNEXT_PRICE_LIST` | Optional, default `Standard Selling` |
| `ERPNEXT_VALUATION_RATE` | Optional fallback receipt cost, default 1 |
| `ERPNEXT_TZ_OFFSET` | Optional hour offset for HR check-in timestamps, default 8 |
| `ERPNEXT_EMP_GENDER` | Optional employee gender, default `Other` |

ERPNext documents created or read:

| ERPNext document | Trigger |
|---|---|
| Item and Item Price list | Menu name and price refresh at startup and every 30 seconds |
| Bin list | `GET /inventory` when the stock queue is empty |
| Sales Invoice | Order paid and completed, with `po_no = REST-<created timestamp>` for duplicate protection |
| Stock Entry Material Issue | Order paid |
| Stock Entry Material Receipt | Restock or void reversal |
| Stock Reconciliation | `PUT /inventory/:code` |
| Employee and Employee Checkin | Employee creation and clock actions when HRMS is available. Dropped after five failed attempts |

The background sync runs at startup and every 30 seconds. Orders and attendance continue to work locally when ERPNext is unavailable. Failed stock jobs stay in the queue and retry. Failed HR jobs are dropped after five attempts and marked `unavailable`.

## 7. Authentication summary

| Route group | Authentication |
|---|---|
| Health, menu, availability, orders, inventory, restocks, employees | None. Network access control only |
| `/portal/me`, `/portal/clock` | Employee ID plus optional four-digit PIN in the request body. Five failed attempts lock the account for 60 seconds |

The API has no token or session mechanism. Do not expose it to the public internet.
