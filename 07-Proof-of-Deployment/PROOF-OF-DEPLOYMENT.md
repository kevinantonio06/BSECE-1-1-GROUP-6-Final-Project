# Proof of Deployment on a Separate Machine

**System:** Freddy Fazbear's Pizzeria Restaurant Management System
**Group:** BSECE 1-1, Group 6, Presenter #1
**Document date:** 2026-12-20
**Status:** Evidence captured for Devices 1 to 5 on 2026-12-21 to 2026-12-22. Device 6 pending because its owner was absent.

## 1. Requirement

The classroom instruction states:

> Use a client or presentation computer that is different from the machine hosting the backend services.
> A VPN connection to a home computer is allowed, but you must prove that it is a separate machine. Show its hostname, IP address, system information, service status, or deployment logs.
> Demonstrate actual microservices implementation. Identify the services and show their API communication, running processes or containers, and logs.

This document defines what will be captured, which machine proves which claim, and where each file goes.

## 2. Current status

| Item | State as of 2026-12-22 |
|---|---|
| Live demonstration | Completed on 2026-12-19. All six devices worked, all features were shown, and no bugs were observed |
| Screenshots and logs saved during the live demo | None. The group leader confirmed no captures were saved |
| Recapture session | Held 2026-12-21 late night to 2026-12-22 early morning. Devices 1 to 5 captured. Device 6 absent and offline, pending |
| Evidence files in this folder | 5 device evidence logs, 1 combined connectivity log, 1 Kong access log, 30 screenshots in `evidence/`. See `evidence/README.md` for the full index |

No screenshot, log, or machine output in this folder is fabricated. Every file added under `evidence/` must come from a real run.

## 3. Machines used for proof

Backend host:

| Field | Value |
|---|---|
| Device | Device 1 |
| Hostname | win10-04192025 |
| Tailscale IP | 100.105.53.114 |
| Services | `restaurant-api` on port 4000, Admin `web` nginx on port 3000 |

Client and presentation candidate:

| Device | Hostname | Tailscale IP | OS | Client interface |
|---|---|---|---|---|
| Device 3 | johns-macbook-air | 100.83.133.63 | macOS | Cashier POS |
| Device 4 | laptop-4fi9pue0 | 100.114.95.69 | Windows | Kitchen Display |
| Device 5 | desktop-bg8kfd4 | 100.88.45.23 | Windows | Customer Monitor |
| Device 6 | desktop-mi4au3c | 100.70.163.86 | Windows | Employee Portal |
| Device 2 | laptop-j78aqhmc | 100.118.239.37 | Windows | Kong gateway and Kiosk |

The strongest proof is the Device 3 or Device 4 browser opening a page served from its own IP while the backend runs on Device 1, plus the Device 1 and Device 2 terminal outputs showing the containers and logs. Use any non-Device-1 machine as the client. Device 2 can also serve as the client for the gateway role, but the cleanest backend versus client split is Device 1 against Device 3, 4, 5, or 6.

## 4. Evidence checklist

Note: the 2026-12-21 recapture used the simplified list: machine identity, service status, logs, and selected screenshots for Devices 1 to 5. The longer checklist below is kept as reference for an optional complete capture. The files actually captured are listed in `evidence/README.md`.

Capture every item below. Suggested file names use the pattern `PD-<number>-<slug>.png` or `.txt`.

### 4.1 Client machine identity

| ID | Machine | Capture | Command or view | What it proves | File name | Status |
|---|---|---|---|---|---|---|
| PD-01 | Client, for example Device 4 | Hostname and IPv4 configuration | `hostname` and `ipconfig /all` on Windows, or `hostname` and `ifconfig` on macOS | Client machine identity and local network address | PD-01-client-hostname-ip.png | PENDING |
| PD-02 | Client | Tailscale address and peer list | `tailscale ip -4` and `tailscale status` | Client is a separate tailnet node, not Device 1 | PD-02-client-tailscale.png | PENDING |
| PD-03 | Client | System information | `systeminfo` on Windows, or `sw_vers` plus `uname -a` on macOS | Operating system and machine profile | PD-03-client-systeminfo.png | PENDING |
| PD-04 | Device 1 | Hostname and IPv4 configuration | `hostname` and `ipconfig /all` | Backend host is a different machine from the client | PD-04-backend-hostname-ip.png | PENDING |
| PD-05 | Device 1 | Tailscale address and peer list | `tailscale ip -4` and `tailscale status` | Both machines appear as separate tailnet nodes with different addresses | PD-05-backend-tailscale.png | PENDING |

