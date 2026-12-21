# System Manual

**System:** Freddy Fazbear's Pizzeria Restaurant Management System
**Group:** BSECE 1-1, Group 6, Presenter #1
**Document date:** 2026-12-20
**Scope:** Operating instructions for the six user roles across the six devices

## 0. Before you start

| Step | Action |
|---|---|
| 1 | Turn on each device and connect it to the internet |
| 2 | Start Tailscale and confirm the device is connected to the tailnet `tailab96a8.ts.net` |
| 3 | Start the device package with its launcher, or run `docker compose up -d --build` in the device folder |
| 4 | Open the device page on port 3000 as listed in each role section |

Start order for a full service:

1. Device 1 backend and Admin. Confirm `http://localhost:4000/api/v1/health` returns `ok: true`.
2. Device 2 Kong and Kiosk. Confirm `http://localhost:8000/api/v1/health` returns `ok: true`.
3. Device 3 POS, Device 4 KDS, Device 5 Monitor, and Device 6 Employee Portal.

If a page shows `Can't reach the server. Retrying`, the API is unreachable. Check Tailscale on Device 2, then Kong on Device 2, then the Device 1 API.

Interface screenshots were captured for Devices 1 to 5 during the 2026-12-21 recapture session and are stored in `..\07-Proof-of-Deployment\evidence\screenshots\` using `Device#-description.png` names. Device 6 screenshots are pending. The manual stays text-only, and section 7 keeps the extended checklist for optional extra captures.

## 1. Administrator on Device 1

**URL:** `http://localhost:3000` on Device 1, or `http://100.105.53.114:3000` from another device on the tailnet
**Device hostname:** win10-04192025
**Purpose:** monitor the six devices, review sales, manage menu availability, inventory, restocking, and employees

### 1.1 Screen sections

| Section | Contents |
|---|---|
| Node health bar | Chips for ERPNext, Kong CE, Kiosk, POS, KDS, Monitor, and Employee Portal, each showing ONLINE, OFFLINE, or NOT SET |
| Daily Sales (Z-Read) | End-of-day sales summary |
| Today at a glance | Revenue today, Orders today, Average order, Low stock items, VAT collected today |
| Live orders | Table with Order, Type, Items, Total, Status, Placed |
| Peak hour report | Hourly sales bars and peak note |
| Top-selling items today | Ranked item list |
| Menu availability | One switch per menu item, with the note that Sold out blocks the kiosk and POS right away |
| Inventory | Table of Item, Category, In stock, Reorder at, Status, plus a quick restock action on low items |
| Recent restocks | History of restock requests |
| Employees Directory | Add employee form and employee table with actions and attendance history |

### 1.2 Check device health

1. Open the Admin dashboard.
2. Look at the node health bar.
3. Each chip refreshes from `POST /api/v1/health/probe` on the Device 1 API for Kong CE, Kiosk, POS, KDS, Monitor, and Employee Portal. ERPNext status comes from `GET /api/v1/health`.
4. ONLINE means the target answered HTTP 200 within 6 seconds. OFFLINE means it did not. NOT SET means the address in `web/config.js` still contains the placeholder `REPLACE`.
5. Offline chips turn back to ONLINE after the device is powered on and Tailscale reconnects.

### 1.3 Read the daily sales Z-Read

1. Open the Daily Sales (Z-Read) panel and the Today at a glance cards.
2. Revenue today counts paid orders only.
3. VAT collected today shows the 12% VAT from non-exempt orders.
4. Low stock items counts inventory at or below the reorder level.
5. Live orders shows current and recent orders with their status pill: preparing, ready, completed, or cancelled.
6. Peak hour report groups today's orders by hour. Top-selling items today ranks items by quantity sold.

### 1.4 Manage menu availability

1. Scroll to Menu availability.
2. Flip an item off to mark it Sold out. The item is blocked on the Kiosk and POS immediately because they read `GET /api/v1/availability`.
3. Flip it back on to restore availability.

### 1.5 Manage inventory and restocking

1. Scroll to Inventory. The table shows the current stock level and reorder level per ingredient.
2. Rows at or below the reorder level show a low status and an Instant Restock button.
3. Click Instant Restock on a low item. The system calls `POST /api/v1/restocks`, raises stock to the normal level from `inventory_items.json`, records the restock, and queues an ERPNext Material Receipt.
4. To set a stock value manually, edit the stock field and Save. The system calls `PUT /api/v1/inventory/:code`. When ERPNext is enabled, a Stock Reconciliation is posted first. A 502 error means ERPNext rejected the write and local stock did not change.
5. Recent restocks lists the restock requests with item, quantity, unit, status, and time.

