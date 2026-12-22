# Freddy Fazbear's Pizzeria Restaurant Management System

Final Project and Final Examination submission
BSECE 1-1, Group 6, Presenter #1
Submitted to: Engr. Dennis Garcia, ECE, MSIT
Date: 2026-12-22

A six-device, microservice-based restaurant management system for a themed pizza restaurant. It covers the full service cycle: customer self-service ordering, cashier payment, kitchen processing, order status display, inventory and sales reporting, employee time tracking, and ERPNext synchronization.

## Table of contents

1. [Project overview](#project-overview)
2. [Objectives](#objectives)
3. [Features](#features)
4. [Technologies used](#technologies-used)
5. [Six-device architecture](#six-device-architecture)
6. [Repository structure](#repository-structure)
7. [Installation prerequisites](#installation-prerequisites)
8. [Configuration](#configuration)
9. [Startup and shutdown](#startup-and-shutdown)
10. [Troubleshooting](#troubleshooting)
11. [Documentation index](#documentation-index)
12. [Contributors](#contributors)
13. [Security and data notes](#security-and-data-notes)
14. [References](#references)

## Project overview

The system replaces a single POS application with six independent deployments connected over a private Tailscale network. Each device runs its own Docker Compose stack. Only Device 1 stores data. Device 2 hosts the Kong CE API gateway that fronts Device 1 for Devices 3 to 6, while the Device 2 kiosk calls the gateway on the same machine.

Devices:

| Device | Role | Hostname | Tailscale IP |
|---|---|---|---|
| 1 | Core backend API, Admin dashboard, ERPNext link | win10-04192025 | 100.105.53.114 |
| 2 | Kong CE API gateway and Customer Kiosk | laptop-j78aqhmc | 100.118.239.37 |
| 3 | Cashier POS | johns-macbook-air | 100.83.133.63 |
| 4 | Kitchen Display System | laptop-4fi9pue0 | 100.114.95.69 |
| 5 | Customer Order Monitor | desktop-bg8kfd4 | 100.88.45.23 |
| 6 | Employee Portal | desktop-mi4au3c | 100.70.163.86 |

Tailnet MagicDNS suffix: `tailab96a8.ts.net`.

## Objectives

1. Demonstrate an actual microservices deployment where each service runs as a separate device and process, not one codebase divided into folders.
2. Show an end-to-end restaurant workflow from customer login and menu selection to payment, kitchen processing, inventory update, receipts, and sales reports.
3. Prove that a client or presentation computer is a different machine from the backend host, using hostnames, IP addresses, system information, service status, and logs.
4. Integrate an external ERP system through a documented API.
5. Document the system so another team can deploy, operate, and audit it.

## Features

### Customer Kiosk, Device 2

- Dine-in or take-out selection with party size and automatic table assignment.
- Menu browsing by category with item photos, prices, descriptions, and estimated wait.
- Item customization notes and suggested add-ons.
- Order review with subtotal, 12% VAT, and total.
- Order confirmation showing the order number and pay-at-the-cashier instruction.
- Out-of-stock handling driven by server availability data.
- Inactivity reset prompt after 30 seconds.
- Theme switch and a hidden demo easter egg on the logo.

### Cashier POS, Device 3

- Dine-in and take-out order entry with table and guest count fields.
- Kiosk order lobby for loading or voiding unpaid kiosk orders.
- Senior Citizen and PWD 20% discount, which also removes VAT.
- Payment by Cash, GCash, or PayPal with cash validation and reference numbers.
- Receipt modal with dining mode, table, party size, total, amount paid, change, and reference, plus a browser print layout.
- Void order control that restores deducted stock and reverses the ERPNext stock issue.
- Rush and normal order controls that the kitchen sees.

### Kitchen Display System, Device 4

- Live queue of paid orders with elapsed timers, ordered by rush priority then time.
- Rush and delayed markers.
- Bump action that moves an order to Ready for Pickup.
- Picked up action that completes the order.
- New-order audio chime, enabled after the first click on the page.
- Prep stock sidebar colored by ingredient category with a red outline at or below reorder level.

### Customer Order Monitor, Device 5

- Two-column display: PREPARING and READY FOR PICKUP.
- Shows order numbers, table assignments, and table notes such as combined tables.
- Voice and sound announcements with an Announce on or off control.
- Call button for each ready order.

### Admin Dashboard, Device 1

- Live node health bar for Kong, Kiosk, POS, KDS, Monitor, and Portal, using a server-side probe so it does not depend on browser CORS.
- Daily Sales Z-Read: revenue today, orders today, average order value, low stock count, and VAT collected.
- Live orders table with order number, type, items, total, status, and time placed.
- Peak hour report and top-selling items today.
- Menu availability toggles.
- Inventory list with stock levels and reorder levels, quick restock, and direct stock edits.
- Restock request history.
- Employee directory with hourly or daily pay rates, optional four-digit PIN, clock in and clock out override, attendance history, edit pay, and remove.
- Demo tools: load sample orders, remove sample orders, reset order numbering.

### Employee Portal, Device 6

- Sign in with Employee ID and optional four-digit PIN.
- Clock In and Clock Out.
- Estimated pay summary with payslip preview and browser print.
- Attendance log with time in, time out, and hours.

### Backend and Integration, Device 1

- Node.js 20 REST API with zero npm dependencies.
- JSON file persistence in `api-data/db.json` with atomic write through a temporary file rename.
- Server-side price and VAT computation, so the client cannot set prices.
- Table assignment and conflict detection.
- Ingredient stock deduction using recipes, triggered once when an order is paid, reversed on void.
- ERPNext REST integration: menu name and price refresh, stock level read, stock reconciliation, Sales Invoice on paid completed orders, Stock Entries for Material Issue and Material Receipt, and optional HRMS Employee and Employee Checkin synchronization.
- Retry queue with duplicate protection through unique reference strings. HR queue drops entries after five failed attempts.

## Technologies used

| Layer | Technology |
|---|---|
| Frontend | HTML, CSS, vanilla JavaScript single-page apps |
| Web server | nginx 1.27-alpine in Docker |
| Backend runtime | Node.js 20-alpine, built-in `http`, `fs`, `path` modules, zero dependencies |
| API gateway | Kong CE 3.4, DB-less declarative configuration, CORS plugin |
| Persistence | JSON file store `api-data/db.json` with seed files in `data/` |
| ERP | ERPNext REST API with token authentication, HRMS app optional |
| Containerization | Docker Compose v2, Docker Desktop |
| Network | Tailscale WireGuard mesh, MagicDNS names under `tailab96a8.ts.net` |
| Launchers | Windows PowerShell launcher with compiled `Launcher.exe`, macOS bash 3.2 `.command` launcher for Device 3 |
| Documentation | Markdown, Mermaid diagram, PNG architecture diagram |

## Six-device architecture

```mermaid
flowchart LR
  subgraph Client["Client and presentation devices"]
    K["Device 2 Kiosk<br/>nginx :3000"]
    P["Device 3 Cashier POS<br/>nginx :3000"]
    KDS["Device 4 Kitchen Display<br/>nginx :3000"]
    M["Device 5 Order Monitor<br/>nginx :3000"]
    E["Device 6 Employee Portal<br/>nginx :3000"]
    A["Device 1 Admin Dashboard<br/>nginx :3000"]
  end

  subgraph D2["Device 2 laptop-j78aqhmc 100.118.239.37"]
    GW["Kong CE 3.4 gateway<br/>:8000, admin API 127.0.0.1:8001"]
  end

  subgraph D1["Device 1 win10-04192025 100.105.53.114"]
    API["Restaurant API<br/>Node.js :4000"]
    DB[("api-data/db.json<br/>orders, inventory, employees, restocks")]
  end

  ERP["ERPNext REST API<br/>Sales Invoice, Stock Entry, Items, Bin, Employee Checkin"]

  K -->|"same host :8000"| GW
  P --> GW
  KDS --> GW
  M --> GW
  E --> GW
  GW -->|"/api/v1"| API
  A -->|"/api proxied by nginx"| API
  API --> DB
  API -->|"HTTPS token auth"| ERP
```

Detailed diagram, request flows, order state machine, inventory logic, and ERPNext queue behavior are in `03-System-Architecture/SYSTEM-ARCHITECTURE.md`.

## Repository structure

```
BSECE 1-1 - GROUP #6 - PRESENTER #1/
  README.md                                This file
  01-Source-Code/                          Complete source for all six devices
    Device1-ERPNext-Admin-Build4.3/
      device1-erpnext-admin-build4/
        api/            server.js, erpnext.js, erp-setup.js, Dockerfile, package.json
        api-data/       runtime data folder; db.json is created on first run and excluded from the repo and zip
        data/           menu_items.json, inventory_items.json, recipes.json seed files
        web/            index.html, config.js, theme.css, theme.js, logo.png, assets/
        docker-compose.yml, nginx.conf, README.md, START-DEVICE.bat, START-DEVICE.command
        .env.example    Template only. The real .env is excluded from this submission
      launcher/         Launcher.exe, launcher.ps1, launch.cmd, target.txt, LAUNCHER-README.md, build/ with Launcher.cs and icon build scripts
    Device2-Kong-Kiosk-Build4.2/
      device2-kong-kiosk-build4/
        kong/kong.yml   Declarative Kong service and route
        web/, docker-compose.yml, nginx.conf, README.md, START-DEVICE.*
      launcher/
    Device3-POS-Build4.2/
      device3-pos-build4/
        web/, docker-compose.yml, nginx.conf, README.md, START-DEVICE.*
      launcher/         START-DEVICE-POS.command, target.txt, README.md for macOS
    Device4-KDS-Build4.2/
      device4-kds-build4/
      launcher/
    Device5-Monitor-Build4.2/
      device5-monitor-build4/
      launcher/
    Device6-Employee-Portal-Build4.2/
      device6-employee-portal-build4/
      launcher/
  02-API-Dictionary/
    API-DICTIONARY.md
  03-System-Architecture/
    SYSTEM-ARCHITECTURE.md
    architecture.mmd
    architecture.png
  04-System-Manual/
    SYSTEM-MANUAL.md
  05-Database-Scripts/
    README.md
    schema/db.schema.json
    seed/menu_items.json, inventory_items.json, recipes.json
    init-reset.ps1
  06-Deployment-Instructions/
    DEPLOYMENT-GUIDE.md
  07-Proof-of-Deployment/
    PROOF-OF-DEPLOYMENT.md
    evidence/
  08-Members-and-Responsibilities/
    MEMBERS-AND-RESPONSIBILITIES.md
  Documentation-Extras/                    Supplementary documents requested by the group leader
    README.md, COMPONENT-READMES.md, NETWORK-DOCUMENTATION.md
    testing/                               BUG-LOG.md, TEST-CASES.md, ACCEPTANCE-TEST.md
    evidence/                              EVIDENCE-INDEX.md, category folders
```

## Installation prerequisites

| Requirement | Purpose |
|---|---|
| Windows 10 or 11, or macOS for Device 3 | Host operating system of the devices used |
| Docker Desktop with Docker Compose v2 | Runs all containers |
| Tailscale account joined to the tailnet `tailab96a8.ts.net` | Connects the six devices over private addresses |
| Modern browser | Runs the six web interfaces |
| ERPNext site with API key and secret | Only for Device 1 ERPNext integration |
| PowerShell 5.1 or newer | Windows launchers |
| bash 3.2 or newer | macOS launcher on Device 3 |

Step-by-step setup, ports, commands, and verification are in `06-Deployment-Instructions/DEPLOYMENT-GUIDE.md`.

## Configuration

| Where | What to set |
|---|---|
| Device 1 `device1-erpnext-admin-build4/.env` | Copy `.env.example` to `.env` and fill in `ERPNEXT_URL`, `ERPNEXT_API_KEY`, `ERPNEXT_API_SECRET`, `ERPNEXT_COMPANY`, and `ERPNEXT_WAREHOUSE`. The `.env` file is optional. Without it the API starts with ERPNext disabled |
| Device 1 `web/config.js` | `window.NODES` health target URLs for the other devices |
| Device 2 `kong/kong.yml` | Upstream `url` for Device 1. Current value is `http://100.105.53.114:4000`, route `/api/v1`, `strip_path: false` |
| Device 2 `web/config.js` | Uses `location.hostname` on port 8000, no edit needed on the Device 2 host |
| Devices 3 to 6 `web/config.js` | `KONG_IP = '100.118.239.37'`, the Device 2 Tailscale address |

Optional ERPNext variables use defaults in source. The full variable list is in `06-Deployment-Instructions/DEPLOYMENT-GUIDE.md` section 4 and section 5.

## Startup and shutdown

Start order for a full demonstration:

1. Device 1. In `device1-erpnext-admin-build4` run `docker compose up -d --build`. Confirm `http://localhost:4000/api/v1/health` returns `"ok": true`.
2. Device 2. In `device2-kong-kiosk-build4` run `docker compose up -d --build`. Confirm `http://localhost:8000/api/v1/health` returns `"ok": true`.
3. Devices 3 to 6. In `device3-pos-build4`, `device4-kds-build4`, `device5-monitor-build4`, and `device6-employee-portal-build4` run `docker compose up -d --build`. Open `http://localhost:3000` on each.

Windows devices can use `launcher\Launcher.exe` or `START-DEVICE.bat`. Device 3 macOS uses `launcher/START-DEVICE-POS.command`.

To stop a device, run `docker compose down` in its device folder. `docker compose ps` shows container health. Data on Device 1 is kept in `api-data/db.json` and is not deleted by `docker compose down`.

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| `Can't reach the server. Retrying` on a frontend | Tailscale, Kong, or Device 1 API is down | Check Tailscale on Device 2, then `docker compose ps` on Device 2 and Device 1 |
| nginx 500 page or port 3000 bind error | An old container from another package holds port 3000 | Run `docker compose down` in the old folder, then start the correct folder |
| Kong returns 502 | Device 1 API is down or the Kong upstream IP is wrong | Check `http://100.105.53.114:4000/api/v1/health` and the upstream in `kong/kong.yml` |
| `/api/v1/health` shows `"erpnext": false` | Missing `.env`, wrong ERPNext URL, key, or secret, or no internet | Check `.env` and `GET /api/v1/erpnext/status` `last_error`. Local features still work |
| Admin health chip OFFLINE under mobile data | Tailscale relay latency above the 6 second probe timeout | Use a shared hotspot or the same network |
| Old page still shown after editing `config.js` | Browser cache | Hard refresh with Ctrl+Shift+R, or Cmd+Shift+R on macOS |

Full troubleshooting tables are in `06-Deployment-Instructions/DEPLOYMENT-GUIDE.md` section 12 and in each role section of `04-System-Manual/SYSTEM-MANUAL.md`.

## Documentation index

| Classroom requirement | Document |
|---|---|
| Complete source code and README | `01-Source-Code/` and this `README.md` |
| API Dictionary | `02-API-Dictionary/API-DICTIONARY.md` |
| System architecture diagram | `03-System-Architecture/SYSTEM-ARCHITECTURE.md`, `architecture.mmd`, `architecture.png` |
| System manual | `04-System-Manual/SYSTEM-MANUAL.md` |
| Database scripts | `05-Database-Scripts/README.md`, `schema/db.schema.json`, `seed/`, `init-reset.ps1` |
| Deployment instructions | `06-Deployment-Instructions/DEPLOYMENT-GUIDE.md` |
| Proof of deployment on a separate machine | `07-Proof-of-Deployment/PROOF-OF-DEPLOYMENT.md` and `evidence/` |
| List of members and their responsibilities | `08-Members-and-Responsibilities/MEMBERS-AND-RESPONSIBILITIES.md` |

Supplementary documents requested by the group leader are stored in `Documentation-Extras\`: network documentation, component notes, bug log, test cases, acceptance test, and evidence index. They are kept in their own folder, separate from the eight numbered Classroom items.

Testing documentation in `Documentation-Extras\testing\` lists positive and negative cases. The negative and edge cases are source-verified only and remain marked NOT TESTED.

## Contributors

BSECE 1-1, Group 6.

| Member | Device | Role |
|---|---|---|
| Sumagaysay Jr., Rolando P. | Device 1 | Leader, backend, ERPNext, Kong, Admin dashboard |
| Antonio, Kevin James L. | Device 2 | Kong and Kiosk, launchers, build packaging, health probe |
| Prima, John Carlo A. | Device 3 | Cashier POS and macOS launcher |
| Arias, James Lorenz D. | Device 4 | Kitchen Display System |
| Cañarejo, Eliza Joni S. | Device 5 | Customer Order Monitor |
| Zoleta, Mcjykhel Emmanuel B. | Device 6 | Employee Portal |

All members contributed ideas, testing, and debugging. The detailed table is in `08-Members-and-Responsibilities/MEMBERS-AND-RESPONSIBILITIES.md`.

## Security and data notes

- The real `.env` file of Device 1 is excluded from this submission. Only `.env.example` is included.
- The Device 1 `.env` holds `ERPNEXT_URL`, `ERPNEXT_API_KEY`, `ERPNEXT_API_SECRET`, `ERPNEXT_COMPANY`, and `ERPNEXT_WAREHOUSE`. These values are private.
- No password, API key, or access token appears in any submitted document.
- The system has no login on the Admin, Kiosk, POS, KDS, and Monitor interfaces. Access control relies on the private Tailscale network. The Employee Portal uses Employee ID plus optional four-digit PIN and locks for 60 seconds after five failed attempts.
- Data lives in one JSON file, not in a SQL database. See `05-Database-Scripts/README.md`.

## References

- Docker Compose documentation: https://docs.docker.com/compose/
- Kong Gateway documentation: https://docs.konghq.com/gateway/
- Tailscale documentation: https://tailscale.com/kb
- ERPNext documentation: https://docs.frappe.io/erpnext
- Node.js 20 documentation: https://nodejs.org/docs/latest-v20.x/api/
- MDN Fetch API: https://developer.mozilla.org/en-US/docs/Web/API/Fetch_API
