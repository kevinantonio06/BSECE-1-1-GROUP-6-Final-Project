# Deployment Instructions

**System:** Freddy Fazbear's Pizzeria Restaurant Management System
**Group:** BSECE 1-1, Group 6, Presenter #1
**Document date:** 2026-12-20
**Packages covered:** Device 1 Build 4.3, Devices 2 to 6 Build 4.2

## 1. Deployment topology

| Device | Package folder | Hostname | Tailscale IP | Published ports |
|---|---|---|---|---|
| 1 | `device1-erpnext-admin-build4` | win10-04192025 | 100.105.53.114 | 4000 API, 3000 Admin |
| 2 | `device2-kong-kiosk-build4` | laptop-j78aqhmc | 100.118.239.37 | 8000 Kong proxy, 127.0.0.1:8001 Kong admin, 3000 Kiosk |
| 3 | `device3-pos-build4` | johns-macbook-air | 100.83.133.63 | 3000 POS |
| 4 | `device4-kds-build4` | laptop-4fi9pue0 | 100.114.95.69 | 3000 KDS |
| 5 | `device5-monitor-build4` | desktop-bg8kfd4 | 100.88.45.23 | 3000 Monitor |
| 6 | `device6-employee-portal-build4` | desktop-mi4au3c | 100.70.163.86 | 3000 Employee Portal |

Tailnet MagicDNS suffix: `tailab96a8.ts.net`.

Deploy in this order: Device 1, Device 2, Device 3, Device 4, Device 5, Device 6.

## 2. Prerequisites

### 2.1 Hardware and operating system

- Six machines, one per device package. Windows 10 or 11 for Devices 1, 2, 4, 5, and 6. macOS for Device 3.
- At least 4 GB RAM free on Device 1 and Device 2. At least 1 GB on Devices 3 to 6.
- A modern browser on each machine, for example Chrome or Edge. Safari on macOS.

### 2.2 Software

| Software | Where | Notes |
|---|---|---|
| Docker Desktop with Docker Compose v2 | All six devices | Start Docker Desktop once after install so the engine is running |
| Tailscale | All six devices | Sign in with the account that belongs to the tailnet `tailab96a8.ts.net` |
| PowerShell 5.1 or newer | Windows devices | Runs the Windows launcher `launcher.ps1` |
| bash 3.2 or newer | Device 3 macOS | Runs `START-DEVICE-POS.command` |
| Optional: ERPNext site with API key and secret | Device 1 only | The system runs without ERPNext, with ERP features disabled |
| Optional: VS Code | Any device | The Windows launcher can open the device folder in VS Code |

### 2.3 Tailscale checklist

Run on every device:

```powershell
tailscale status
```

Expected: all six nodes visible with these addresses.

```
100.105.53.114   win10-04192025     Device 1
100.118.239.37   laptop-j78aqhmc    Device 2
100.83.133.63    johns-macbook-air  Device 3
100.114.95.69    laptop-4fi9pue0    Device 4
100.88.45.23     desktop-bg8kfd4    Device 5
100.70.163.86    desktop-mi4au3c    Device 6
```

Do not use these stale addresses from older drafts: 100.124.158.98, 100.75.201.126, 100.101.47.55, 100.93.66.102, 100.75.35.88.

## 3. Package layout

Each package folder contains:

```
DeviceX-...-Build4.Y\
  deviceX-...-build4\        Device folder with docker-compose.yml
    web\                     Static frontend files
    nginx.conf               nginx site configuration
    README.md                Device notes
    START-DEVICE.bat         Windows start shortcut
    START-DEVICE.command     macOS start shortcut
    docker-compose.yml
    (Device 1 only) api\, api-data\, data\, .env.example
    (Device 2 only) kong\kong.yml
  launcher\                  Windows launcher, or macOS launcher for Device 3
    target.txt               Names the device folder beside the launcher
```

Keep the `launcher` folder beside the device folder. The launcher reads `target.txt` and runs Docker Compose inside the named device folder.

Never commit or upload the real `.env` file. This submission includes only `.env.example`.

## 4. Environment configuration on Device 1

Device 1 reads ERPNext settings from `device1-erpnext-admin-build4/.env` through `env_file: .env` in `docker-compose.yml`.

Template from `.env.example`:

```dotenv
ERPNEXT_URL=https://your-erpnext-site.example
ERPNEXT_API_KEY=your_api_key
ERPNEXT_API_SECRET=your_api_secret
ERPNEXT_COMPANY=Freddy Fazbear's Pizzeria
ERPNEXT_WAREHOUSE=Stores - FFP
```

