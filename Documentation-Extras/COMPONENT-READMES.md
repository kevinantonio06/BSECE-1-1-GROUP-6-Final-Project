# Component READMEs, Corrected Consolidated Copy

**System:** Freddy Fazbear's Pizzeria Restaurant Management System
**Group:** BSECE 1-1, Group 6, Presenter #1
**Document date:** 2026-12-20
**Note:** Each device package already contains its own `README.md`. This consolidated copy documents all six components in one place and corrects the inaccurate "SQLite" label in the Device 1 package README. Source code was not modified.

## Device 1 - ERPNext Link, Core Backend, Admin Dashboard

| Item | Detail |
|---|---|
| Build | 4.3 |
| Hostname and IP | win10-04192025, 100.105.53.114 |
| Purpose | Data owner, REST API, business rules, ERPNext integration, Admin dashboard |
| Containers | `restaurant-api` built from `node:20-alpine`, `web` from `nginx:1.27-alpine` |
| Ports | 4000 API, 3000 Admin web |
| Main features | Admin Z-Read, live orders, peak hours, top sellers, node health bar, menu availability, inventory, Instant Restock, employee directory, attendance, ERPNext status and sync |
| Technologies | Node.js 20, built-in `http`, `fs`, `path`, JSON file store, nginx, Docker Compose, ERPNext REST API |
| Folder structure | `api\` server.js, erpnext.js, erp-setup.js, Dockerfile, package.json. `api-data\db.json`. `data\` menu_items.json, inventory_items.json, recipes.json. `web\` index.html, config.js, theme.css, theme.js, logo.png, assets\. `docker-compose.yml`, `nginx.conf`, `README.md`, start scripts, `.env.example` |
| Dependencies | No npm packages. Docker images `node:20-alpine` and `nginx:1.27-alpine`. ERPNext optional |
| Configuration | `.env` from `.env.example`: `ERPNEXT_URL`, `ERPNEXT_API_KEY`, `ERPNEXT_API_SECRET`, `ERPNEXT_COMPANY`, `ERPNEXT_WAREHOUSE`, optional ERPNext variables. `web\config.js` `window.NODES` for the six health targets |
| API connections | Consumes its own API locally. Serves `/api/v1` to Kong on Device 2. Calls ERPNext over HTTPS |
| Docker deployment | `docker compose up -d --build` in `device1-erpnext-admin-build4`. Build required for API code changes |
| Start and stop | `docker compose up -d --build`, `docker compose down`, `docker compose ps`, `docker compose logs -f` |
| Persistence | `api-data\db.json` mounted to `/data`. Seed data `data\` mounted read only to `/seed` |
| Troubleshooting | API down: check `docker compose ps` and `curl http://localhost:4000/api/v1/health`. ERPNext false: check `.env` and `/api/v1/erpnext/status` `last_error`. Port 3000 conflict: stop old container. 502 on inventory edit: ERPNext rejected Stock Reconciliation |

## Device 2 - Kong CE API Gateway and Customer Kiosk

| Item | Detail |
|---|---|
| Build | 4.2 |
| Hostname and IP | laptop-j78aqhmc, 100.118.239.37 |
| Purpose | Single API gateway for Devices 3 to 6, plus the self-service customer kiosk |
| Containers | `kong` from `kong:3.4`, `web` from `nginx:1.27-alpine` |
| Ports | 8000 Kong proxy, 127.0.0.1:8001 Kong admin, 3000 Kiosk |
| Main features | Declarative `/api/v1` route to Device 1, CORS plugin, Kiosk Dine-in and Take-out flow, party size, table display, item notes, suggested add-ons, out-of-stock toasts, inactivity reset, hidden easter egg |
| Technologies | Kong CE 3.4 DB-less, nginx, HTML, CSS, vanilla JavaScript, Docker Compose |
| Folder structure | `kong\kong.yml`. `web\` index.html, config.js, theme.css, theme.js, logo.png, assets\. `docker-compose.yml`, `nginx.conf`, `README.md`, start scripts |
| Dependencies | Device 1 API reachable at `http://100.105.53.114:4000`. No npm packages |
| Configuration | `kong\kong.yml` upstream and CORS origins. `web\config.js` `API_BASE = 'http://' + location.hostname + ':8000'` |
| API connections | Kiosk calls same host port 8000. Kong forwards `/api/v1` to Device 1 port 4000 with `strip_path: false`. Kong serves Devices 3 to 6 |
| Docker deployment | `docker compose up -d --build` in `device2-kong-kiosk-build4` |
| Start and stop | `docker compose up -d --build`, `docker compose down`, `docker compose ps`, `docker compose logs -f kong` |
| Verification | `curl http://localhost:8000/api/v1/health`, `curl http://100.118.239.37:8000/api/v1/menu` |
| Troubleshooting | 502 from Kong: Device 1 API down or upstream IP wrong. CORS error: origin not port 3000 or not tailnet range. Kiosk cannot reach API: check `API_BASE` and port 8000. Port 3000 conflict: stop old container |

## Device 3 - Cashier POS