### 1.6 Load or clear demo sales data

1. Load sample orders (demo) creates sample completed orders for charts and Z-Read demonstration.
2. Remove sample orders deletes only sample orders. Real orders are kept.
3. Reset order numbers to #001 deletes every saved order and restarts numbering. Use only before opening for real business.

### 1.7 Manage employees

1. In Employees Directory fill Full name, Position, Pay rate in pesos, Rate type Hourly or Daily, and an optional 4 digit PIN.
2. Click Add employee. The system assigns the next ID such as EMP-001.
3. The employee table shows ID, Name, Position, Pay rate, Status, ERPNext sync state, and Actions.
4. Actions include Time In and Time Out override, Edit Pay, Attendance, and Remove.
5. Time In and Time Out write a manual shift with no PIN required. Use this when an employee forgets to clock in on Device 6.
6. Edit Pay updates rate, rate type, PIN, salary, and salary period.
7. Attendance expands the shift log with Time in, Time out, Duration, and Source.
8. Remove deletes the employee after confirmation.

### 1.8 Admin troubleshooting

| Symptom | Check |
|---|---|
| All node chips OFFLINE | Device 1 API container down. Run `docker compose ps` in the Device 1 folder |
| Only one device OFFLINE | That device is off, Tailscale disconnected, or its containers stopped |
| ERPNext shows OFFLINE | Check internet, ERPNext URL, API key, and secret in Device 1 `.env`. The rest of the system still works |
| Stock Save returns an error | ERPNext rejected the Stock Reconciliation. Check the ERPNext site and credentials |
| Page shows a 500 from nginx | An old container may hold port 3000. Run `docker compose down` in the old folder, then start the correct package |

## 2. Customer at the Kiosk on Device 2

**URL:** `http://localhost:3000` on the kiosk laptop, or `http://100.118.239.37:3000` from another device
**Purpose:** self-service ordering

There is no login on the kiosk. The customer starts an order directly.

### 2.1 Start an order

1. The welcome screen shows `Welcome to Freddy Fazbear's Pizzeria!` and `Tap below to start your order.`
2. Tap Start Order.
3. Choose Dine In or Take Out.
4. For Dine In, choose the number of guests with the minus and plus buttons on the `How many people are dining?` screen. The hint says `We will pick the best table for your group.` Tap Continue. The server assigns a free table from tables 1 to 10 for 1 or 2 guests, or tables 11 to 20 for 3 or more guests.
5. For Take Out, the menu opens directly.

### 2.2 Build the order

1. Browse the menu by category. Each card shows the photo, name, price, description, and estimated wait.
2. Tap an item to open its customization panel.
3. In `Make it your way`, set the quantity and optional Special instructions, for example `Anything else we should know? (optional)`.
4. Suggested add-ons appear under `Add something extra?`. Tap Add or Add to order.
5. The order counter and running total at the bottom update. Tap View Order to review.

### 2.3 Review and place the order

1. The `Your order` panel lists items, Subtotal, VAT (12%), and Total.
2. Remove an item with its Remove control, or use Clear order.
3. Tap Place Order.
4. The confirmation screen shows `Order placed: pay at the cashier`, the order number such as `#001`, and the message `Please pay at the cashier and give them this number.` and `Your order goes to the kitchen once it is paid.`
5. The kiosk then shows `Start a new order`.

### 2.4 Inactivity prompt

If the customer leaves the screen idle, `Are you still there?` appears with a 30 second countdown. Tap Resume Order to continue or Reset to release the table.

### 2.5 Out of stock items

Items marked unavailable by the Admin appear sold out and cannot be added. A message explains that the item is unavailable.

## 3. Cashier on Device 3

**URL:** `http://localhost:3000` on the POS laptop, or `http://100.83.133.63:3000` from another device
**Purpose:** take orders at the counter, load kiosk orders, take payment, print receipts, void orders

### 3.1 Screen layout

| Area | Controls |
|---|---|
| Top bar | Dine-in and Take-out toggle, Kiosk orders button with count badge, New order, theme button |
| Left panel | Search items field, item grid |
| Right panel | Table(s), Guests, Senior Citizen 20%, PWD 20%, item list, Subtotal, Discount, VAT (12%), Total, Charge, Void order, Take payment |
| Kiosk orders modal | Unpaid kiosk orders list with Load and Void per order |

### 3.2 Take a walk-in order

