# Database Documentation and Scripts

**System:** Freddy Fazbear's Pizzeria Restaurant Management System
**Database owner:** Device 1, Restaurant API on port 4000
**Storage engine:** JSON file persistence. There is no SQL database in this build.
**Document date:** 2026-12-20
**Source of truth:** `api/server.js` and `api/erpnext.js` in `01-Source-Code/Device1-ERPNext-Admin-Build4.3/device1-erpnext-admin-build4/`

## 1. Technology

| Item | Value |
|---|---|
| Database technology | Single JSON document file stored on the Device 1 host |
| File path | `device1-erpnext-admin-build4/api-data/db.json` |
| Path inside container | `/data/db.json`, mounted from `./api-data:/data` |
| Writer | `api/server.js`, Node.js built-in `fs` module, no npm dependencies, no database driver |
| Write method | Write to `db.json.tmp`, then `fs.renameSync` to `db.json`, which replaces the file atomically |
| Read method | `JSON.parse(fs.readFileSync(db.json))` at startup, merged over default values |
| Seed source | `data/menu_items.json`, `data/inventory_items.json`, `data/recipes.json`, mounted read only at `/seed` |
| Key environment variables | `PORT` default 4000, `DATA_DIR` default `./data` inside the API folder, `SEED_DIR` default `./seed` |
| Container defaults | Compose sets `DATA_DIR=/data` and `SEED_DIR=/seed` |
| Concurrency | Single Node.js process. Requests are handled in one event loop with no external lock |

This document replaces the "SQLite" label that appears in the Device 1 `README.md` title and in older project notes. Those notes are inaccurate. `api/package.json` contains no dependencies, and `server.js` stores everything in one JSON file.

## 2. Files in this folder

| File | Purpose |
|---|---|
| `README.md` | This document: schema, relationships, initialization, backup, and reset procedure |
| `schema/db.schema.json` | JSON Schema draft 2020-12 describing `db.json` and all nested object shapes |
| `seed/menu_items.json` | Seed menu, 11 items across 4 groups: beverages, desserts, pizza, sides |
| `seed/inventory_items.json` | Seed inventory definitions, 22 items across 8 categories |
| `seed/recipes.json` | Ingredient usage per menu item, 11 recipe entries |
| `init-reset.ps1` | PowerShell script to inspect `db.json` or back it up and replace it with an empty database |

The seed files are copies of the files shipped in the Device 1 source. The copy in `01-Source-Code` is the live one.

## 3. Top-level structure of db.json

| Key | Type | Meaning |
|---|---|---|
| `seq` | integer | Last issued order number. Next order is `seq + 1` |
| `orders` | array | All orders, oldest first |
| `availability` | object | Map of menu item code to `false` for sold out items. Absent key means available |
| `inventory` | object | Map of inventory item code to current stock quantity |
| `employees` | array | Employee records including private PIN fields and shifts |
| `empSeq` | integer | Last issued employee id. Code is `EMP-` plus id padded to 3 digits |
| `restocks` | array | Restock request records, newest first |
| `restockSeq` | integer | Last issued restock request id |
| `erpQueue` | array | Optional. Pending ERPNext Stock Entry jobs |
| `hrQueue` | array | Optional. Pending ERPNext Employee and Employee Checkin jobs |

Initial skeleton written by the API defaults:

```json
{
  "seq": 0,
  "orders": [],
  "availability": {},
  "inventory": {},
  "employees": [],
  "empSeq": 0,
  "restocks": [],
  "restockSeq": 0
}
```

## 4. Collections and fields

The full field types and constraints are in `schema/db.schema.json`. The tables below summarize the "tables" of this document store.

### 4.1 orders