Optional variables with defaults:

| Variable | Default | Purpose |
|---|---|---|
| `ERPNEXT_CUSTOMER` | `Walk-in Customer` | Customer on Sales Invoice |
| `ERPNEXT_VAT_ACCOUNT` | not set | Adds a 12% VAT tax row to Sales Invoice when set |
| `ERPNEXT_PRICE_LIST` | `Standard Selling` | Price list for menu price refresh |
| `ERPNEXT_VALUATION_RATE` | `1` | Fallback unit cost for Material Receipt |
| `ERPNEXT_TZ_OFFSET` | `8` | Hour offset used for HRMS check-in timestamps |
| `ERPNEXT_EMP_GENDER` | `Other` | Gender field on created Employee records |

Steps:

1. Copy `.env.example` to `.env` in the Device 1 device folder.
2. Fill in the real ERPNext URL, API key, API secret, company, and warehouse.
3. If the values are blank or missing, the API still starts and `enabled` is false in `/api/v1/erpnext/status`.

No other device needs an `.env` file.

## 5. Configuration values in source

| File | Device | Current value |
|---|---|---|
| `device2-kong-kiosk-build4/kong/kong.yml` | 2 | Upstream `http://100.105.53.114:4000`, route `/api/v1`, `strip_path: false` |
| `device1-erpnext-admin-build4/web/config.js` | 1 | `window.NODES` health targets for the six devices |
| `device2-kong-kiosk-build4/web/config.js` | 2 | `API_BASE = 'http://' + location.hostname + ':8000'` |
| `device3-pos-build4/web/config.js` | 3 | `KONG_IP = '100.118.239.37'` |
| `device4-kds-build4/web/config.js` | 4 | `KONG_IP = '100.118.239.37'` |
| `device5-monitor-build4/web/config.js` | 5 | `KONG_IP = '100.118.239.37'` |
| `device6-employee-portal-build4/web/config.js` | 6 | `KONG_IP = '100.118.239.37'` |

Change the Kong upstream only if Device 1 changes address. Change `KONG_IP` on Devices 3 to 6 only if Device 2 changes address. After editing `config.js`, hard refresh the browser with Ctrl+Shift+R, or Cmd+Shift+R on macOS. nginx serves the `web` folder as a bind mount, so no rebuild is needed.

## 6. Deploy each device

Commands below are PowerShell on Windows. On macOS use the same commands inside the device folder.

### 6.1 Device 1, backend and Admin

```powershell
cd "C:\path\to\Device1-ERPNext-Admin-Build4.3\device1-erpnext-admin-build4"
docker compose up -d --build
docker compose ps
```

Expected containers: `restaurant-api` healthy and `web` healthy on port 3000.

Verify:

```powershell
curl.exe -m 5 http://localhost:4000/api/v1/health
curl.exe -m 5 http://localhost:3000/
```

Open `http://localhost:3000` for the Admin dashboard.

The API image is built locally from `api/Dockerfile`. Any change to `api/server.js` or `api/erpnext.js` needs `--build`, which the command includes.

### 6.2 Device 2, Kong CE and Kiosk

```powershell
cd "C:\path\to\Device2-Kong-Kiosk-Build4.2\device2-kong-kiosk-build4"
docker compose up -d --build
docker compose ps
```

Expected containers: `kong` healthy on port 8000 and `web` healthy on port 3000. The Kong admin API is bound to `127.0.0.1:8001` only.

Verify through the gateway:

```powershell
curl.exe -m 5 http://localhost:8000/api/v1/health
curl.exe -m 5 http://localhost:8000/api/v1/menu
curl.exe -m 5 http://localhost:3000/
```

Open `http://localhost:3000` for the Kiosk.

### 6.3 Devices 3 to 6, static frontends

```powershell
cd "C:\path\to\Device3-POS-Build4.2\device3-pos-build4"
docker compose up -d --build
docker compose ps
```

Repeat for Device 4 KDS, Device 5 Monitor, and Device 6 Employee Portal with their own folders.

Expected container on each: `web` healthy on port 3000.

Verify each page and the shared API path:

```powershell
curl.exe -m 5 http://localhost:3000/
curl.exe -m 5 http://100.118.239.37:8000/api/v1/health
```

Open `http://localhost:3000` for the local interface. From another tailnet device, open `http://<device IP>:3000`.

## 7. Launchers

### 7.1 Windows launcher, Devices 1, 2, 4, 5, 6

