# System Architecture

**System:** Freddy Fazbear's Pizzeria Restaurant Management System
**Group:** BSECE 1-1, Group 6, Presenter #1
**Document date:** 2026-12-20
**Sources:** Device 1 Build 4.3 and Devices 2 to 6 Build 4.2 source, build notes, live `tailscale status --json`

## 1. Architecture summary

The system is six separate deployments on six separate machines joined by a Tailscale WireGuard network. Each device runs its own Docker Compose project and is started, stopped, and updated on its own.

- Device 1 owns all persistent data and the only backend process.
- Device 2 runs Kong CE as the single API gateway and also hosts the Customer Kiosk.
- Devices 3, 4, 5, and 6 are independent nginx web frontends that call the backend only through Kong.
- Device 1 Admin calls its own API through the local nginx proxy.
- ERPNext is an external SaaS or self-hosted ERP reached from Device 1 over HTTPS with API token authentication.

This satisfies the microservices requirement because each service is a distinct process in a distinct deployment unit on a distinct host, with explicit network contracts between them. The system is not one application split into folders.

## 2. Diagram

Mermaid source is in `architecture.mmd`. Rendered image is in `architecture.png`.

```mermaid
flowchart TB
  subgraph DEV2["Device 2 - laptop-j78aqhmc - 100.118.239.37"]
    direction TB
    KIOSK["Customer Kiosk<br/>nginx :3000<br/>web/config.js uses location.hostname:8000"]
    KONG["Kong CE 3.4 DB-less<br/>proxy :8000<br/>admin 127.0.0.1:8001<br/>route /api/v1 to Device 1"]
  end

  subgraph DEV3["Device 3 - johns-macbook-air - 100.83.133.63"]
    POS["Cashier POS<br/>nginx :3000"]
  end

  subgraph DEV4["Device 4 - laptop-4fi9pue0 - 100.114.95.69"]
    KDS["Kitchen Display System<br/>nginx :3000"]
  end

  subgraph DEV5["Device 5 - desktop-bg8kfd4 - 100.88.45.23"]
    MON["Customer Order Monitor<br/>nginx :3000"]
  end

  subgraph DEV6["Device 6 - desktop-mi4au3c - 100.70.163.86"]
    PORTAL["Employee Portal<br/>nginx :3000"]
  end

  subgraph DEV1["Device 1 - win10-04192025 - 100.105.53.114"]
    ADMIN["Admin Dashboard<br/>nginx :3000"]
    PROXY["nginx /api/ proxy"]
    API["Restaurant API<br/>Node.js 20 :4000<br/>server.js + erpnext.js"]
    DB[("api-data/db.json<br/>orders, availability, inventory,<br/>employees, restocks, queues")]
  end

  ERP["ERPNext REST API<br/>Items, Item Price, Bin,<br/>Sales Invoice, Stock Entry,<br/>Stock Reconciliation, HRMS Checkin"]

  KIOSK -->|"http :8000 /api/v1"| KONG
  POS -->|"http :8000 /api/v1"| KONG
  KDS -->|"http :8000 /api/v1"| KONG
  MON -->|"http :8000 /api/v1"| KONG
  PORTAL -->|"http :8000 /api/v1"| KONG
  KONG -->|"http :4000 /api/v1"| API
  ADMIN --> PROXY
  PROXY -->|"http :4000"| API
  API -->|"read and atomic write"| DB
  API -->|"https token auth"| ERP
```

## 3. Components and responsibilities

| Device | Hostname | Tailscale IP | Containers | Ports | Responsibility |
|---|---|---|---|---|---|
| 1 | win10-04192025 | 100.105.53.114 | `restaurant-api` built from `node:20-alpine`, `web` from `nginx:1.27-alpine` | 4000 API, 3000 Admin | Data owner, business rules, ERPNext integration, Admin dashboard |
| 2 | laptop-j78aqhmc | 100.118.239.37 | `kong` from `kong:3.4`, `web` nginx | 8000 Kong proxy, 127.0.0.1:8001 admin API, 3000 Kiosk | API gateway, CORS enforcement, Customer Kiosk |
| 3 | johns-macbook-air | 100.83.133.63 | `web` nginx | 3000 | Cashier POS |
| 4 | laptop-4fi9pue0 | 100.114.95.69 | `web` nginx | 3000 | Kitchen Display System |
| 5 | desktop-bg8kfd4 | 100.88.45.23 | `web` nginx | 3000 | Customer Order Monitor |
| 6 | desktop-mi4au3c | 100.70.163.86 | `web` nginx | 3000 | Employee Portal |