| Field | Type | Notes |
|---|---|---|
| `order_no` | integer | Matches `seq` at creation |
| `status` | string | `awaiting_payment`, `preparing`, `ready`, `completed`, `cancelled` |
| `created` | ISO timestamp | Kitchen timer start. For kiosk orders the original time moves to `ordered_at` at payment |
| `source` | string | `kiosk`, `pos`, `sample` |
| `order_type` | string | `Dine-in` or `Take-out` |
| `eta` | string | Optional |
| `items` | array | Order lines: `item_code`, `item_name`, `qty`, `rate`, `image`, `mods`, `note` |
| `subtotal`, `tax`, `total` | number | Computed by the server |
| `discount` | object or null | `type` Senior or PWD, `pct` 20, `amount` |
| `tax_rate` | number | `0.12` or `0` |
| `party_size` | integer | Dine-in only |
| `tables` | array of integer | 1 to 20 |
| `table_note` | string | No table free or combined tables notice |
| `payment` | object or null | `method` Cash, GCash, or PayPal, `paid`, `amount`, `paid_at`, optional `reference`, `tendered`, `change` |
| `rush` | boolean | Kitchen priority flag |
| `ready_at`, `completed_at`, `cancelled_at`, `ordered_at` | ISO timestamp | Lifecycle timestamps |
| `stock_used` | object | Inventory code to quantity deducted on payment |
| `stock_restored` | boolean | Set after void restores stock |
| `erp_pending` | boolean | Waiting for Sales Invoice |
| `erp_invoice` | string | ERPNext Sales Invoice name |
| `issue_rates` | object | Valuation rates returned by ERPNext Material Issue |
| `sample` | boolean | Demo orders created by `POST /orders/bulk` |

### 4.2 availability

Map of menu item code to boolean. Only sold out items appear, always with value `false`. Example: `{ "item_classic_cheese_pizza": false }`.

### 4.3 inventory

Map of inventory item code to number. `GET /inventory` merges this map over the 22 seed definitions, so a missing code falls back to its seed `stock_qty`. Example: `{ "inv_pizza_dough": 120, "inv_mozzarella": 18 }`.

### 4.4 employees

| Field | Type | Notes |
|---|---|---|
| `id` | integer | Primary identifier |
| `code` | string | `EMP-001` format |
| `name`, `role`, `photo` | string | Directory fields |
| `rate`, `rate_type` | number, string | Pay rate, `Hourly` or `Daily` |
| `pin` | string | Private, four digits, optional. Not returned by the public views; the legacy `/employees/:id/logs` routes return the full internal employee record including the PIN |
| `salary`, `salary_period` | number, string | `Daily`, `Weekly`, or `Monthly` |
| `shifts` | array | `{ id, in, out, manual }`. Newest first. Capped at 500 |
| `logs` | array | Legacy manual attendance entries. Capped at 60 |
| `fails`, `lock_until` | integer | Private portal lockout state |
| `erp_name`, `erp_sync`, `erp_error` | string | ERPNext HRMS sync state |

### 4.5 restocks

`id`, `item_code`, `item_name`, `requested_qty`, `uom`, `status`, `requested_at`.

### 4.6 erpQueue and hrQueue

- `erpQueue` entries: `kind` issue or receipt, `order_no`, `items` array of `{ item_code, qty }`, optional `rates`, unique `ref`, `attempts`, optional `error`.
- `hrQueue` entries: `kind` employee or checkin, `emp_id`, optional `log_type` IN or OUT, optional `time`, `attempts`.

## 5. Relationships

The JSON file has no database engine, so no foreign keys or indexes exist. Relationships are enforced in `api/server.js`.

| From | To | Rule |
|---|---|---|
| `orders.order_no` | `seq` | Monotonic counter, unique per order |
| `orders.items[].item_code` | `menu_items.json` | Must exist in the seed menu, otherwise 400 `unknown_item` |
| `orders.stock_used` keys | `inventory_items.json` | Keys come from `recipes.json` ingredient codes |
| `orders.payment.method` | Payment methods | Must be Cash, GCash, or PayPal |
| `orders.tables` | Tables 1 to 20 | Active orders cannot share a table |
| `availability` keys | `menu_items.json` | Must be a known menu item code |
| `inventory` keys | `inventory_items.json` | Must be a known inventory item code |
| `recipes.json` keys | `menu_items.json` | One recipe per menu item |
| `recipes.json` values | `inventory_items.json` | Ingredient codes and quantities |
| `restocks.item_code` | `inventory_items.json` | Must exist, otherwise 404 |
| `employees.id` | `empSeq` | Monotonic counter, unique per employee |
| `employees.code` | Employee id | `EMP-` plus id padded to 3 digits. Used as portal login |
| `employees.shifts[].in/out` | Employee id | Stored inside the employee record |
| `erpQueue.order_no` | `orders.order_no` | Zero for restock receipts |
| `hrQueue.emp_id` | `employees.id` | Employee id |

