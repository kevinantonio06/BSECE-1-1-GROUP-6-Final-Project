# Proof of Deployment on a Separate Machine

**System:** Freddy Fazbear's Pizzeria Restaurant Management System
**Group:** BSECE 1-1, Group 6, Presenter #1
**Document date:** 2026-12-22
**Status:** Evidence captured for all six devices. Devices 1 to 5 captured 2026-12-21 to 2026-12-22. Device 6 captured separately on 2026-12-22, with a partial log caveat noted in section 6.

## 1. Requirement

The classroom instruction states:

> Use a client or presentation computer that is different from the machine hosting the backend services.
> A VPN connection to a home computer is allowed, but you must prove that it is a separate machine. Show its hostname, IP address, system information, service status, or deployment logs.
> Demonstrate actual microservices implementation. Identify the services and show their API communication, running processes or containers, and logs.

This document lists the actual evidence captured in the `evidence/` folder and what each file proves. All paths below are relative to `07-Proof-of-Deployment/evidence/`.

## 2. Current status

| Item | State as of 2026-12-22 |
|---|---|
| Live demonstration | Completed on 2026-12-19. All six devices worked, all features were shown, and no bugs were observed |
| Screenshots and logs saved during the live demo | None. The group leader confirmed no captures were saved |
| Recapture session | Held 2026-12-21 late night to 2026-12-22 early morning. Devices 1 to 5 captured. Device 6 was absent and offline. Device 6 log and screenshots were captured separately on 2026-12-22 afternoon |
| Evidence files in this folder | 8 log files and 34 screenshots in `evidence/`. Full index in `evidence/README.md` |

No screenshot, log, or machine output in this folder is fabricated. Every file under `evidence/` comes from a real device run.

## 3. Machines used for proof

Backend host:

| Field | Value |
|---|---|
| Device | Device 1 |
| Hostname | win10-04192025 |
| Tailscale IP | 100.105.53.114 |
| Services | `restaurant-api` on port 4000, Admin `web` nginx on port 3000 |

Client machine used in the captured evidence:

| Device | Hostname | Tailscale IP | OS | Client interface |
|---|---|---|---|---|
| Device 3 | johns-macbook-air | 100.83.133.63 | macOS 15.7.7 arm64 | Cashier POS |

Other devices captured in the same session:

| Device | Hostname | Tailscale IP | OS | Role |
|---|---|---|---|---|
| Device 2 | laptop-j78aqhmc | 100.118.239.37 | Windows | Kong gateway and Kiosk |
| Device 4 | laptop-4fi9pue0 | 100.114.95.69 | Windows | Kitchen Display System |
| Device 5 | desktop-bg8kfd4 | 100.88.45.23 | Windows | Customer Order Monitor |
| Device 6 | desktop-mi4au3c | 100.70.163.86 | Windows | Employee Portal |

Device 1 and Device 3 are separate machines: Device 1 has hostname WIN10-04192025 and address 100.105.53.114, while Device 3 has hostname Johns-MacBook-Air, local Wi-Fi address 172.20.10.2, and Tailscale address 100.83.133.63.

## 4. Captured evidence

### 4.1 Log files in `evidence/logs/`