1. Choose Dine-in or Take-out.
2. For Dine-in, enter Table(s), for example `11, 12`, and Guests. The table field shows a hint `e.g. 11, 12`.
3. Search items or tap items in the grid to add them to the order.
4. Tap an item to edit quantity or notes if needed. Remove removes the line.
5. For a Senior Citizen or PWD customer, tap Senior Citizen 20% or PWD 20%. The 20% discount is applied and VAT becomes zero.
6. Check Subtotal, Discount, VAT (12%), and Total.
7. Tap Take payment.

### 3.3 Load a kiosk order

1. Tap Kiosk orders at the top. The badge shows the count of unpaid kiosk orders.
2. In the `Unpaid kiosk orders` modal pick the order and tap Load.
3. The order items, table, and guest count load into the POS panel. Adjust if needed.
4. To cancel an unpaid kiosk order, tap Void in the modal. The order becomes cancelled and its reserved table is released.

### 3.4 Take payment

1. Tap Take payment.
2. Choose Cash, GCash, or PayPal.
3. Cash: enter the Cash received amount in the field, or tap Exact. The server rejects amounts below the total with `cash_too_low`.
4. GCash: the customer scans the displayed QR code and pays. Enter the GCash reference number in `Enter the reference no.` and tap Mark as paid (demo).
5. PayPal: follow the on-screen demo prompt. If the demo service errors, use another method.
6. Tap Confirm payment. The `Payment received` dialog appears with Dining, Table, Party size, TOTAL, Paid by, Change, and Ref.
7. Tap Print receipt to open the browser print layout, or Close to dismiss.

On payment the server deducts ingredient stock once, queues an ERPNext Material Issue, moves the order to preparing, and starts the kitchen timer. The order then appears on the KDS and Monitor.

### 3.5 Void an order

1. Open the order and tap Void order before or after payment as needed.
2. Confirm. The order becomes cancelled, deducted stock is restored, the pending ERPNext issue is cancelled or reversed, and the table is released.

### 3.6 POS troubleshooting

| Symptom | Check |
|---|---|
| Item shows sold out | Admin marked the item sold out in Menu availability |
| `table_taken` | One of the entered tables is active on another order. Choose a free table |
| `payment_required` | A kiosk order cannot be moved forward without taking payment first |
| `order_voided` | The order was cancelled and cannot be reopened |
| `cash_too_low` | Cash received is less than the total |
| `Can't reach the server` | Device 2 Kong or Device 1 API is down, or Tailscale is disconnected |

## 4. Kitchen staff on Device 4

**URL:** `http://localhost:3000` on the KDS laptop, or `http://100.114.95.69:3000`
**Purpose:** track paid orders, cook in priority order, mark orders ready, view prep stock

### 4.1 First-time sound setup

1. Open the page.
2. Click once anywhere inside the page. Browsers require a user gesture before playing audio. The new-order chime then sounds when a paid order arrives.
3. Use the Sound off button to mute or unmute.

### 4.2 Header and board

| Element | Meaning |
|---|---|
| Open | Number of orders in preparing status |
| Delayed | Number of preparing orders that passed their target time |
| Prep stock | Sidebar of ingredients colored by category. Red outline means at or below reorder level |
| Clock | Current time |

Tickets are sorted by rush priority and then by oldest time.

### 4.3 Process a ticket

1. When an order is paid, a ticket appears with items, quantities, table or take-out label, and a timer.
2. Tap Rush to mark the order urgent. The button changes to Unrush and a RUSH tag shows on the ticket. Tap again to remove the rush flag.
3. A DELAYED tag appears automatically when the ticket runs long.
4. When the order is cooked, tap Bump. The order status becomes ready and moves to the READY FOR PICKUP footer.
5. When the customer collects the order, tap Picked up. The order becomes completed and leaves the board.
6. The Monitor on Device 5 updates from the same API data.

### 4.4 KDS troubleshooting

| Symptom | Check |
|---|---|
| No tickets | No paid orders. Unpaid kiosk orders stay in POS until payment |
| No chime | Click inside the page once and confirm Sound is not off |
| Prep stock empty | API unreachable. Check `Can't reach the server` banner |
| 500 page from nginx | Old container holds port 3000. Run `docker compose down` in the old folder, then start again |

## 5. Customer Monitor on Device 5

**URL:** `http://localhost:3000` on the monitor PC, or `http://100.88.45.23:3000`
**Purpose:** public order status display for customers

### 5.1 Using the monitor