Referential integrity is checked on write. Deleting an order or employee does not cascade because the only delete paths are sample order cleanup, full order reset, and employee removal.

## 6. Initialization

Initialization is automatic and needs no script.

1. On container start `server.js` reads the three seed files from `SEED_DIR`.
2. It builds the in-memory `menu` array and `invDefs` inventory definitions.
3. It attempts to read `DATA_DIR/db.json`. When the file is absent it logs `Starting with a fresh database` and keeps the default skeleton.
4. The first `save()` call creates `db.json` through a temporary file and rename.
5. Inventory values for codes not present in the saved file fall back to the seed `stock_qty`.

ERPNext item setup is a separate one-time helper. Inside the Device 1 API container run:

```powershell
docker compose exec restaurant-api node erp-setup.js
```

The script creates missing ERPNext Item records and the walk-in Customer. It is safe to re-run.

## 7. Inspect the database

Run the PowerShell script from this folder:

```powershell
.\init-reset.ps1 -Device1Folder "C:\path\to\device1-erpnext-admin-build4"
```

The script checks that the folder contains `api\server.js` and prints counts for orders, availability flags, inventory levels, employees, and restocks.

Direct read from the host:

```powershell
Get-Content "C:\path\to\device1-erpnext-admin-build4\api-data\db.json" -Raw | ConvertFrom-Json
```

## 8. Reset procedures

### 8.1 Clear orders only, keep employees and inventory

Use the Admin button Reset order numbers to #001, or call the API:

```powershell
curl.exe -X POST http://localhost:4000/api/v1/orders/reset
```

This sets `orders` to `[]` and `seq` to 0. It does not touch employees, inventory, restocks, or queues.

### 8.2 Remove demo sample orders only

Admin button Remove sample orders, or:

```powershell
curl.exe -X DELETE "http://localhost:4000/api/v1/orders?sample=1"
```

### 8.3 Full database reset

1. Stop the Device 1 stack so the in-memory database is not saved again:

```powershell
cd "C:\path\to\device1-erpnext-admin-build4"
docker compose down
```

2. Run the reset script:

```powershell
.\init-reset.ps1 -Device1Folder "C:\path\to\device1-erpnext-admin-build4" -Reset
```

3. The script copies the current file to `api-data\db.backup-<timestamp>.json` and writes an empty skeleton.
4. Start the stack again:

```powershell
docker compose up -d --build
```

5. Inventory falls back to the seed levels and the menu is reloaded from the seed files.

### 8.4 Restore a backup

1. Run `docker compose down`.
2. Copy the chosen `db.backup-<timestamp>.json` over `api-data\db.json`.
3. Run `docker compose up -d --build`.

## 9. Backup and migration

- Backup is a copy of one file, `api-data/db.json`.
- To move data to another machine, stop the API, copy the whole `api-data` folder, and start the API on the new machine.
- To change the menu or stock definitions, edit the seed files in `data/` and restart the API. Changes to `menu_items.json` and `inventory_items.json` take effect at startup.
- Schema changes are made in `api/server.js`. There are no migration files because the store is a single JSON document merged over defaults at load time.

## 10. Format note for the submission

The Classroom requirement uses the title "Database scripts", which usually means `.sql` files. This build has no SQL database and no SQL scripts are used at runtime. This folder provides the equivalent artifacts for the actual implementation: a JSON Schema file, the seed data, and an initialization and reset script. The requirement was confirmed through the group leader: the JSON Schema, seed files, and reset script are accepted. No `.sql` files are required.