### 4.2 Service status and containers

| ID | Machine | Capture | Command or view | What it proves | File name | Status |
|---|---|---|---|---|---|---|
| PD-06 | Device 1 | Container status | `docker compose ps` in `device1-erpnext-admin-build4` | `restaurant-api` and `web` are running and healthy | PD-06-device1-compose-ps.png | PENDING |
| PD-07 | Device 2 | Container status | `docker compose ps` in `device2-kong-kiosk-build4` | `kong` and `web` are running and healthy | PD-07-device2-compose-ps.png | PENDING |
| PD-08 | Devices 3 to 6 | Container status | `docker compose ps` in each device folder | Each frontend container is running and healthy | PD-08-device3-6-compose-ps.png | PENDING |
| PD-09 | Device 1 | Running processes inside container | `docker compose top` or `docker compose exec restaurant-api ps` | The API is a separate Node.js process inside its own container | PD-09-device1-processes.png | PENDING |
| PD-10 | Device 2 | Kong service route state | `curl.exe http://127.0.0.1:8001/routes` and `curl.exe http://127.0.0.1:8001/services` | Kong has the `restaurant-api` service and `api-v1` route | PD-10-kong-routes.png | PENDING |

### 4.3 API communication and logs

| ID | Machine | Capture | Command or view | What it proves | File name | Status |
|---|---|---|---|---|---|---|
| PD-11 | Device 2 | Gateway logs during an order flow | `docker compose logs --tail 50 kong` | Requests from Devices 3 to 6 hit `/api/v1` through Kong | PD-11-kong-logs.png | PENDING |
| PD-12 | Device 1 | API logs during an order flow | `docker compose logs --tail 50 restaurant-api` | API receives the forwarded requests and writes `db.json` | PD-12-api-logs.png | PENDING |
| PD-13 | Client | Gateway health from the client | `curl.exe -m 5 http://100.118.239.37:8000/api/v1/health` | Client reaches the gateway over Tailscale | PD-13-client-gateway-health.png | PENDING |
| PD-14 | Client | Direct backend health from the client | `curl.exe -m 5 http://100.105.53.114:4000/api/v1/health` | Client reaches Device 1 API over Tailscale and gets `ok: true` | PD-14-client-backend-health.png | PENDING |
| PD-15 | Device 1 | Database file after an order | `Get-Content api-data\db.json -Raw` or Admin evidence | Data is stored only on Device 1 | PD-15-db-json.png | PENDING |

### 4.4 Separate-machine browser proof

| ID | Client | Capture | What it proves | File name | Status |
|---|---|---|---|---|---|
| PD-16 | Device 4 KDS | Browser address bar showing `http://100.114.95.69:3000` or `http://localhost:3000` on Device 4 with an active order paid from Device 3 | KDS runs on its own machine and reads data from Device 1 through Kong on Device 2 | PD-16-kds-on-device4.png | PENDING |
| PD-17 | Device 3 POS | Browser address bar showing `http://localhost:3000` on Device 3 with the Kiosk order lobby listing an order placed on Device 2 | POS on a different machine sees the kiosk order through Kong | PD-17-pos-on-device3.png | PENDING |
| PD-18 | Device 5 Monitor | Browser view of the Monitor page with the order moving from PREPARING to READY FOR PICKUP | The monitor on a third machine reflects KDS actions in real time | PD-18-monitor-on-device5.png | PENDING |
| PD-19 | Device 1 Admin | Admin health bar showing Kong CE, Kiosk, POS, KDS, Monitor, and Employee Portal ONLINE | All six devices are reachable as separate nodes | PD-19-admin-health-bar.png | PENDING |
| PD-20 | Device 6 Portal | Employee Portal signed in and clocked in on Device 6 | Employee frontend on its own machine writes attendance to Device 1 | PD-20-portal-on-device6.png | PENDING |