All containers use `restart: always` and have Docker health checks.

| Container | Health check |
|---|---|
| Device 1 `restaurant-api` | Node fetch on `http://127.0.0.1:4000/api/v1/health`, interval 15 s, timeout 5 s, retries 5, start period 10 s |
| Device 1 `web` | busybox `wget` on `http://127.0.0.1/`, interval 15 s |
| Device 2 `kong` | `kong health`, interval 15 s, start period 20 s |
| Device 2 to 6 `web` | busybox `wget` on `http://127.0.0.1/`, interval 15 s |

## 4. Kong CE gateway

Configuration file: `Device2-Kong-Kiosk-Build4.2/device2-kong-kiosk-build4/kong/kong.yml`

- Runtime mode: `KONG_DATABASE=off`, declarative configuration loaded from `/usr/local/kong/declarative/kong.yml`.
- One service named `restaurant-api` with upstream `http://100.105.53.114:4000`.
- One route named `api-v1` with path `/api/v1` and `strip_path: false`.
- One plugin, `cors`, with origins:
  - `http://localhost:3000`
  - `http://127.0.0.1:3000`
  - regex `http://100.(64-127).x.x:3000` written as `http://100\.(6[4-9]|[7-9]\d|1[01]\d|12[0-7])\.\d+\.\d+:3000`
- Allowed methods: GET, POST, PUT, PATCH, DELETE, OPTIONS.
- Allowed headers: Accept, Content-Type, Authorization.
- Exposed headers: Date. Max age 3600 seconds.

Every API call from Devices 2 to 6 passes through this gateway, which gives one place to observe traffic in `docker compose logs` on Device 2 and one place to enforce allowed origins.

## 5. Frontend configuration

| Device | File | Value |
|---|---|---|
| 1 | `web/config.js` | `window.NODES` with the six device URLs for the health bar: Kong and Kiosk on 100.118.239.37, POS on 100.83.133.63, KDS on 100.114.95.69, Monitor on 100.88.45.23, Portal on 100.70.163.86. Admin API calls are relative to the same host |
| 2 | `web/config.js` | `window.API_BASE = 'http://' + location.hostname + ':8000'` so the kiosk uses the same laptop as Kong |
| 3 | `web/config.js` | `const KONG_IP = '100.118.239.37'` then `API_BASE = 'http://' + KONG_IP + ':8000'` |
| 4 | `web/config.js` | Same as Device 3 |
| 5 | `web/config.js` | Same as Device 3 |
| 6 | `web/config.js` | Same as Device 3 |

Device 1 nginx proxies location `/api/` to `http://restaurant-api:4000`. All six nginx configurations send `Access-Control-Allow-Origin: *` and `Cache-Control: no-cache`.

## 6. Backend design on Device 1

### 6.1 Process

`api/server.js` uses only the Node.js built-in `http`, `fs`, and `path` modules. `api/package.json` has no dependencies. The container is built from `node:20-alpine`, copies `package.json`, `server.js`, `erpnext.js`, and `erp-setup.js`, exposes port 4000, and runs `node server.js`.

Compose mounts:

| Host folder | Container path | Mode |
|---|---|---|
| `./api-data` | `/data` | read and write, holds `db.json` |
| `./data` | `/seed` | read only, holds `menu_items.json`, `inventory_items.json`, `recipes.json` |

### 6.2 Request pipeline

1. Every request is parsed by URL.
2. `OPTIONS` returns 204 for CORS preflight.
3. Any path not starting with `/api/v1` returns 404.
4. The route table matches method and pattern.
5. Validation errors are thrown as typed errors with an HTTP code, returned as `{ "error", "detail" }`.
6. Unhandled errors return 500 `server_error` and are logged.

The server computes all prices, discounts, VAT, and totals from the seed menu. Client supplied prices are ignored.

### 6.3 Persistence

- In memory object `db` starts from defaults `seq`, `orders`, `availability`, `inventory`, `employees`, `empSeq`, `restocks`, `restockSeq`.
- On startup `api-data/db.json` is merged over the defaults if present.
- `save()` writes JSON to `db.json.tmp` then renames to `db.json`, which gives atomic replacement.
- Seed files are read at startup. Missing keys in `db.inventory` fall back to the seed stock level.

### 6.4 Business rules

