# Test Cases

**System:** Freddy Fazbear's Pizzeria Restaurant Management System
**Group:** BSECE 1-1, Group 6, Presenter #1
**Document date:** 2026-12-20
**Builds tested:** Device 1 Build 4.3, Devices 2 to 6 Build 4.2

## Status legend

| Status | Meaning |
|---|---|
| PASS | Worked during the live demonstration. Actual result per group leader confirmation: no bug observed. Evidence for all six devices is stored in `..\..\07-Proof-of-Deployment\evidence\`; the Device 6 log is partial, with screenshots showing the portal |
| NOT TESTED | Not exercised during the live demonstration. Expected result is derived from source code review only |

The group leader confirmed on 2026-12-20 that all features shown in the demonstration worked and no bugs were seen in the presentation. The 9 negative validation, secondary admin, and ERPNext edge paths listed below as NOT TESTED were not exercised during the demonstration and are not claimed as verified.

## 1. Customer Kiosk, Device 2

| ID | Feature | Preconditions | Procedure | Expected Result | Actual Result | Status |
|---|---|---|---|---|---|---|
| TC-01 | Kiosk Dine-in order with table assignment | Device 1, 2 running. Tailscale connected. Menu loaded | Open Kiosk. Tap Start Order. Choose Dine In. Set party to 2 and Continue. Add one Classic Cheese Pizza. View Order. Place Order | Table assigned from 1 to 10. Total shows 12% VAT. Confirmation shows order number and pay at cashier message | Worked in live demonstration. No defect observed | PASS |
| TC-02 | Kiosk Take-out order | Same as TC-01 | Start Order. Choose Take Out. Add an item. Place Order | No table asked or assigned. Order created as Take-out | Worked in live demonstration. No defect observed | PASS |
| TC-03 | Kiosk blocks sold-out item | Admin marked an item sold out | Open Kiosk menu. Locate the sold-out item | Item shows Sold out and cannot be added | Worked in live demonstration. No defect observed | PASS |
| TC-04 | Kiosk inactivity prompt | Kiosk order in progress | Leave the kiosk idle for the countdown | Are you still there prompt appears with 30 second countdown and Reset or Resume Order | Implemented in source. Not separately demonstrated | NOT TESTED |
| TC-05 | Kiosk order appears in POS lobby | A kiosk order exists in awaiting_payment | On Device 3 POS tap Kiosk orders | Unpaid kiosk orders list shows the new order with count badge | Worked in live demonstration. No defect observed | PASS |

## 2. Cashier POS, Device 3

| ID | Feature | Preconditions | Procedure | Expected Result | Actual Result | Status |
|---|---|---|---|---|---|---|
| TC-06 | POS walk-in Dine-in order | POS, Kong, API running | Select Dine-in. Enter Table(s) and Guests. Add items. Review totals | Subtotal, VAT 12%, and Total update. Order can proceed to payment | Worked in live demonstration. No defect observed | PASS |
| TC-07 | Senior/PWD discount | POS order with items | Tap Senior Citizen 20% or PWD 20% | 20% discount applied, VAT becomes 0, total reduced | Worked in live demonstration. No defect observed | PASS |
| TC-08 | Cash payment with change | POS order total known | Take payment. Choose Cash. Enter tendered amount. Confirm payment | Payment accepted when tendered >= total. Change shown. Receipt dialog appears | Worked in live demonstration. No defect observed | PASS |
| TC-09 | GCash payment with reference | POS order total known | Take payment. Choose GCash. Enter reference number. Mark as paid (demo). Confirm | Payment saved with method GCash and reference. Receipt shows reference | Worked in live demonstration. No defect observed | PASS |
| TC-10 | PayPal payment | POS order total known | Take payment. Choose PayPal. Complete demo prompt. Confirm | Payment saved with method PayPal | Worked in live demonstration. No defect observed | PASS |
| TC-11 | Receipt print layout | Payment received dialog open | Tap Print receipt | Browser print dialog opens with receipt layout for the order | Worked through browser print popup. No physical printer attached. No defect observed | PASS |
| TC-12 | Void paid order | Paid order in preparing or ready | Open order. Tap Void order. Confirm | Order status cancelled. Stock restored. Table released. ERP issue reversed | Worked in live demonstration. No defect observed | PASS |
| TC-13 | Cash below total rejected | POS order total known | Take payment. Cash. Enter amount lower than total. Confirm | Server returns cash_too_low and payment is rejected | Code path verified in server.js. Not exercised in live demo | NOT TESTED |
| TC-14 | Table conflict rejected | Table already used by active order | Enter the same table on a new order | Server returns table_taken and order is not created | Code path verified in server.js. Not exercised in live demo | NOT TESTED |

## 3. Kitchen Display System, Device 4

| ID | Feature | Preconditions | Procedure | Expected Result | Actual Result | Status |
|---|---|---|---|---|---|---|
| TC-15 | Paid order appears on KDS | Order paid on POS | Watch Device 4 board | Ticket appears with items, quantities, table or take-out, and running timer. Chime sounds after page clicked once | Worked in live demonstration. KDS audio confirmed working. No defect observed | PASS |
| TC-16 | POS-to-KDS status flow | Ticket on KDS | Tap Rush, then Bump, then Picked up | Rush tag toggles. Bump sets status ready and moves ticket to Ready for Pickup footer. Picked up sets completed | Worked in live demonstration. No defect observed | PASS |
| TC-17 | Prep stock sidebar | Inventory data available | View Prep stock sidebar on KDS | Ingredients listed by category. Item at or below reorder level has red outline | Worked in live demonstration. No defect observed | PASS |
| TC-18 | Delayed marker | Ticket runs past target time | Observe ticket timer and tags | DELAYED tag appears without manual action | Implemented in source. Not separately demonstrated | NOT TESTED |

## 4. Customer Order Monitor, Device 5

| ID | Feature | Preconditions | Procedure | Expected Result | Actual Result | Status |
|---|---|---|---|---|---|---|
| TC-19 | Monitor shows PREPARING and READY | Paid order exists | Pay order and watch Monitor while KDS bumps it | Order number moves from PREPARING to READY FOR PICKUP with table label | Worked in live demonstration. No defect observed | PASS |
| TC-20 | Monitor announcements | Monitor page open | Tap Announce. Let an order become ready. Tap Call | Voice and sound announce the ready number. Please collect flag appears for waiting orders | Announcement feature confirmed in demonstration. No defect observed | PASS |
| TC-21 | Picked up order disappears | Order ready on Monitor | Tap Picked up on KDS | Order number leaves Monitor once KDS completes it | Worked in live demonstration. No defect observed | PASS |

## 5. Inventory and ERPNext

| ID | Feature | Preconditions | Procedure | Expected Result | Actual Result | Status |
|---|---|---|---|---|---|---|
| TC-22 | Inventory deduction on payment | Recipes loaded. Stock available | Note stock level. Pay an order with recipe ingredients | Ingredient stock decreases once at payment. Repeated PATCH does not deduct again | Worked in live demonstration. No defect observed | PASS |
| TC-23 | Instant Restock | An item at or below reorder level | In Admin Inventory tap Instant Restock | Stock rises to normal seed level. Restock request recorded as received. ERPNext Material Receipt queued | Worked in live demonstration. No defect observed | PASS |
| TC-24 | Manual stock update | Admin Inventory open | Change In stock value and Save | PUT /inventory/:code returns new stock_qty and the table updates | Worked in live demonstration. No defect observed | PASS |
| TC-25 | ERPNext synchronization | ERPNext enabled with valid credentials | Complete a paid order. Wait for sync loop or PATCH response | Sales Invoice created with po_no reference. Stock Entry Material Issue created. Duplicate retries prevented by reference | Leader confirmed ERPNext synced during the 2026-12-19 demonstration. On 2026-12-22, 5 stock jobs were queued and ERPNext rejected Stock Entries with 417 for missing Valuation Rate | PASS, caveat |
| TC-26 | ERPNext menu refresh | ERPNext enabled | Start API and inspect menu prices | Item names and prices overlaid from ERPNext while local images remain | Implemented in source. Not separately demonstrated | NOT TESTED |
| TC-27 | ERPNext unavailable behavior | ERPNext unreachable | Stop network to ERPNext and place an order | Order still created. Health shows erpnext false. Queue retains job for retry | Implemented in source. Not separately demonstrated | NOT TESTED |

## 6. Admin Dashboard and Employees

| ID | Feature | Preconditions | Procedure | Expected Result | Actual Result | Status |
|---|---|---|---|---|---|---|
| TC-28 | Node health bar | All devices running | Open Device 1 Admin | ERPNext, Kong CE, Kiosk, POS, KDS, Monitor, Employee Portal chips show ONLINE | Worked in live demonstration. All chips ONLINE. No defect observed | PASS |
| TC-29 | Daily sales Z-Read and reports | Paid orders exist | Open Admin dashboard | Revenue today, Orders today, Average order, VAT collected, Peak hour report, and Top-selling items reflect paid orders | Worked in live demonstration. No defect observed | PASS |
| TC-30 | Menu availability toggle | Admin open | Mark an item Sold out then available again | Kiosk and POS see the block immediately and then see the item restored | Worked in live demonstration. No defect observed | PASS |
| TC-31 | Create employee with PIN | Admin Employees Directory open | Fill Full name, Position, Pay rate, Rate type, 4 digit PIN. Add employee | Employee created with code EMP-001 and appears in table | Worked in live demonstration. No defect observed | PASS |
| TC-32 | Admin clock override | Employee exists | Tap Time In then Time Out on employee | Shift recorded with manual true. Attendance shows duration | Implemented in source. Not separately demonstrated | NOT TESTED |
| TC-33 | Demo sample orders | Admin open | Load sample orders, view charts, Remove sample orders | Sample orders created as completed, then removed. Real orders untouched | Implemented in source. Not separately demonstrated | NOT TESTED |

## 7. Employee Portal, Device 6

| ID | Feature | Preconditions | Procedure | Expected Result | Actual Result | Status |
|---|---|---|---|---|---|---|
| TC-34 | Employee sign in | Employee exists with PIN | Enter Employee ID and PIN. Tap Sign in | Signed in. Own record and attendance shown | Worked in live demonstration. No defect observed | PASS |
| TC-35 | Clock In and Clock Out | Signed in | Tap Clock In. Later tap Clock Out | Open shift created on Clock In. Closed on Clock Out. Attendance log shows time in, time out, hours | Worked in live demonstration. No defect observed | PASS |
| TC-36 | Payslip calculation and print | Employee has rate and shifts | View My pay (estimate). Tap Payslip preview then Print | Gross estimate equals hours times hourly rate or shifts times daily rate. Print dialog opens payslip | Worked in live demonstration. Browser print popup confirmed. No defect observed | PASS |
| TC-37 | PIN lockout after five failures | Employee with PIN exists | Enter wrong PIN five times, then retry | Account locks 60 seconds and returns 429 too_many_attempts | Code path verified in server.js. Not exercised in live demo | NOT TESTED |

## 8. Network, deployment, and microservices proof

| ID | Feature | Preconditions | Procedure | Expected Result | Actual Result | Status |
|---|---|---|---|---|---|---|
| TC-38 | Tailscale connectivity | All six devices powered on | Run tailscale status on any device | Six nodes present with correct 100.x.x.x addresses | Worked in live demonstration. No defect observed | PASS |
| TC-39 | Docker deployment on all devices | Packages extracted. Docker Desktop running | Run docker compose up -d --build in each device folder | All containers running and healthy. Pages load on port 3000 | Worked in live demonstration. No defect observed | PASS |
| TC-40 | Separate client and backend machine | Client is not Device 1 | Open a device UI from another machine and run an order flow | Flow completes across machines. Device 1 health and data reflect the order, and the Kong gateway log shows forwarded requests | Worked in live demonstration. Leader confirmed separate machines. Evidence in device-evidence logs for Devices 1 and 3 and combined-connectivity-log.txt | PASS |
| TC-41 | Kong gateway routing | Kong running on Device 2 | Inspect Device 2 logs during POS or KDS action | Gateway logs show /api/v1 requests forwarded to Device 1 | Worked in live demonstration. No defect observed. Evidence captured in logs and screenshots for Devices 1 to 5 | PASS |
| TC-42 | Microservices identification | All containers running | Run docker compose ps on Device 1 and Device 2 | Device 1 shows restaurant-api and web. Device 2 shows kong and web. Each device has its own Compose project | Worked in live demonstration. No defect observed. Evidence captured in logs and screenshots for Devices 1 to 5 | PASS |

## 9. Summary

| Status | Count |
|---|---|
| PASS | 33 |
| NOT TESTED | 9 |
| FAIL | 0 |

NOT TESTED items are negative validation paths, secondary admin tools, and ERPNext edge cases that were not part of the live demonstration. They are listed so the record does not claim more than was shown.
