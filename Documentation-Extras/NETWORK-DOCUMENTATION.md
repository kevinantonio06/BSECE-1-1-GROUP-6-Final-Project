# Network Documentation

**System:** Freddy Fazbear's Pizzeria Restaurant Management System
**Group:** BSECE 1-1, Group 6, Presenter #1
**Document date:** 2026-12-20
**Status of this document:** Supplementary, separate from the eight Google Classroom items
**Sources:** live `tailscale status --json` on Kevin's laptop, Device source `web/config.js`, `kong/kong.yml`, `HANDOFF-20261219-BUILD4.3-LOCKED.md`

## 1. Network type

All six devices join one Tailscale tailnet. Tailscale builds a WireGuard mesh between the nodes, so each device can reach the others by its `100.x.x.x` address from anywhere with internet access, including mobile data and home networks.

| Property | Value |
|---|---|
| Tailnet MagicDNS suffix | `tailab96a8.ts.net` |
| Address range | Tailscale CGNAT range 100.64.0.0/10 |
| Transport | WireGuard with automatic NAT traversal and DERP relay fallback |
| DNS names | Enabled by MagicDNS. Example: `laptop-j78aqhmc.tailab96a8.ts.net` |
| HTTP between devices | Plain HTTP on the tailnet. No TLS between devices |

## 2. Device addresses

Verified live with `tailscale status --json` on 2026-12-20. All six nodes are in the same tailnet.

| Device | Person | Hostname | Tailscale IP | MagicDNS name | OS | Role |
|---|---|---|---|---|---|---|
| 1 | Rolando | win10-04192025 | 100.105.53.114 | win10-04192025.tailab96a8.ts.net | Windows | Backend API, Admin, ERPNext |
| 2 | Kevin | laptop-j78aqhmc | 100.118.239.37 | laptop-j78aqhmc.tailab96a8.ts.net | Windows | Kong CE gateway, Kiosk |
| 3 | Carlo | johns-macbook-air | 100.83.133.63 | johns-macbook-air.tailab96a8.ts.net | macOS | Cashier POS |
| 4 | James | laptop-4fi9pue0 | 100.114.95.69 | laptop-4fi9pue0.tailab96a8.ts.net | Windows | Kitchen Display |
| 5 | Eliza | desktop-bg8kfd4 | 100.88.45.23 | desktop-bg8kfd4.tailab96a8.ts.net | Windows | Customer Monitor |
| 6 | Mcjykhel | desktop-mi4au3c | 100.70.163.86 | desktop-mi4au3c.tailab96a8.ts.net | Windows | Employee Portal |

Stale addresses from earlier drafts. Never use:

| Stale IP | Wrongly assigned to |
|---|---|
| 100.124.158.98 | Device 2 |
| 100.75.201.126 | Device 3 |
| 100.101.47.55 | Device 4 |
| 100.93.66.102 | Device 5 |
| 100.75.35.88 | Device 6 |

The old MagicDNS suffix `tail1fb130.ts.net` seen in an earlier handoff is also stale. The live suffix is `tailab96a8.ts.net`.

## 3. Ports and services

| Device | Service | Protocol | Port | Binding |
|---|---|---|---|---|
| 1 | Restaurant API | HTTP | 4000 | 0.0.0.0, reachable from tailnet |
| 1 | Admin web nginx | HTTP | 3000 | 0.0.0.0 |
| 2 | Kong proxy | HTTP | 8000 | 0.0.0.0 |
| 2 | Kong admin API | HTTP | 8001 | 127.0.0.1 only |
| 2 | Kiosk nginx | HTTP | 3000 | 0.0.0.0 |
| 3 | POS nginx | HTTP | 3000 | 0.0.0.0 |
| 4 | KDS nginx | HTTP | 3000 | 0.0.0.0 |
| 5 | Monitor nginx | HTTP | 3000 | 0.0.0.0 |
| 6 | Portal nginx | HTTP | 3000 | 0.0.0.0 |
| 1 | ERPNext API | HTTPS | 443 | Outbound from Device 1 to ERPNext site |