| Rule | Implementation |
|---|---|
| VAT | 12% on taxable amount unless a Senior Citizen or PWD discount applies |
| Senior and PWD | 20% discount on subtotal, VAT exempt |
| Cash validation | `tendered >= total`, otherwise 400 `cash_too_low` |
| Order numbering | Monotonic `seq`, reset only by `POST /orders/reset` |
| Kiosk payment gate | `awaiting_payment` cannot change status without a payment object |
| Kitchen timer | Starts at payment. `created` is reset at payment and original time stored in `ordered_at` |
| Table pool | Party 1 to 2 picks from tables 1 to 10. Party 3 and above picks from tables 11 to 20 |
| Combined tables | Party above 4 needs at least 2 tables, `ceil(party / 4)`, contiguous when possible |
| Table conflict | 409 `table_taken` when any requested table is in an active order |
| Void | Status `cancelled`, restores stock once, reverses queued ERP issue |
| Completion | Paid, non-sample order becomes `erp_pending` for Sales Invoice creation |

## 7. End-to-end order workflow

1. **Kiosk order.** Device 2 Kiosk sends `POST /api/v1/orders` with `source: "kiosk"` through Kong on port 8000. Device 1 validates items, availability, computes totals, assigns tables for Dine-in, and stores the order as `awaiting_payment` with number `#NNN`.
2. **Payment.** Device 3 POS loads the unpaid order from `GET /api/v1/orders?unpaid=1`, optionally edits it, then sends `PATCH /api/v1/orders/:no` with payment. Device 1 validates the payment, deducts ingredient stock once, queues an ERPNext Material Issue, moves the order to `preparing`, and starts the kitchen timer.
3. **Kitchen.** Device 4 KDS polls `GET /api/v1/orders?active=1`, shows `preparing` tickets, and sends `PATCH` with `rush` toggles, `status: "ready"` on Bump, and `status: "completed"` on Picked up.
4. **Monitor.** Device 5 polls the same active endpoint and displays `preparing` and `ready` orders, table labels, and announces ready numbers.
5. **Completion and ERPNext.** On completion Device 1 marks the order `erp_pending`. The 30 second sync loop, or the immediate call after the PATCH, creates one Sales Invoice in ERPNext with `po_no = REST-<created timestamp>`, preventing duplicates on retry.
6. **Void path.** POS sends `PATCH` with `status: "cancelled"`. Device 1 restores deducted stock, removes the un-attempted issue from the queue or queues a Material Receipt reversal, and blocks later payment or reopening.
7. **Inventory update.** `GET /api/v1/inventory` returns stock levels, refreshed from ERPNext Bin when the stock queue is empty. Admin can quick restock via `POST /api/v1/restocks`, which raises stock to the normal seed level and queues a Material Receipt, or set stock directly via `PUT /api/v1/inventory/:code`, which posts a Stock Reconciliation first.

```mermaid
sequenceDiagram
  participant K as Device 2 Kiosk
  participant G as Kong Device 2
  participant P as Device 3 POS
  participant API as Device 1 API
  participant KDS as Device 4 KDS
  participant MON as Device 5 Monitor
  participant ERP as ERPNext

  K->>G: POST /api/v1/orders
  G->>API: forward
  API-->>K: 201 order #NNN awaiting_payment
  P->>G: GET /api/v1/orders?unpaid=1
  P->>G: PATCH /api/v1/orders/NNN payment
  G->>API: forward
  API->>API: deduct stock once, queue Material Issue
  API-->>P: 200 order preparing
  API->>ERP: Stock Entry Material Issue
  KDS->>G: GET /api/v1/orders?active=1
  MON->>G: GET /api/v1/orders?active=1
  KDS->>G: PATCH status ready
  KDS->>G: PATCH status completed
  API->>ERP: Sales Invoice for completed paid order
```

## 8. Inventory synchronization

- Recipes in `data/recipes.json` map a menu item code to ingredient quantities.
- `deductStock` runs once per order on first payment. It computes required quantities from item quantities, subtracts up to available stock, records `stock_used`, and enqueues an ERPNext Material Issue when ERPNext is enabled.
- Void calls `restoreStock`. If the issue job has not been attempted it is removed from the queue. Otherwise a Material Receipt reversal is queued.
- `POST /restocks` adds the difference between current stock and the normal seed level, or the reorder level when stock is above normal, then queues a Material Receipt.
- The stock queue drains inside the 30 second sync loop and immediately after a payment, restock, or void. Duplicate protection uses a unique `remarks` reference `RST-<KIND>-<ORDER>-<timestamp>`.

## 9. Employee attendance workflow