### 4.5 Microservice boundary evidence

| ID | Capture | What it proves | File name | Status |
|---|---|---|---|---|
| PD-21 | Screenshot of each device's `docker-compose.yml` services section or `docker compose config --services` output | Each device is its own Compose project with its own containers | PD-21-compose-services.png | PENDING |
| PD-22 | `docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"` on Device 1 and Device 2 | Containers are distinct processes with distinct published ports | PD-22-docker-ps.png | PENDING |
| PD-23 | Tailscale status from any device showing all six nodes | Six separate hosts on the private network | PD-23-tailscale-six-nodes.png | PENDING |
| PD-24 | Browser view of Device 1 Admin `http://100.105.53.114:3000` opened from Device 2 or another client | Admin interface is reachable from a remote client machine | PD-24-admin-from-client.png | PENDING |

## 5. Order of capture during the session

1. Power on Device 1 and Device 2 first. Start Tailscale and Docker Desktop on both.
2. Run PD-04, PD-05, PD-06, PD-09, PD-10 on Device 1 and Device 2.
3. Power on the client device, for example Device 4, and Device 3. Capture PD-01, PD-02, PD-03 on the client and PD-13, PD-14.
4. Start all device packages. Capture PD-07, PD-08, PD-19, PD-21, PD-22, PD-23.
5. Run the end-to-end order flow: Kiosk order on Device 2, payment on Device 3, ticket on Device 4, monitor update on Device 5. Capture PD-11, PD-12 as the flow runs, and PD-16, PD-17, PD-18.
6. Open Admin from a client machine PD-24 and capture PD-15, PD-19.
7. Sign in on the Employee Portal on Device 6 and clock in. Capture PD-20.
8. Copy every file into `evidence/` with the suggested file names.

## 6. Commands reference

```powershell
# Client machine identity
hostname
ipconfig /all
systeminfo
tailscale ip -4
tailscale status

# macOS client equivalents
hostname
ifconfig
sw_vers
uname -a
tailscale ip -4
tailscale status

# Container status and processes
docker compose ps
docker compose top
docker ps -a --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"

# Logs during an order flow
docker compose logs --tail 50 kong
docker compose logs --tail 50 restaurant-api

# Gateway and backend checks from the client
curl.exe -m 5 http://100.118.239.37:8000/api/v1/health
curl.exe -m 5 http://100.105.53.114:4000/api/v1/health
curl.exe -m 5 http://100.118.239.37:8000/api/v1/menu

# Kong admin routes and services on Device 2
curl.exe http://127.0.0.1:8001/routes
curl.exe http://127.0.0.1:8001/services
```

On macOS replace `curl.exe` with `curl` and `ipconfig /all` with `ifconfig`.

## 7. What must not appear in evidence

- No `.env` contents, API key, API secret, or token. Blur or omit any ERPNext credential panel.
- No personal account email addresses if the instructor requires them hidden. Tailscale account names are acceptable machine identity data.
- No launcher log that contains private paths or credentials.
- No edited or staged screenshots. Capture the real screen.

## 8. Sign-off block

Fill after the capture session. This table is the cover page for the evidence folder.

| Field | Value |
|---|---|
| Capture date | 2026-12-21 to 2026-12-22 |
| Client machine hostname | Johns-MacBook-Air, Device 3 |
| Client Tailscale IP | 100.83.133.63 |
| Backend host hostname | win10-04192025 |
| Backend Tailscale IP | 100.105.53.114 |
| Captured by | Rolando, Kevin, Carlo, James, Eliza. Jykhel absent |
| Files placed in evidence/ | 5 device evidence logs, combined-connectivity-log.txt, kong-access-log.txt, 30 screenshots in 3 categories. Index in `evidence/README.md` |
| Items failed or skipped | Device 6 Employee Portal pending. Device 4 `docker compose ps` empty because its container is named `device4-kds-web-1`; `docker ps` shows it healthy. Recapture skipped, not needed |

## 9. Evidence index

`evidence/README.md` lists every file placed in the folder and the claim it supports. Keep file names matching the checklist so the index and the document stay aligned.