1. Open the page and place the screen where customers can see it.
2. The left column `PREPARING` shows order numbers currently in the kitchen.
3. The right column `READY FOR PICKUP` shows order numbers ready for collection.
4. Under each number the screen shows the table label such as `Table 5`, `Tables 11 + 12 (Combined)`, or the table note, for example a no-table note assigned by the cashier.
5. Tap the Announce button to enable voice and sound announcements. The button label switches between Announce off and Announce on.
6. Tap Call on a ready order to announce it again. A `Please collect` flag appears on orders waiting for a long time.
7. When the KDS marks the order Picked up, it disappears from the monitor.

### 5.2 Monitor troubleshooting

| Symptom | Check |
|---|---|
| `No orders cooking right now.` | No order is in preparing status |
| `Nothing waiting for pickup.` | No order is ready |
| No voice announcement | Browsers require a click before audio. Tap Announce once |
| `Can't reach the server` | Device 2 Kong or Device 1 API unreachable |

## 6. Employee on Device 6

**URL:** `http://localhost:3000` on the portal PC, or `http://100.70.163.86:3000`
**Purpose:** employee time clock and payslip preview

### 6.1 Sign in

1. On the `Employee Time-Clock & Payslip` page enter Employee ID in the `Employee ID` field, for example `EMP-001`.
2. Enter the four-digit PIN in `PIN (if you have one)` if the Admin assigned one.
3. Tap Sign in.
4. Wrong ID or PIN returns `bad_credentials`. Five failed attempts lock the account for 60 seconds.

### 6.2 Clock in and out

1. After sign in the page shows your name, role, and status.
2. Tap Clock In to start a shift. The button is disabled while a shift is open.
3. Tap Clock Out to end the shift.
4. Only one open shift is allowed. The server rejects a second Clock In with `already_clocked_in` and Clock Out without an open shift with `not_clocked_in`.
5. Tap Sign out when done.

### 6.3 View estimated pay and payslip

1. The `My pay (estimate)` card shows totals based on your rate and shifts. Hourly pay is hours times rate. Daily pay is shift count times daily rate.
2. Tap Payslip preview to render the printable payslip.
3. Tap Print to open the browser print dialog.
4. The payroll shown is a demonstration estimate, not an actual disbursement.

### 6.4 Attendance log

1. The `My attendance log` table lists Time in, Time out, and Hours for your shifts.
2. An open shift shows as still clocked in until you clock out.

### 6.5 Portal troubleshooting

| Symptom | Check |
|---|---|
| `bad_credentials` | Check Employee ID and PIN. Ask the Admin to reset the PIN with Edit Pay |
| `too_many_attempts` | Five wrong PIN attempts locked the account for 60 seconds. Wait and retry |
| `already_clocked_in` | An open shift exists. Tap Clock Out first |
| `not_clocked_in` | No open shift. Tap Clock In first |
| `Can't reach the server` | Device 2 Kong or Device 1 API unreachable |

## 7. Extended screenshot checklist (optional)

The captured screenshots for Devices 1 to 5 are in `..\07-Proof-of-Deployment\evidence\screenshots\`. The S IDs below are planning IDs from the original capture plan and are not the final filenames. Device 6 items remain pending.

| ID | Planned capture |
|---|---|
| S01 | Device 1 Admin dashboard with node health chips all ONLINE |
| S02 | Device 1 Daily Sales Z-Read with paid orders |
| S03 | Device 1 Menu availability and Inventory panels |
| S04 | Device 1 Employees Directory with a signed-in employee |
| S05 | Device 2 Kiosk welcome screen |
| S06 | Device 2 Dine In party size screen |
| S07 | Device 2 menu and item customization panel |
| S08 | Device 2 order confirmation showing the order number |
| S09 | Device 2 Take Out order flow |
| S10 | Device 3 POS with an active order and totals |
| S11 | Device 3 POS Kiosk orders lobby showing an unpaid kiosk order |
| S12 | Device 3 POS Cash payment dialog |
| S13 | Device 3 POS Payment received dialog and receipt layout |
| S14 | Device 3 POS Void order confirmation |
| S15 | Device 4 KDS board with preparing tickets, Rush and Delayed tags |
| S16 | Device 4 KDS Ready for Pickup footer and Prep stock sidebar |
| S17 | Device 5 Monitor with PREPARING and READY FOR PICKUP columns |
| S18 | Device 6 Employee Portal sign in |
| S19 | Device 6 Employee Portal Clock In and attendance log |
| S20 | Device 6 Employee Portal payslip preview |