1. Admin creates an employee on Device 1 with name, position, pay rate, rate type, and optional four digit PIN. The API assigns code `EMP-001` and so on.
2. Employee signs in on Device 6 with code and PIN through `POST /api/v1/portal/me`. Five failed attempts lock the account for 60 seconds.
3. Clock In sends `POST /api/v1/portal/clock` with `action: "in"`. Clock Out sends `action: "out"`.
4. The API stores shifts as `{ id, in, out, manual }`. One open shift is allowed at a time. `gross_pay` is computed as hours times hourly rate, or shift count times daily rate.
5. When ERPNext HRMS is available, Device 1 queues Employee creation and Employee Checkin records. Failed HR jobs drop after five attempts and never block attendance.
6. Admin can override clock actions through `POST /api/v1/employees/:id/clock`.

## 10. ERPNext integration

Implemented in `api/erpnext.js`. The integration is active only when `ERPNEXT_URL`, `ERPNEXT_API_KEY`, and `ERPNEXT_API_SECRET` are present. Requests use the header `Authorization: token <key>:<secret>` with an 8 second timeout.

| Function | ERPNext endpoint | Trigger |
|---|---|---|
| `ping` | `GET /api/method/frappe.auth.get_logged_user` | Health check, cached 10 seconds |
| `refreshMenu` | `GET /api/resource/Item` and `Item Price` | Startup and every 30 seconds |
| `stockLevels` | `GET /api/resource/Bin` | `GET /inventory` when queue empty |
| `setStock` | `POST /api/resource/Stock Reconciliation` | `PUT /inventory/:code` |
| `sendOrder` | `GET` and `POST /api/resource/Sales Invoice` | Paid completed order |
| `stockEntry` | `GET` and `POST /api/resource/Stock Entry` | Material Issue and Material Receipt queue |
| `createEmployee` | `POST /api/resource/Employee` | Employee creation when HRMS is present |
| `checkin` | `POST /api/resource/Employee Checkin` | Clock in and clock out |

`api/erp-setup.js` is a one-time helper that creates missing Item records and the walk-in Customer in ERPNext. It is safe to re-run.

### 10.1 Data mapping between ERPNext and the project model

The Device 1 JSON store `api-data/db.json` is the operational source of truth for orders, availability, inventory cache, employees, restocks, and sync queues. ERPNext serves menu and stock reference data and receives accounting, stock, and HR documents. The mappings below follow `api/erpnext.js`, `api/erp-setup.js`, and `api/server.js`.

| Project data | ERPNext document and fields | Direction | Notes |
|---|---|---|---|
| Menu item: `item_code`, `item_name`, `item_group`, `selling_price_in_php`, `item_description`, `image` | `Item`: `item_code`, `item_name`, `item_group`, `standard_rate`, `stock_uom`, `is_stock_item`. `Item Price`: `price_list_rate`, `price_list` | Both | `erp-setup.js` creates missing menu Items with `is_stock_item: 0`, `stock_uom: Nos`, and `standard_rate` equal to the local price. `refreshMenu` updates `item_name` and `selling_price_in_php` from Item Price on price list `ERPNEXT_PRICE_LIST` or `Standard Selling`, falling back to `Item.standard_rate`. Description, group, and image stay local |
| Inventory item: `item_code`, `item_name`, `uom`, `category`, `stock_qty`, `reorder_level` | `Item`: `item_code`, `item_name`, `stock_uom`, `is_stock_item`. `Bin`: `actual_qty`, `valuation_rate` | Both | `erp-setup.js` creates missing inventory Items with `is_stock_item: 1` and `stock_uom` from pcs to Nos, kg to Kg, L to Litre. `GET /inventory` reads `Bin.actual_qty` for `ERPNEXT_WAREHOUSE` when the ERPNext stock queue is empty. Category and reorder level stay local |
| Order item lines: `item_code`, `qty`, `rate` | `Sales Invoice.items`: `item_code`, `qty`, `rate` | Project to ERPNext | Sent when a paid, non-sample order reaches `completed`. Reference `po_no = REST-<Date.parse(created)>` prevents duplicates. Customer is `ERPNEXT_CUSTOMER` or `Walk-in Customer`. `remarks` is `Restaurant order #<order_no> (<payment.method>)` |
| Order discount: `discount.amount` | `Sales Invoice`: `apply_discount_on: Net Total`, `discount_amount` | Project to ERPNext | Only when a Senior or PWD discount exists |
| Order tax: `tax` | `Sales Invoice.taxes`: `charge_type: Actual`, `account_head: ERPNEXT_VAT_ACCOUNT`, `description: VAT 12%`, `tax_amount` | Project to ERPNext | Only when `ERPNEXT_VAT_ACCOUNT` is set |
| Ingredient deduction: `stock_used` | `Stock Entry`: `stock_entry_type` and `purpose` `Material Issue`, `company`, `remarks: RST-ISSUE-<order_no>-<timestamp>`, items `item_code`, `qty`, `s_warehouse: ERPNEXT_WAREHOUSE` | Project to ERPNext | Queued once when an order is paid. Duplicate lookup by `remarks` |
| Restock or void reversal quantity | `Stock Entry`: `stock_entry_type` and `purpose` `Material Receipt`, `remarks: RST-RECEIPT-...`, items `item_code`, `qty`, `t_warehouse: ERPNEXT_WAREHOUSE`, `basic_rate` | Project to ERPNext | `basic_rate` uses `Bin.valuation_rate` for the item or `ERPNEXT_VALUATION_RATE`, default 1. Void removes an unattempted issue job, otherwise queues a receipt |
| Manual stock value: `stock_qty` | `Stock Reconciliation`: `company`, `purpose: Stock Reconciliation`, `items: [{ item_code, warehouse, qty }]`, `docstatus: 1` | Project to ERPNext | Sent from `PUT /inventory/:code` before the local value changes. A 502 means ERPNext rejected the write |
| Employee: `name`, `id`, `code`, `role`, `rate`, `pin` | `Employee`: `first_name` from `name`, `gender` from `ERPNEXT_EMP_GENDER` or `Other`, `date_of_birth: 2000-01-01`, `date_of_joining` today, `company`, `status: Active` | Project to ERPNext | Returned name is stored in `employee.erp_name`. Role, pay rate, and PIN stay local. PIN is never sent |
| Shift clock in and out: `shifts[].in`, `shifts[].out` | `Employee Checkin`: `employee: erp_name`, `log_type` IN or OUT, `time` | Project to ERPNext | `time` is converted with `ERPNEXT_TZ_OFFSET`, default 8, to `YYYY-MM-DD HH:MM:SS`. Requires the HRMS app. Failed jobs drop after 5 attempts |

