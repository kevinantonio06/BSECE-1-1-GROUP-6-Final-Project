# Proof of Deployment Evidence

**System:** Freddy Fazbear's Pizzeria Restaurant Management System
**Group:** BSECE 1-1, Group 6, Presenter #1
**Captured:** 2026-12-21 late night to 2026-12-22 early morning, Philippine time
**Devices covered in this folder:** Device 1, Device 2, Device 3, Device 4, Device 5
**Not yet covered:** Device 6, Employee Portal

## 1. Status summary

| Device | Owner | Hostname | Tailscale IP | Local log | Screenshots | Status |
|---|---|---|---|---|---|---|
| 1 Backend and Admin | Rolando | WIN10-04192025 | 100.105.53.114 | Yes | 4 | Captured |
| 2 Kong and Kiosk | Kevin | LAPTOP-J78AQHMC | 100.118.239.37 | Yes | 4 | Captured |
| 3 Cashier POS | Carlo | Johns-MacBook-Air | 100.83.133.63 | Yes | 7 | Captured |
| 4 Kitchen Display | James | LAPTOP-4FI9PUE0 | 100.114.95.69 | Yes | 6 | Captured, see note |
| 5 Customer Monitor | Eliza | DESKTOP-BG8KFD4 | 100.88.45.23 | Yes | 6 | Captured |
| 6 Employee Portal | Jykhel | DESKTOP-MI4AU3C | 100.70.163.86 | No | No | Pending |

Captured count: 5 device evidence files, 1 combined connectivity log, 1 Kong gateway access log, 30 screenshots.

## 2. Note about Device 6 being offline during this recapture

Jykhel was absent during the recapture session, so Device 6 was not powered on. Evidence from Device 6 is not in this folder yet and stays on the to-do list as unresolved.

During the capture:

- The combined connectivity log shows HTTP 000 for Device 6 and `portal: false` in the Device 1 health probe.
- The Admin dashboard screenshot shows Employee Portal as OFFLINE while ERPNext, Kong CE, Kiosk, POS, KDS, and Monitor are ONLINE.

This is only a capture gap, not a defect. The system was already demonstrated live on 2026-12-19 with all six devices working end to end. Every feature was presented and no bug was observed during the demonstration, as confirmed by the group leader. That live demonstration is the basis of the Classroom proof. This folder exists to preserve the supporting deployment evidence, and Device 6 will be added in a follow-up capture.

## 3. Folder layout

```
evidence/
  README.md
  logs/
    device-evidence-Device1-WIN10-04192025.txt
    device-evidence-Device2-LAPTOP-J78AQHMC.txt
    device-evidence-Device3-johns-macbook-air.txt
    device-evidence-Device4-LAPTOP-4FI9PUE0.txt
    device-evidence-Device5-DESKTOP-BG8KFD4.txt
    combined-connectivity-log.txt
    kong-access-log.txt
  screenshots/
    localhost-url/        7 screenshots where the browser shows localhost:3000
    terminal-docker/      2 VS Code terminal screenshots
    device-interfaces/    21 page screenshots of the six web interfaces
```

## 4. What the log files are

All log files are plain text. None contains a password, API key, or access token.

### 4.1 Per-device evidence files

Produced on each device by the drop-in capture script `CAPTURE-EVIDENCE-DeviceN.ps1` or `.command`. The owner puts the script in the device package folder and runs it. The script reads machine and container information and saves `device-evidence-<hostname>.txt` next to the script. It makes no changes.

Each file contains these sections:

| Section | Contents |
|---|---|
| Header | Timestamp, Windows or macOS hostname, user, script folder, device folder |
| hostname, ipconfig or ifconfig, systeminfo or sw_vers and uname | Machine identity, OS version, local network address |
| tailscale ip -4 and tailscale status | Tailscale address and the six-node peer list |
| docker compose ps | The device containers and health status |
| docker compose logs --tail 30 | Recent container log lines |
| docker ps table | All running containers on the machine |
| Local UI | HTTP status of http://localhost:3000/ |
| API health | Device 1 direct health and Kong gateway health JSON |