| File | Device and owner | What the file shows | Status |
|---|---|---|---|
| `device-evidence-Device1-WIN10-04192025.txt` | Device 1, Rolando | Host WIN10-04192025, Tailscale 100.105.53.114, Windows systeminfo, six-node Tailscale status, `restaurant-api` and `web` Up healthy on ports 4000 and 3000, local UI HTTP 200, API health `ok:true`, ERPNext true, orders 5, queue 5 | Captured |
| `device-evidence-Device2-LAPTOP-J78AQHMC.txt` | Device 2, Kevin | Host LAPTOP-J78AQHMC, Tailscale 100.118.239.37, `kong` and `web` Up healthy on ports 8000, 127.0.0.1:8001, and 3000, local UI HTTP 200, API health `ok:true` | Captured |
| `device-evidence-Device3-johns-macbook-air.txt` | Device 3, Carlo | Host Johns-MacBook-Air, macOS 15.7.7 build 24G720 arm64, local IP 172.20.10.2, Tailscale 100.83.133.63, six-node Tailscale status, `device3-pos-build4-web-1` Up healthy on port 3000, UI HTTP 200, device-to-Kong and device-to-Device-1 health both `ok:true` | Captured |
| `device-evidence-Device4-LAPTOP-4FI9PUE0.txt` | Device 4, James | Host LAPTOP-4FI9PUE0, Tailscale 100.114.95.69, UI HTTP 200, API health `ok:true`. The `docker compose ps` section shows only a header because the running container is named `device4-kds-web-1`. The `docker ps` table in the same file shows that container Up healthy on port 3000 | Captured |
| `device-evidence-Device5-DESKTOP-BG8KFD4.txt` | Device 5, Eliza, Windows user Jenell Martinez | Host DESKTOP-BG8KFD4, Tailscale 100.88.45.23, `device5-monitor-build4-web-1` Up healthy on port 3000, UI HTTP 200, API health `ok:true` | Captured |
| `combined-connectivity-log.txt` | Observer Kevin, laptop LAPTOP-J78AQHMC | Timestamp 2026-12-22 00:43 PHT. Tailscale peer list, Device 2 containers healthy, HTTP status of all six device pages on port 3000, API health for Device 1 and Kong, Device 1 server-side health probe for all six targets, and ERPNext queue summary | Captured |
| `kong-access-log.txt` | Device 2, Kevin | Timestamp 2026-12-21 23:57 PHT, last 15 minutes of Kong CE logs. Contains 511 request lines to `/api/v1` from the device browsers | Captured |
| `device-evidence-Device6-DESKTOP-MI4AU3C.txt` | Device 6, Jykhel | Host DESKTOP-MI4AU3C, Windows user lunar, Tailscale 100.70.163.86, six-node Tailscale status, Windows systeminfo. Device folder was NOT FOUND when the script ran and Docker Desktop was not running, so `docker compose ps` was skipped, `docker ps` could not connect, Local UI returned HTTP 000, and API health is blank. Partial log, see section 6 | Captured, partial |

Key results in `combined-connectivity-log.txt`:

| Check | Result |
|---|---|
| Device 1 to Device 5 pages on port 3000 | HTTP 200 each |
| Device 6 page on port 3000 | HTTP 000, offline |
| Device 1 server-side probe | `kong: true`, `kiosk: true`, `pos: true`, `kds: true`, `monitor: true`, `portal: false` |
| Device 1 API health and Kong health | `ok:true`, `api:true`, `erpnext:true`, `erpnext_enabled:true`, orders 5, queue 5 |

Note: this snapshot was captured at 2026-12-22 00:43 PHT, before Device 6 evidence was added. It still records Device 6 offline (HTTP 000, portal false). See section 6.

### 4.2 Screenshots in `evidence/screenshots/`

There are 34 screenshots, renamed `Device#-description.png`. The original filename for each is in `evidence/README.md`.

#### `screenshots/localhost-url/` 8 files

Browser address bar visibly shows `localhost:3000`, showing the interface running on the device itself while it reaches the backend over Tailscale.

| File | What it shows |
|---|---|
| `Device1-Admin-dashboard-localhost-url.png` | Device 1 Admin dashboard at localhost:3000. Health chips: ERPNext, Kong CE, Kiosk, POS, KDS, Monitor ONLINE. Employee Portal OFFLINE because Device 6 was absent. Daily Sales Z-Read and live orders |
| `Device2-Kiosk-welcome-localhost-url.png` | Device 2 Customer Kiosk welcome screen at localhost:3000 |
| `Device3-POS-main-screen-localhost-url.png` | Device 3 Cashier POS main screen at localhost:3000 with menu grid and New Order panel |
| `Device4-KDS-active-queue-localhost-url.png` | Kitchen Display System at localhost:3000 with active tickets and Prep stock. Original file name was carlodevice3_7.png, but the screen is the KDS page |
| `Device4-KDS-active-ticket-localhost-url.png` | Device 4 KDS at localhost:3000 with active ticket order 006 |
| `Device5-Monitor-order-009-ready-announcement-localhost-url.png` | Device 5 Monitor at localhost:3000, PREPARING 5, READY FOR PICKUP 3, and the toast Order 009 is ready for pickup |
| `Device5-Monitor-preparing-5-ready-3-call-buttons-localhost-url.png` | Device 5 Monitor at localhost:3000 with ready orders 009, 010, 013 and their Please collect and Call buttons |
| `Device6-Portal-signin-localhost-url.png` | Device 6 Employee Portal sign in page at localhost:3000 with Employee ID, PIN, and Sign in button, browser URL bar visible |

#### `screenshots/terminal-docker/` 2 files

| File | What it shows |
|---|---|
| `Device1-VSCode-tailscale-and-docker-compose-ps.png` | Device 1 VS Code terminal with `tailscale status` showing the six nodes, then `docker compose ps` showing `restaurant-api` and `web` Up and healthy on ports 4000 and 3000 |
| `Device2-VSCode-docker-compose-ps.png` | Device 2 VS Code terminal with `docker compose ps` showing `kong` and `web` Up and healthy on ports 8000, 127.0.0.1:8001, and 3000 |