## 4. Communication paths

```mermaid
flowchart LR
  D2K["Device 2 Kiosk<br/>100.118.239.37:3000"] -->|"same host :8000"| KONG["Kong CE<br/>100.118.239.37:8000"]
  D3["Device 3 POS<br/>100.83.133.63:3000"] -->|":8000"| KONG
  D4["Device 4 KDS<br/>100.114.95.69:3000"] -->|":8000"| KONG
  D5["Device 5 Monitor<br/>100.88.45.23:3000"] -->|":8000"| KONG
  D6["Device 6 Portal<br/>100.70.163.86:3000"] -->|":8000"| KONG
  KONG -->|"http://100.105.53.114:4000/api/v1"| API["Device 1 Restaurant API<br/>100.105.53.114:4000"]
  D1A["Device 1 Admin<br/>100.105.53.114:3000"] -->|"nginx /api/ proxy"| API
  API -->|"HTTPS token auth"| ERP["ERPNext site"]
```

| From | To | Address | Purpose |
|---|---|---|---|
| Device 2 Kiosk browser | Kong on same laptop | `http://<current hostname>:8000` | API for menu, availability, orders |
| Device 3 POS browser | Kong on Device 2 | `http://100.118.239.37:8000` | API for menu, availability, unpaid orders, payment |
| Device 4 KDS browser | Kong on Device 2 | `http://100.118.239.37:8000` | Active orders, inventory, status updates |
| Device 5 Monitor browser | Kong on Device 2 | `http://100.118.239.37:8000` | Active orders |
| Device 6 Portal browser | Kong on Device 2 | `http://100.118.239.37:8000` | Portal sign in and clock |
| Device 1 Admin browser | Device 1 API through local nginx | `/api/` on same host port 3000 | All Admin operations |
| Kong on Device 2 | Device 1 API | `http://100.105.53.114:4000` | Forward `/api/v1` |
| Device 1 API | ERPNext site | `ERPNEXT_URL` over HTTPS | Items, prices, Bin, Sales Invoice, Stock Entry, HRMS |
| Any tailnet device | Any device UI | `http://<tailnet IP>:3000` | Remote viewing and health checks |

## 5. Kong routing and CORS

File: `device2-kong-kiosk-build4/kong/kong.yml`

| Setting | Value |
|---|---|
| Upstream service | `restaurant-api` at `http://100.105.53.114:4000` |
| Route | `api-v1`, path `/api/v1`, `strip_path: false` |
| CORS allowed origins | `http://localhost:3000`, `http://127.0.0.1:3000`, regex for `http://100.64-127.x.x:3000` |
| CORS allowed methods | GET, POST, PUT, PATCH, DELETE, OPTIONS |
| CORS allowed headers | Accept, Content-Type, Authorization |
| Exposed headers | Date |
| Max age | 3600 seconds |

Browser calls from Devices 3 to 6 use `http://100.118.239.37:8000`, which the origin regex covers. The origin of the page is the device IP on port 3000. The requested API host is Device 2 on port 8000. The regex in Kong matches only the page origin, so any tailnet IP on port 3000 is allowed.

Device 1 Admin calls `/api/v1/...` on its own origin `http://localhost:3000` or `http://100.105.53.114:3000`. The local nginx proxies `/api/` to `http://restaurant-api:4000`, so no CORS preflight is needed for the Admin calls.

The Build 4.3 health probe runs on the Device 1 API server, so the Admin health bar does not depend on CORS headers from other devices.

## 6. Health probes

`POST /api/v1/health/probe` on Device 1 accepts up to 20 targets and returns true only for HTTP 200 within 6 seconds.

Allowed target hosts:

- Tailscale range `100.64.x.x` to `100.127.x.x`
- `localhost`
- `127.0.0.1`