| File | Device and owner | Key values in the file |
|---|---|---|
| `device-evidence-Device1-WIN10-04192025.txt` | Device 1, Rolando | Host WIN10-04192025, Tailscale 100.105.53.114, Windows, `restaurant-api` and `web` Up healthy on ports 4000 and 3000, local UI HTTP 200, API health `ok:true`, ERPNext true, orders 5, queue 5 |
| `device-evidence-Device2-LAPTOP-J78AQHMC.txt` | Device 2, Kevin | Host LAPTOP-J78AQHMC, Tailscale 100.118.239.37, `kong` and `web` Up healthy on ports 8000, 8001, and 3000, local UI HTTP 200, API health `ok:true` |
| `device-evidence-Device3-johns-macbook-air.txt` | Device 3, Carlo | Host Johns-MacBook-Air, macOS 15.7.7 arm64, local IP 172.20.10.2, Tailscale 100.83.133.63, `device3-pos-build4-web-1` Up healthy on port 3000, UI HTTP 200, direct API and Kong health both `ok:true`, 200 responses in nginx logs |
| `device-evidence-Device4-LAPTOP-4FI9PUE0.txt` | Device 4, James | Host LAPTOP-4FI9PUE0, Tailscale 100.114.95.69, UI HTTP 200, API health both `ok:true`. See note in section 6 about the `docker compose ps` section |
| `device-evidence-Device5-DESKTOP-BG8KFD4.txt` | Device 5, Eliza, Windows profile Jenell Martinez | Host DESKTOP-BG8KFD4, Tailscale 100.88.45.23, `device5-monitor-build4-web-1` Up healthy on port 3000, UI HTTP 200, API health `ok:true` |
| Device 6 | Device 6, Jykhel | Not captured yet. Pending. |

### 4.2 combined-connectivity-log.txt

Captured from Kevin's laptop, Device 2, at 2026-12-22 00:43 PHT by `collect-recapture-evidence.ps1`. It is one snapshot connecting all devices from the observer machine.

Contents:

- Observer hostname and Tailscale address and peer list
- Local Docker containers on the observer machine, showing Kong and Kiosk healthy
- HTTP status of port 3000 on all six devices:
  - Devices 1 to 5: HTTP 200
  - Device 6: HTTP 000, offline
- Device 1 API health and Kong health both `ok:true`, `erpnext_enabled: true`, `erpnext: true`, orders 5, queue 5
- Device 1 server-side `POST /api/v1/health/probe` result for all six devices: `kong: true`, `kiosk: true`, `pos: true`, `kds: true`, `monitor: true`, `portal: false`
- Pending ERPNext queue summary

### 4.3 kong-access-log.txt

Saved on Device 2, the gateway, at 2026-12-21 23:57 PHT for the last 15 minutes. It contains the Kong CE 3.4 container log, including service startup notices and 511 request lines to `/api/v1`.

These request lines show the gateway receiving API calls from the other devices and browsers, such as `GET /api/v1/availability`, `GET /api/v1/orders?unpaid=1` from the Macintosh POS browser, `GET /api/v1/orders?status=preparing` from the kiosk, and health checks.

## 5. Screenshots

All screenshots were renamed to `Device#-description.png`. The original file name is listed for traceability. The category folder is based on the content of the image.

### 5.1 `screenshots/localhost-url/` — browser address bar shows localhost:3000

These captures include the browser chrome and URL bar, so they show the interface being opened on the device itself at localhost:3000. Together with the per-device logs and the cross-device API calls, they show the device runs its own deployed service on a separate machine while reaching the backend over Tailscale.