| Item | Detail |
|---|---|
| Build | 4.2 |
| Hostname and IP | johns-macbook-air, 100.83.133.63, macOS |
| Purpose | Counter ordering, kiosk order loading, payment, receipt, void |
| Container | `web` from `nginx:1.27-alpine` |
| Ports | 3000 |
| Main features | Dine-in and Take-out entry, table and guest fields, Kiosk orders lobby, Senior and PWD discounts, Cash, GCash, PayPal payment, receipt modal and browser print layout, Void order, Rush |
| Technologies | nginx, HTML, CSS, vanilla JavaScript, Docker Compose, macOS launcher in bash 3.2 |
| Folder structure | `web\` index.html, config.js, theme.css, theme.js, logo.png, assets\. `docker-compose.yml`, `nginx.conf`, `README.md`, start scripts. Launcher folder has `START-DEVICE-POS.command`, `target.txt`, `README.md` |
| Dependencies | Kong on Device 2 at 100.118.239.37:8000. Device 1 API behind Kong |
| Configuration | `web\config.js` `KONG_IP = '100.118.239.37'` |
| API connections | `GET /availability`, `GET /orders?unpaid=1`, `POST /orders`, `PATCH /orders/:no` |
| Docker deployment | `docker compose up -d --build` in `device3-pos-build4` |
| Start and stop | `docker compose up -d --build`, `docker compose down`, `docker compose ps`, `docker compose logs -f` |
| Launcher warnings | E6-04 means `config.js` names a Kong IP different from 100.118.239.37. Replace `config.js` and hard refresh |
| Troubleshooting | `table_taken`: choose a free table. `payment_required`: kiosk order needs payment first. `order_voided`: cancelled orders cannot reopen. `cash_too_low`: tendered below total. `Can't reach the server`: check Kong and Device 1 |

## Device 4 - Kitchen Display System

| Item | Detail |
|---|---|
| Build | 4.2 |
| Hostname and IP | laptop-4fi9pue0, 100.114.95.69 |
| Purpose | Kitchen queue display and order progression |
| Container | `web` from `nginx:1.27-alpine` |
| Ports | 3000 |
| Main features | Live preparing tickets sorted by rush then time, open and delayed counters, Rush and Unrush, Bump to ready, Ready for Pickup footer with Picked up, new-order chime, Prep stock sidebar colored by category with reorder outline |
| Technologies | nginx, HTML, CSS, vanilla JavaScript, Web Audio, Docker Compose |
| Folder structure | `web\` index.html, config.js, theme.css, theme.js, logo.png, assets\. `docker-compose.yml`, `nginx.conf`, `README.md`, start scripts, launcher |
| Dependencies | Kong on Device 2. Device 1 API |
| Configuration | `web\config.js` `KONG_IP = '100.118.239.37'` |
| API connections | `GET /orders?active=1`, `GET /inventory`, `PATCH /orders/:no` with `rush`, `status: ready`, `status: completed` |
| Docker deployment | `docker compose up -d --build` in `device4-kds-build4` |
| Start and stop | `docker compose up -d --build`, `docker compose down`, `docker compose ps`, `docker compose logs -f` |
| Usage note | Click inside the page once so the browser allows the audio chime |
| Troubleshooting | No chime: click page and check Sound state. No tickets: no paid orders. Prep stock empty: API unreachable. 500 page: old container holds port 3000 |

## Device 5 - Customer Order Monitor

| Item | Detail |
|---|---|
| Build | 4.2 |
| Hostname and IP | desktop-bg8kfd4, 100.88.45.23 |
| Purpose | Customer-facing status display |
| Container | `web` from `nginx:1.27-alpine` |
| Ports | 3000 |
| Main features | PREPARING and READY FOR PICKUP columns, table labels and notes, combined table display, Announce on and off, Call button, Please collect flag, sound and speech synthesis |
| Technologies | nginx, HTML, CSS, vanilla JavaScript, Web Audio, Speech Synthesis API, Docker Compose |
| Folder structure | `web\` index.html, config.js, theme.css, theme.js, logo.png, assets\. `docker-compose.yml`, `nginx.conf`, `README.md`, start scripts, launcher |
| Dependencies | Kong on Device 2. Device 1 API |
| Configuration | `web\config.js` `KONG_IP = '100.118.239.37'` |
| API connections | `GET /orders?active=1` |
| Docker deployment | `docker compose up -d --build` in `device5-monitor-build4` |
| Start and stop | `docker compose up -d --build`, `docker compose down`, `docker compose ps`, `docker compose logs -f` |
| Troubleshooting | No voice: click Announce once to unlock browser audio. `No orders cooking right now`: no preparing orders. Blank status: API unreachable. 500 page: old container holds port 3000 |

## Device 6 - Employee Portal

| Item | Detail |
|---|---|
| Build | 4.2 |
| Hostname and IP | desktop-mi4au3c, 100.70.163.86 |
| Purpose | Employee time clock and payslip preview |
| Container | `web` from `nginx:1.27-alpine` |
| Ports | 3000 |
| Main features | Employee ID and PIN sign in, Clock In and Clock Out, My pay estimate, Payslip preview and browser print, attendance log |
| Technologies | nginx, HTML, CSS, vanilla JavaScript, Docker Compose |
| Folder structure | `web\` index.html, config.js, theme.css, theme.js, logo.png. `docker-compose.yml`, `nginx.conf`, `README.md`, start scripts, launcher |
| Dependencies | Kong on Device 2. Device 1 API and employee records created on Device 1 Admin |
| Configuration | `web\config.js` `KONG_IP = '100.118.239.37'` |
| API connections | `POST /portal/me`, `POST /portal/clock` |
| Docker deployment | `docker compose up -d --build` in `device6-employee-portal-build4` |
| Start and stop | `docker compose up -d --build`, `docker compose down`, `docker compose ps`, `docker compose logs -f` |
| Data note | This device is only a frontend. Attendance and payroll data are stored by Device 1 in `api-data\db.json` |
| Troubleshooting | `bad_credentials`: check ID and PIN. `too_many_attempts`: wait 60 seconds. `already_clocked_in` or `not_clocked_in`: use the matching button. Staff cannot sign in: create the employee on Device 1 Admin first |