1. Unzip the package so the `launcher` folder and `deviceX-build4` folder sit side by side.
2. Double-click `launcher\Launcher.exe`.
3. If Windows SmartScreen blocks the unsigned program, click More info then Run anyway, or run `launcher\launch.cmd` instead.
4. The launcher performs eight steps: find the device folder, check Tailscale, check Docker, start containers, verify the local page, check API health, open VS Code, open the browser.
5. Read the final summary: READY with exit code 0, READY WITH WARNINGS with exit code 1, or NOT READY with exit code 2.
6. The log is written to `launcher\launcher-log.txt`. Do not include this log in submitted zips.

Options:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File launcher\launcher.ps1 -Port 3001 -NoBrowser -NoVSCode -DockerWaitSeconds 120
```

If Docker cannot start, the Windows launcher falls back to serving the page with Python on the next free port. The page loads but the API health check warns.

### 7.2 macOS launcher, Device 3

1. Unzip so `launcher` and `device3-pos-build4` sit side by side.
2. If double-click opens the file in TextEdit, run `chmod +x` on `START-DEVICE-POS.command` in Terminal, or remove quarantine with `xattr -dr com.apple.quarantine /path/to/launcher`.
3. Double-click `launcher\START-DEVICE-POS.command`.
4. The launcher checks Tailscale, Docker Desktop, port 3000, the page title `Freddy Fazbear's Pizzeria - Cashier POS`, and the Kong health endpoint.
5. Exit code 0 means READY, 1 means READY WITH WARNINGS, 2 means NOT READY. Log is `launcher\launcher-log.txt`.

Common error codes:

| Code | Meaning | Action |
|---|---|---|
| E1-01 | Device folder missing or `target.txt` mismatch | Put the device folder beside `launcher`, keep `target.txt` as the folder name |
| E2-03 | Tailscale not connected in 45 s | Open Tailscale, sign in, rerun |
| E3-03 | Docker engine did not start | Start Docker Desktop manually, check its error, rerun |
| E4-01 | Another program or container holds port 3000 | Stop that program or old container, rerun |
| E4-04 | `docker compose up` failed | Read the printed error and `docker compose logs` |
| E5-01 | Nothing answers on the port after 20 s | Check `docker compose logs` in the device folder |
| E5-02 | Page title mismatch | Something else is on the port. Free it and rerun |
| E6-04 | `config.js` names a different Kong IP | Replace `web\config.js` with the current one and hard refresh |

## 8. Upgrading from an older package on the same laptop

Port 3000 can serve only one container at a time. An old container left running from another build will hold the port and the new container will fail to bind. This was observed on Device 5 when `device5-monitor-web-1` from an older build blocked `device5-monitor-build4-web-1`.

Correct upgrade steps on any device:

```powershell
# In the OLD device folder
docker compose down

# In the NEW device folder
docker compose up -d --build --force-recreate
docker compose ps
```

If an old container is already orphaned, remove it by name:

```powershell
docker ps -a --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
docker rm -f <old-container-name>
```

The Device 1 Build 4.3 upgrade from Build 4.2:

1. Replace the Device 1 folder with the Build 4.3 package.
2. Inside `device1-erpnext-admin-build4` run:

```powershell
docker compose up -d --build --force-recreate
```

3. Hard refresh `http://localhost:3000`. The rebuild is required because `api/server.js` is baked into the API image. Devices 2 to 6 stay on Build 4.2.

## 9. Day-to-day operations

### 9.1 Start, stop, restart, check

```powershell
docker compose up -d            # start
docker compose down             # stop and remove containers for this project
docker compose restart          # restart
docker compose ps               # status and health
docker compose logs --tail 100  # recent logs
docker compose logs -f          # follow logs
```

Run these inside the device folder. `docker compose down` only affects the compose project in the current folder. It does not stop an older package with a different project name.

### 9.2 Docker Desktop shortcut

Docker CLI on Windows may be installed at `%LOCALAPPDATA%\Programs\DockerDesktop\resources\bin\docker.exe`. The launcher finds it. For manual commands make sure `docker` is on PATH or use the full path.

## 10. Verification checklist

Run from any machine on the tailnet. Replace Device 1 IP if the network changed.

```powershell
# Device 1 direct
curl.exe -m 5 http://100.105.53.114:4000/api/v1/health

# Gateway on Device 2
curl.exe -m 5 http://100.118.239.37:8000/api/v1/health

# Admin and Kiosk
curl.exe -m 5 http://100.105.53.114:3000/
curl.exe -m 5 http://100.118.239.37:3000/

# POS, KDS, Monitor, Employee Portal
curl.exe -m 5 http://100.83.133.63:3000/
curl.exe -m 5 http://100.114.95.69:3000/
curl.exe -m 5 http://100.88.45.23:3000/
curl.exe -m 5 http://100.70.163.86:3000/
```