| New file | Original file | What it shows |
|---|---|---|
| `Device1-Admin-dashboard-localhost-url.png` | `rolandodevice1_3.png` | Device 1 Admin dashboard at localhost:3000. Node health chips: ERPNext, Kong CE, Kiosk, POS, KDS, and Monitor ONLINE; Employee Portal OFFLINE because Device 6 was absent. Daily Sales Z-Read and live orders |
| `Device2-Kiosk-welcome-localhost-url.png` | `kevindevice2_4.png` | Device 2 Customer Kiosk welcome screen at localhost:3000 |
| `Device3-POS-main-screen-localhost-url.png` | `carlodevice3_8.png` | Device 3 Cashier POS main screen at localhost:3000 with menu grid and New Order panel |
| `Device4-KDS-active-queue-localhost-url.png` | `carlodevice3_7.png` | Kitchen Display System at localhost:3000 with active tickets and Prep stock sidebar. The original file name says carlo, but the screen is the KDS page |
| `Device4-KDS-active-ticket-localhost-url.png` | `jamesdevice4_2.png` | Device 4 KDS at localhost:3000 with one active ticket, order 006 |
| `Device5-Monitor-order-009-ready-announcement-localhost-url.png` | `elizadevice5_5.png` | Device 5 Monitor at localhost:3000, PREPARING 5, READY FOR PICKUP 3, and the toast Order 009 is ready for pickup |
| `Device5-Monitor-preparing-5-ready-3-call-buttons-localhost-url.png` | `elizadevice5_6.png` | Device 5 Monitor at localhost:3000 with ready orders 009, 010, and 013 and their Please collect and Call buttons |

### 5.2 `screenshots/terminal-docker/` — service status and network logs

| New file | Original file | What it shows |
|---|---|---|
| `Device1-VSCode-tailscale-and-docker-compose-ps.png` | `rolandodevice1_2.png` | Device 1 VS Code terminal. `tailscale status` with the six nodes, then `docker compose ps` showing `restaurant-api` and `web` Up and healthy on ports 4000 and 3000 |
| `Device2-VSCode-docker-compose-ps.png` | `kevindevice2.png` | Device 2 VS Code terminal. `docker compose ps` showing `kong` and `web` Up and healthy on ports 8000, 127.0.0.1:8001, and 3000 |

### 5.3 `screenshots/device-interfaces/` — page captures of features