#### `screenshots/device-interfaces/` 24 files

| File | What it shows |
|---|---|
| `Device1-Admin-live-orders-reports.png` | Admin live orders 006 to 014 with statuses, Peak hour report, and Top-selling items today |
| `Device1-Admin-menu-availability-inventory.png` | Admin Menu availability switches and Inventory stock levels with Instant Restock on low stock, for example Mushrooms |
| `Device1-Admin-restocks-employees.png` | Admin inventory lower rows, Load sample orders buttons, Recent restocks, and Employees Directory with employee EMP-001 |
| `Device2-Kiosk-item-customization.png` | Kiosk item modal for Fazbear Pepperoni Supreme with options, Special instructions, quantity, and Add to order at P420 |
| `Device2-Kiosk-order-review.png` | Kiosk Your order panel, Dine In, Subtotal 420, VAT 50.40, Total 470.40, Place Order |
| `Device2-Kiosk-order-007-confirmation.png` | Kiosk order placed confirmation, order 007, pay at the cashier, total P470.40 including VAT, Table 2 |
| `Device3-POS-empty-order.png` | Cashier POS with an empty New Order panel, lower resolution capture |
| `Device3-POS-empty-order-hires.png` | Cashier POS with an empty New Order panel, high resolution capture |
| `Device3-POS-unpaid-kiosk-orders.png` | POS Unpaid Kiosk Orders modal listing orders 006 to 012 with Load and Void buttons |
| `Device3-POS-order-006-loaded.png` | POS with kiosk order 006 loaded, 1 Fazbear Pepperoni Supreme, Table 1, Guests 2, total P470.40 |
| `Device3-POS-cash-payment-dialog.png` | POS Take Payment dialog, Cash selected, cash received 470.4, keypad, change P0.00 |
| `Device3-POS-payment-received-receipt.png` | POS Payment Received receipt for order 006, Dine-in, party size 2, subtotal 420, VAT 50.40, total 470.40, paid by Cash, Print receipt button |
| `Device4-KDS-idle-empty-queue.png` | KDS idle screen: No open orders. Enjoy the quiet while it lasts. Prep stock sidebar visible |
| `Device4-KDS-active-queue-5-tickets.png` | KDS queue with 5 preparing tickets, orders 006 to 010, Rush and Bump buttons, Prep stock sidebar |
| `Device4-KDS-active-queue-8-tickets.png` | KDS queue with 8 tickets, orders 006 to 013, including Unrush state and Prep stock |
| `Device4-KDS-queue-with-ready-footer.png` | KDS queue with the Ready for Pickup footer showing orders 009, 010, and 013 with Picked up buttons |
| `Device5-Monitor-idle-empty.png` | Customer Order Monitor with no orders: PREPARING 0 and READY FOR PICKUP 0 |
| `Device5-Monitor-preparing-1-order.png` | Monitor showing order 006, Table 1, in PREPARING |
| `Device5-Monitor-preparing-4-orders.png` | Monitor showing orders 006 to 009 on Tables 1 to 4 in PREPARING |
| `Device5-Monitor-preparing-8-orders.png` | Monitor showing orders 006 to 013 on Tables 1 to 8 in PREPARING |
| `Device5-Monitor-preparing-5-ready-3.png` | Monitor showing PREPARING 5, orders 006 to 008, 011, and 012, and READY FOR PICKUP 3, orders 009, 010, and 013 |
| `Device6-Portal-signin.png` | Device 6 Employee Portal sign in page with Employee ID EMP-001 and a masked PIN field |
| `Device6-Portal-clocked-in-pay-estimate.png` | Device 6 Employee Portal signed in as Carlo EMP-001, Cashier, Clocked in since Dec 19 07:13 AM, total hours 82.42, shifts 1, rate P750.00 per day, estimated gross P750.00 |
| `Device6-Portal-payslip-preview.png` | Device 6 Employee Portal attendance row Dec 19 07:13 AM to Dec 22 05:38 PM, 82.43 hours, and Payslip preview for Carlo EMP-001 Cashier, printed 12/22/2026 5:40:02 PM, total hours 82.43, shifts 1, rate P750.00 per day, estimated gross P750.00, Print button |

## 5. Requirement coverage

