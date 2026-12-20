# Device 1 - ERPNext Link, Core Backend, SQLite API, Admin

Tailscale IP: `100.105.53.114`
Runs: Restaurant API (port 4000), Admin web (port 3000). Kong is NOT on this device.

## Setup
1. Turn on Tailscale.
2. Check `.env` has the real ERPNext keys. `.env.example` shows the required fields.
3. Put the latest `api-data` folder here if you are carrying over orders and employees.
4. Run `START-DEVICE.bat` (Windows) or `START-DEVICE.command` (macOS/Linux), or run:
   `docker compose up -d --build`
5. Open `http://localhost:3000` (Admin dashboard).

## Verify
- `docker compose ps` shows `restaurant-api` and `web` running.
- `curl http://localhost:4000/api/v1/health` returns JSON with `ok:true`.
- `docker compose logs -f` shows API requests and ERPNext sync messages.
- `docker compose down` stops this device.

## Notes
- API port 4000 must be reachable from Device 2 (Kong target `http://100.105.53.114:4000`).
- Admin nginx proxies `/api/` to the local API on port 4000.
- `api-data/db.json` is the persistent store. Back it up before deleting this folder.

## Health checks
- The admin health bar now runs probes from the Device 1 API (`POST /api/v1/health/probe`).
- Other devices do not need CORS or new files for the health bar to work. Only Device 1 must be updated.