The probe rejects any other host, including public internet addresses. For the key `kong`, the path is forced to `/api/v1/health`.

Admin health chips and their targets:

| Chip | Target | Source |
|---|---|---|
| ERPNext | `GET /api/v1/health` field `erpnext` | Device 1 API |
| Kong CE | `http://100.118.239.37:8000/api/v1/health` | Default admin health path |
| Kiosk | `http://100.118.239.37:3000` | `window.NODES.kiosk` |
| POS | `http://100.83.133.63:3000` | `window.NODES.pos` |
| KDS | `http://100.114.95.69:3000` | `window.NODES.kds` |
| Monitor | `http://100.88.45.23:3000` | `window.NODES.monitor` |
| Employee Portal | `http://100.70.163.86:3000` | `window.NODES.portal` |

## 7. Connectivity behavior and constraints

| Condition | Effect |
|---|---|
| All devices on the same LAN or shared hotspot | Direct WireGuard paths, lowest latency, best for demonstration |
| Mobile data | Traffic may fall back to DERP relays in Hong Kong or Singapore with 0.7 to 2.1 second latency |
| Relay latency above 6 seconds | Admin health chips may show a device OFFLINE even when the device is running |
| Device powered off | Its UI and API are unreachable. Admin health chip shows OFFLINE |
| Tailscale signed out or stopped | That device loses all API and UI access to the other devices |
| Device 2 Kong down | Devices 3 to 6 lose API access. Device 1 Admin still works |
| Device 1 API down | All order and data functions stop. Frontends show `Can't reach the server` |
| ERPNext unreachable | Only ERP features degrade. Orders and attendance continue locally |

## 8. Troubleshooting

```powershell
# Check tailnet membership and addresses
tailscale status
tailscale ip -4
tailscale ping 100.105.53.114

# Check each device UI from Kevin's laptop
curl.exe -m 5 http://100.105.53.114:3000/
curl.exe -m 5 http://100.118.239.37:3000/
curl.exe -m 5 http://100.83.133.63:3000/
curl.exe -m 5 http://100.114.95.69:3000/
curl.exe -m 5 http://100.88.45.23:3000/
curl.exe -m 5 http://100.70.163.86:3000/

# Check API paths
curl.exe -m 5 http://100.118.239.37:8000/api/v1/health
curl.exe -m 5 http://100.105.53.114:4000/api/v1/health
```

| Symptom | Check | Fix |
|---|---|---|
| `tailscale status` does not list a device | Device off, offline, or signed into a different tailnet | Power on, start Tailscale, sign in to `tailab96a8.ts.net` |
| Admin chip OFFLINE only on mobile data | DERP relay latency | Switch to shared hotspot or same network |
| Devices 3 to 6 cannot reach API but Device 1 works | Kong container | `docker compose ps` and `docker compose logs kong` on Device 2 |
| Device 1 API unreachable from Kong | Device 1 containers or upstream IP | Check `curl http://100.105.53.114:4000/api/v1/health` and the upstream in `kong.yml` |
| CORS error in browser console | Origin port not 3000 or host not in tailnet range | Access pages on port 3000 from tailnet IPs, or call the same host through gateway |
| MagicDNS name does not resolve | MagicDNS disabled in admin console | Use the `100.x.x.x` address, already configured in `config.js` and `kong.yml` |

## 9. Security notes

- The API has no transport authentication. Access control is tailnet membership. Keep the tailnet invite list private.
- Kong admin API port 8001 is bound to `127.0.0.1` on Device 2 and is not exposed to the tailnet.
- Device 1 `.env` holds the ERPNext API key and secret. It is excluded from the submission.
- The Device 1 health probe restricts targets to tailnet and localhost addresses so the Admin page cannot probe arbitrary hosts.
- The Employee Portal uses an optional four-digit PIN with a 60 second lockout after five failed attempts. Other interfaces have no login.
- Do not expose any of these ports to the public internet.