| Classroom proof point | How the captured evidence covers it |
|---|---|
| Client machine is different from backend host | Device 1 log shows WIN10-04192025 at 100.105.53.114. Device 3 log shows Johns-MacBook-Air, local IP 172.20.10.2, Tailscale 100.83.133.63, macOS 15.7.7. `tailscale status` in both logs lists the separate peers |
| Hostname and IP address | Device 1 and Device 3 evidence logs, plus `Device1-VSCode-tailscale-and-docker-compose-ps.png` and `Device3-POS-main-screen-localhost-url.png`. Device 6 log shows DESKTOP-MI4AU3C and 100.70.163.86 |
| System information | Windows `systeminfo` in Device 1, 2, 4, 5, and 6 logs. macOS `sw_vers` and `uname -a` in Device 3 log |
| Service status | Per-device `docker compose ps` and `docker ps` sections in logs, plus the two terminal screenshots. Device 4 uses its `docker ps` row as noted. Device 6 log is partial, see section 6 |
| Deployment logs | `kong-access-log.txt`, container log tails in each device evidence file, and `Device2-VSCode-docker-compose-ps.png` |
| API communication | `combined-connectivity-log.txt` direct API and Kong health plus six-target probe. Device 3 log curls Kong and Device 1 directly. Kong log shows `/api/v1` requests |
| Separate web interfaces on separate machines | `localhost-url` screenshots for Devices 1, 2, 3, 4, 5, and 6, plus the per-device logs and device interface screenshots |
| Microservices implementation | Six separate hostnames and addresses, per-device Compose stacks, Device 2 Kong gateway routing to Device 1, and container status in the logs for Devices 1 to 5. Device 6 screenshots show its portal interface |

## 6. Notes and caveats

- **Device 6 log caveat.** Device 6, Jykhel, provided a log captured at 2026-12-22 17:23 PHT and four screenshots. The log records hostname DESKTOP-MI4AU3C, Windows systeminfo, and Tailscale 100.70.163.86. The capture script was run from a folder without `docker-compose.yml` and Docker Desktop was not running, so `docker compose ps`, `docker ps`, local UI, and API health sections are empty or HTTP 000. Four screenshots taken later that afternoon show the Employee Portal on Device 6: one includes the browser address bar showing localhost:3000, while the other three are page captures of the sign in, clocked-in pay estimate, and payslip preview. `combined-connectivity-log.txt` was captured earlier at 00:43 PHT when Device 6 was offline, so it still records `portal: false` and HTTP 000. The 2026-12-19 live demonstration had all six devices working with no bugs observed.
- **Device 4 container name.** In `device-evidence-Device4-LAPTOP-4FI9PUE0.txt` the `docker compose ps` section is empty because the running container is named `device4-kds-web-1`, not the build4 project name. The same file's `docker ps` row shows `device4-kds-web-1 Up 46 minutes healthy` on port 3000, and Local UI returns HTTP 200. The group skipped the optional recapture as not needed.
- **No credentials.** No password, API key, or access token is in any evidence file. The Device 1 log includes the ERPNext site address inside an ERPNext error message about a missing Valuation Rate, which is site information, not a credential.
- **ERPNext stock queue at capture.** The Device 1 log records repeated `Stock Entry -> 417` errors for missing Valuation Rate and a pending queue of 5 at capture time. ERPNext health was true. The 2026-12-19 live demo synced per the group leader.

## 7. Capture scripts

The evidence was produced with the scripts in the working `ps1/` folder outside the repo:

- `CAPTURE-EVIDENCE-Device1.ps1`, `-Device2.ps1`, `-Device4.ps1`, `-Device5.ps1`, `-Device6.ps1` with `.cmd` wrappers
- `CAPTURE-EVIDENCE-Device3.command` for macOS
- `collect-recapture-evidence.ps1` for the combined connectivity log
- `save-kong-log.ps1` for the Kong access log

## 8. Sign-off block

| Field | Value |
|---|---|
| Capture date | 2026-12-21 to 2026-12-22 |
| Client machine hostname | Johns-MacBook-Air, Device 3 |
| Client Tailscale IP | 100.83.133.63 |
| Backend host hostname | win10-04192025 |
| Backend Tailscale IP | 100.105.53.114 |
| Captured by | Rolando, Kevin, Carlo, James, Eliza; Device 6 log and screenshots by Jykhel on 2026-12-22 |
| Files placed in evidence/ | 8 log files and 34 screenshots in 3 categories. Full index in `evidence/README.md` |
| Items failed or skipped | None outstanding beyond the partial Device 6 log noted in section 6. Device 6 log has empty container and UI sections because Docker was not running and the script ran outside the package folder. Device 4 optional recapture skipped, not needed |

## 9. Evidence index

`evidence/README.md` lists every file in this folder, the original screenshot names, and the claim each file supports.