| New file | Original file | What it shows |
|---|---|---|
| `Device1-Admin-live-orders-reports.png` | `rolandodevice1_4.png` | Admin live orders 006 to 014 with statuses, Peak hour report, and Top-selling items today |
| `Device1-Admin-menu-availability-inventory.png` | `rolandodevice1_5.png` | Admin Menu availability switches and Inventory stock levels with Instant Restock on low stock, for example Mushrooms |
| `Device1-Admin-restocks-employees.png` | `rolandodevice1_6.png` | Admin inventory lower rows, Load sample orders buttons, Recent restocks, and Employees Directory with employee EMP-001 |
| `Device2-Kiosk-item-customization.png` | `kevindevice2_1.png` | Kiosk item modal for Fazbear Pepperoni Supreme with options, Special instructions, quantity, and Add to order at P420 |
| `Device2-Kiosk-order-review.png` | `kevindevice2_2.png` | Kiosk Your order panel, Dine In, Subtotal 420, VAT 50.40, Total 470.40, Place Order |
| `Device2-Kiosk-order-007-confirmation.png` | `kevindevice2_3.png` | Kiosk order placed confirmation, order 007, pay at the cashier, total P470.40 including VAT, Table 2 |
| `Device3-POS-empty-order.png` | `carlodevice3.png` | Cashier POS with an empty New Order panel, lower resolution capture |
| `Device3-POS-empty-order-hires.png` | `carlodevice3_2.png` | Cashier POS with an empty New Order panel, high resolution capture |
| `Device3-POS-unpaid-kiosk-orders.png` | `carlodevice3_3.png` | POS Unpaid Kiosk Orders modal listing orders 006 to 012 with Load and Void buttons |
| `Device3-POS-order-006-loaded.png` | `carlodevice3_4.png` | POS with kiosk order 006 loaded, 1 Fazbear Pepperoni Supreme, Table 1, Guests 2, total P470.40 |
| `Device3-POS-cash-payment-dialog.png` | `carlodevice3_5.png` | POS Take Payment dialog, Cash selected, cash received 470.4, keypad, change P0.00 |
| `Device3-POS-payment-received-receipt.png` | `carlodevice3_6.png` | POS Payment Received receipt for order 006, Dine-in, party size 2, subtotal 420, VAT 50.40, total 470.40, paid by Cash, Print receipt button |
| `Device4-KDS-idle-empty-queue.png` | `jamesdevice4.png` | KDS idle screen: No open orders. Enjoy the quiet while it lasts. Prep stock sidebar visible |
| `Device4-KDS-active-queue-5-tickets.png` | `jamesdevice4_3.png` | KDS queue with 5 preparing tickets, orders 006 to 010, Rush and Bump buttons, Prep stock sidebar |
| `Device4-KDS-active-queue-8-tickets.png` | `jamesdevice4_4.png` | KDS queue with 8 tickets, orders 006 to 013, including Unrush state and Prep stock |
| `Device4-KDS-queue-with-ready-footer.png` | `jamesdevice4_5.png` | KDS queue with the Ready for Pickup footer showing orders 009, 010, and 013 with Picked up buttons |
| `Device5-Monitor-idle-empty.png` | `elizadevice5.png` | Customer Order Monitor with no orders: PREPARING 0 and READY FOR PICKUP 0 |
| `Device5-Monitor-preparing-1-order.png` | `elizadevice5_1.png` | Monitor showing order 006, Table 1, in PREPARING |
| `Device5-Monitor-preparing-4-orders.png` | `elizadevice5_2.png` | Monitor showing orders 006 to 009 on Tables 1 to 4 in PREPARING |
| `Device5-Monitor-preparing-8-orders.png` | `elizadevice5_3.png` | Monitor showing orders 006 to 013 on Tables 1 to 8 in PREPARING |
| `Device5-Monitor-preparing-5-ready-3.png` | `elizadevice5_4.png` | Monitor showing PREPARING 5, orders 006 to 008, 011, and 012, and READY FOR PICKUP 3, orders 009, 010, and 013 |

## 6. Notes for reviewers

- **Device 4 compose status naming.** In `device-evidence-Device4-LAPTOP-4FI9PUE0.txt` the `docker compose ps` section shows only the table header because the running container is named `device4-kds-web-1`, not `device4-kds-build4-web-1`. The next `docker ps` table in the same file shows `device4-kds-web-1 Up 46 minutes healthy` on port 3000, and the Local UI check returns HTTP 200. Device 4 was deployed and serving the KDS page during the session. The group decided no recapture is needed. The `docker ps` row and the HTTP 200 check are enough to show Device 4 was deployed and serving the KDS page.
- **No credentials.** No password, API key, or access token appears in any evidence file. The Device 1 log contains an ERPNext web address inside an ERPNext error message about a missing Valuation Rate, which is site information, not a credential.
- **Device 6 pending.** Device 6, Jykhel, was not present. To complete the evidence later, run `CAPTURE-EVIDENCE-Device6.ps1` on the Device 6 machine, save the result as `logs/device-evidence-Device6-DESKTOP-MI4AU3C.txt`, rerun `collect-recapture-evidence.ps1` with Device 6 online so `portal` reads true and HTTP 3000 reads 200, take Device 6 screenshots, and update this README and `PROOF-OF-DEPLOYMENT.md`.
- **Earlier live demonstration.** The complete six-device demonstration took place on 2026-12-19. All features worked in that demonstration and no bugs were observed, per group leader confirmation. That event establishes the full six-device operation. This folder is supporting deployment evidence captured later for the submission.
