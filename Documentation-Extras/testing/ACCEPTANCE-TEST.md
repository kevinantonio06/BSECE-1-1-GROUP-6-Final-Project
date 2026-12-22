# Acceptance Test

**System:** Freddy Fazbear's Pizzeria Restaurant Management System
**Group:** BSECE 1-1, Group 6, Presenter #1
**Demonstration date:** 2026-12-19
**Document date:** 2026-12-20
**Evidence status:** Live demonstration completed with no bugs observed. Evidence for all six devices is stored in `..\..\07-Proof-of-Deployment\evidence\`. The Device 6 log is partial because Docker was not running; one Device 6 screenshot shows localhost:3000 and the other three are page captures. Captured evidence is indexed in `..\..\07-Proof-of-Deployment\evidence\README.md`.

## 1. Order of the live workflow

The system handles kiosk orders in this sequence:

1. Customer builds an order at the Kiosk and places it. Status becomes `awaiting_payment`.
2. Cashier loads the order at the POS and takes payment. Status becomes `preparing`. Ingredient stock is deducted once and the kitchen timer starts.
3. KDS shows the ticket in `preparing`.
4. KDS bumps the order to `ready`.
5. Monitor shows the order in READY FOR PICKUP.
6. Customer collects the order. KDS marks it Picked up. Status becomes `completed`.
7. Device 1 queues and sends the ERPNext Sales Invoice and Stock Entry.
8. Admin Z-Read and reports reflect the paid order.

Payment comes before kitchen processing by design. A kiosk order is sent to the kitchen only after it is paid. This matches the kiosk confirmation message: your order goes to the kitchen once it is paid.

## 2. Acceptance checklist

Note: evidence reference codes such as PD-01 and S01 are planning IDs from the original capture plan, not final filenames. Actual captured files for all six devices are listed in `..\..\07-Proof-of-Deployment\evidence\README.md`.

| ID | Test scenario | Steps | Expected result | Actual result | Evidence reference | Status |
|---|---|---|---|---|---|---|
| AT-01 | Separate client and backend machines | Run hostname, ipconfig, systeminfo, and tailscale status on the client and on Device 1 | Different hostnames and IP addresses. Both are tailnet nodes | Confirmed in live demonstration and recaptured device logs for Device 1 and Device 3 | PD-01 to PD-05 | PASS |
| AT-02 | Tailscale network | Run tailscale status from any device | All six nodes listed with addresses 100.105.53.114, 100.118.239.37, 100.83.133.63, 100.114.95.69, 100.88.45.23, 100.70.163.86 | Live demo connected all devices over the tailnet | PD-23 | PASS |
| AT-03 | Service deployment | Run docker compose ps in each device folder | Device 1 restaurant-api and web healthy. Device 2 kong and web healthy. Devices 3 to 6 web healthy | Containers ran across the six devices in the live demo | PD-06 to PD-08 | PASS |
| AT-04 | User login | Open Device 6 Employee Portal. Enter Employee ID and PIN. Sign in | Signed in with own record | Worked in live demonstration | PD-20, S18 | PASS |
| AT-05 | Menu selection | Open Device 2 Kiosk. Browse categories and select items | Menu items with photos, prices, descriptions, and add-ons | Worked in live demonstration | S07 | PASS |
| AT-06 | Order creation | Kiosk Dine-in with party size, add item, Place Order | Order created as awaiting_payment with order number and auto table | Worked in live demonstration | S08 | PASS |
| AT-07 | Kiosk-to-POS handoff | On Device 3 POS tap Kiosk orders. Load the unpaid kiosk order | Order items, table, and guest count load into POS | Worked in live demonstration | S11 | PASS |
| AT-08 | Payment | POS Take payment. Choose method. Confirm payment | Payment saved. Status preparing. Stock deducted. Receipt dialog shown | Worked in live demonstration | S12, S13 | PASS |
| AT-09 | Receipt or confirmation | Tap Print receipt in Payment received dialog | Browser print layout shows dining mode, table, party size, total, paid by, change, reference | Worked through browser print popup. No physical printer attached | S13 | PASS |
| AT-10 | Kitchen processing | Open Device 4 KDS. Watch paid order arrive. Tap Rush. Tap Bump | Ticket with timer and chime. Rush tag toggles. Bump moves order to Ready for Pickup | Worked in live demonstration. Audio confirmed working | PD-16, S15, S16 | PASS |
| AT-11 | Customer monitor update | Open Device 5 Monitor during kitchen flow | Order shows in PREPARING then READY FOR PICKUP with table label. Announcement works | Worked in live demonstration | PD-18, S17 | PASS |
| AT-12 | Order completion | On KDS tap Picked up for a ready order | Order becomes completed and leaves KDS and Monitor | Worked in live demonstration | S16 | PASS |
| AT-13 | Inventory update | Note ingredient stock. Pay an order. Check inventory | Stock decreases once by recipe quantities. No double deduction on repeat update | Worked in live demonstration | S03 | PASS |
| AT-14 | Instant Restock | In Device 1 Admin Inventory tap Instant Restock on a low item | Stock rises to normal level. Restock recorded. ERPNext Material Receipt queued | Worked in live demonstration | S03 | PASS |
| AT-15 | Void order | POS Void order on a paid order | Status cancelled. Stock restored. Table released. ERP issue reversed or removed | Worked in live demonstration | S14 | PASS |
| AT-16 | Reports and transaction history | Open Device 1 Admin dashboard | Revenue today, Orders today, Average order, VAT collected, Live orders, Peak hour report, Top-selling items reflect paid orders | Worked in live demonstration | PD-19, S01, S02 | PASS |
| AT-17 | Menu availability control | Admin marks item Sold out. Open Kiosk and POS | Item blocked immediately, then restored when toggled back | Worked in live demonstration | S03 | PASS |
| AT-18 | Employee attendance | Device 6 Clock In then Clock Out | Shift recorded, attendance log shows time in, time out, hours | Worked in live demonstration | PD-20, S19 | PASS |
| AT-19 | Payslip calculation | Device 6 My pay (estimate) and Payslip preview, then Print | Estimate matches rate times hours or shifts. Print dialog opens | Worked in live demonstration. Browser print popup | S20 | PASS |
| AT-20 | ERPNext synchronization | Complete a paid order. Inspect health and ERPNext documents | Sales Invoice and Stock Entry created. Health erpnext true. Queue drains | Passed in the 2026-12-19 live demonstration per leader. On 2026-12-22 capture, 5 stock jobs were queued and ERPNext rejected Stock Entries with 417 for missing Valuation Rate | logs/device-evidence-Device1-WIN10-04192025.txt, logs/combined-connectivity-log.txt | PASS, caveat |
| AT-21 | Gateway API communication | View Device 2 Kong logs during POS, KDS, and Monitor actions | Kong access log shows /api/v1 requests from Devices 2 to 5 browsers and health probes forwarded to Device 1 | Worked in live demonstration. Evidence captured in logs/kong-access-log.txt | logs/kong-access-log.txt | PASS |
| AT-22 | Microservices implementation | Show docker compose services and running containers on Device 1 and Device 2, plus device packages | Separate Compose projects, containers, and processes per service. Not one app split into folders | Confirmed by source, per-device logs, and terminal screenshots | PD-09, PD-10, PD-21, PD-22 | PASS |
| AT-23 | Admin node health | Open Device 1 Admin from Device 1 and from a client machine | Chips for ERPNext, Kong CE, Kiosk, POS, KDS, Monitor, Employee Portal show ONLINE | Worked in live demonstration | PD-19, PD-24, S01 | PASS |

## 3. Negative and edge case checks

| ID | Scenario | Expected | Actual | Status |
|---|---|---|---|---|
| AT-N1 | Cash tendered below total | 400 cash_too_low, payment rejected | Code verified in `server.js`. Not exercised live | NOT TESTED |
| AT-N2 | Table already taken by active order | 409 table_taken | Code verified in `server.js`. Not exercised live | NOT TESTED |
| AT-N3 | Reopen or pay a cancelled order | 409 order_voided | Code verified in `server.js`. Not exercised live | NOT TESTED |
| AT-N4 | Five wrong portal PIN attempts | 429 too_many_attempts, 60 second lock | Code verified in `server.js`. Not exercised live | NOT TESTED |
| AT-N5 | ERPNext unreachable | Orders still work locally. Health shows erpnext false | Code verified in `erpnext.js`. Not exercised live | NOT TESTED |
| AT-N6 | Kiosk idle timeout | Are you still there prompt with 30 second countdown | Code verified in Kiosk page. Not exercised live | NOT TESTED |

## 4. Requirement verification summary

| Requirement | Verified in live demo | Independent evidence captured | Note |
|---|---|---|---|
| Complete and working restaurant system | Yes | Captured (Device 6 log partial) | Leader confirmed no bugs |
| End-to-end process demonstrated | Yes | Captured (Device 6 log partial) | Kiosk to POS to KDS to Monitor to reports |
| Client machine different from backend host | Yes | Captured (Device 6 log partial) | Use Device 3, 4, 5, or 6 as client against Device 1 |
| VPN connection with proof of separate machine | Yes, Tailscale | Captured (Device 6 log partial) | Hostname, IP, system info, service status, logs captured |
| Actual microservices implementation | Yes | Captured (Device 6 log partial) | Kong gateway, separate device containers and processes |
| API communication shown | Yes | Captured (Device 6 log partial) | Kong logs and API logs captured |
| Running processes or containers shown | Yes | Captured (Device 6 log partial) | docker compose ps and container logs captured |
| Logs shown | Yes | Captured (Device 6 log partial) | Kong and API logs captured |
| Tables and records in JSON store | Yes | Partial | `db.json` inspected |
| ERPNext synchronization | Yes, leader confirmed | Logs only | API health shows erpnext: true in device logs. No ERPNext UI screenshot |
| Physical window or thermal printer | No | None | Browser print popup only. No hardware printer attached |
| Early build or progress screenshots | Not applicable to demo | `Documentation-Extras/evidence/early-builds/early-build-snapshot.png` captured | One early build phone screenshot captured; no more optional items required |

## 5. Acceptance decision

The live demonstration met the classroom requirements for a working system, end-to-end process, separate client machine, Tailscale proof of separate machines by live inspection, and microservices with gateway and logs. The submission package is complete for documentation. Devices 1 to 5 evidence was captured in the 2026-12-21 recapture session, and Device 6 log and screenshots were added on 2026-12-22. All are stored in `07-Proof-of-Deployment/evidence/`. The Device 6 log has empty container and health sections because Docker was not running, but one of its screenshots shows localhost:3000 and the other three are page captures of the Employee Portal. No evidence work remains.