## 11. Reliability and failure behavior

| Failure | Behavior |
|---|---|
| Backend down | Frontends show `Can't reach the server. Retrying` and poll again |
| Kong down | Devices 3 to 6 cannot reach the API. Device 1 Admin still works locally |
| ERPNext down or misconfigured | Orders and attendance continue locally. Stock jobs retry in the queue. Health shows `erpnext: false` and `last_error` |
| Tailscale relay latency | Requests use a 6 second probe timeout and 8 second ERPNext timeout. Server-side probe replaced browser CORS checks in Build 4.3 |
| Port 3000 already held | Containers fail to bind. Stop the old container before starting a new device package on the same machine |
| Device reboot | `restart: always` brings containers back. Launchers check Tailscale and Docker before opening the page |

## 12. Network dependency

All inter-device traffic uses Tailscale addresses in the `100.64.0.0/10` range. The health probe on Device 1 explicitly rejects non-Tailscale, non-localhost targets so the Admin page cannot be used to probe arbitrary internet hosts. Full network documentation is in `..\Documentation-Extras\NETWORK-DOCUMENTATION.md`.

## 13. Known limitations

- The API is plain HTTP on the private tailnet, with no TLS between devices.
- The API has no session or token authentication. Security relies on tailnet membership.
- Data storage is a single JSON file. It is suitable for this project scale and not for concurrent multi-server production use.
- One physical device package per laptop on port 3000.
- Thermal and receipt output uses the browser print dialog. No physical printer was attached during the final demonstration.

## 14. Future improvements

- Split `status` into separate payment status and fulfillment status fields so payment and kitchen state are explicit in the API. Today the API exposes `status` plus a `payment` object.
- Add a PAYMENT column to the Customer Order Monitor for unpaid kiosk orders.
- Add a display-safe public endpoint that returns only order number, table label, and status. Today the Monitor reads `GET /orders?active=1`.
- Add login and action audit for Admin, POS, KDS, and Monitor, or a documented controlled cashier authentication approach.
- Add Kong authentication and rate limiting for protected routes.
- Move operational records into ERPNext or add a documented bidirectional sync so ERPNext can act as the primary record of sales and stock.
- Replace the single JSON file with a transactional database to remove the single-writer limit.
- Enable TLS between devices instead of plain HTTP on the private tailnet.
- Execute the 9 NOT TESTED negative and edge cases and record the actual results in `TEST-CASES.md` and `ACCEPTANCE-TEST.md`.
- Add an ERPNext HRMS end-to-end check with Employee Checkin evidence.