Expected result on each UI URL: HTTP 200 with the device page. Expected on `/api/v1/health`: JSON with `"ok": true` and `"api": true`.

From another device, the Admin health bar should show ONLINE for Kong CE, Kiosk, POS, KDS, Monitor, and Employee Portal. ERPNext shows ONLINE only when credentials work.

### 10.1 ERPNext first-time setup

Only when ERPNext is used. Inside the Device 1 folder:

```powershell
docker compose exec restaurant-api node erp-setup.js
```

Then check:

```powershell
curl.exe -m 5 http://localhost:4000/api/v1/erpnext/status
```

Expected: `"enabled": true`, `"last_error": null`.

## 11. Proof of deployment on a separate machine

The Classroom requirement asks for evidence that the client or presentation computer is not the backend host. Capture the following on the device used as the client and on Device 1, with clear machine identity:

| Evidence | Command or view |
|---|---|
| Client hostname and IP | `hostname`, `ipconfig` on Windows or `ifconfig` on macOS, plus `tailscale ip -4` |
| Client system information | `systeminfo` on Windows or `sw_vers` and `uname -a` on macOS |
| Device 1 hostname and IP | `hostname` and `tailscale ip -4` on Device 1 |
| Backend service status | `docker compose ps` in the Device 1 folder, showing `restaurant-api` healthy |
| Gateway status | `docker compose ps` in the Device 2 folder, showing `kong` healthy |
| Service logs | `docker compose logs --tail 50` on Device 1 and Device 2 during an order flow |
| Gateway routing evidence | Device 2 access logs showing `/api/v1` requests from Devices 3 to 6 |
| Client view from another machine | Browser on a non-host device opening the UI URL and the Admin health bar showing ONLINE |
| Network proof | `tailscale status` from the client showing both the client and Device 1 |

Save screenshots and log files in `07-Proof-of-Deployment/evidence/`. The evidence index is `07-Proof-of-Deployment/evidence/README.md` and the proof record is `07-Proof-of-Deployment/PROOF-OF-DEPLOYMENT.md`.

## 12. Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| `Can't reach the server. Retrying` on a frontend | Tailscale down, Kong down, or API down | Check Tailscale on Device 2, `docker compose ps` on Device 2, `docker compose ps` on Device 1 |
| nginx shows a 500 page | Old container holds port 3000 | `docker compose down` in the old folder, then start the correct folder |
| `docker compose up` fails on port 3000 | Another process or container owns the port | `docker ps -a`, stop the owner, or change the published port |
| Kong returns 502 | Device 1 API is down or Kong upstream IP is wrong | Check `curl http://100.105.53.114:4000/api/v1/health` and the upstream in `kong/kong.yml` |
| Browser CORS error | Origin not allowed by Kong CORS plugin | Use a device address allowed in `kong.yml`, or access through the same host on port 8000. All nginx configs send `Access-Control-Allow-Origin: *` |
| `/api/v1/health` shows `"erpnext": false` | ERPNext URL, key, or secret invalid, or no internet | Check `.env` and `GET /api/v1/erpnext/status` `last_error`. Local features still work |
| Admin health chip OFFLINE under mobile data | Tailscale relay latency above the 6 second probe timeout | Use a shared hotspot or place devices on the same network |
| `PUT /inventory/:code` returns 502 | ERPNext Stock Reconciliation failed | Check ERPNext credentials and item, then retry |
| Old device page still shown | Browser cache | Ctrl+Shift+R or Cmd+Shift+R. `index.html` loads `config.js?v=20261219` |
| Device 3 launcher warns E6-04 | `web/config.js` still names an old Kong IP | Replace with `KONG_IP = '100.118.239.37'` and hard refresh |
| Docker Desktop says unable to start | WSL2 or virtualization issue | Run `wsl --update` or enable virtualization in BIOS |

## 13. Uninstall or cleanup

On each device, inside the device folder:

```powershell
docker compose down
```

Then delete the extracted package folder. No images are pushed to a registry. Images are either pulled from Docker Hub (`nginx:1.27-alpine`, `node:20-alpine`, `kong:3.4`) or built locally (Device 1 API).

Data on Device 1 is only in `api-data/db.json`. Back it up before deleting the folder.
