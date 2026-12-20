# Device 2 - Kong CE API Gateway and Customer Kiosk

Tailscale IP: `100.118.239.37`
Runs: Kong CE gateway (port 8000, admin 8001 localhost), Kiosk web (port 3000).

## Setup
1. Turn on Tailscale.
2. Confirm Device 1 backend is running on `http://100.105.53.114:4000`.
3. Run `START-DEVICE.bat` or `START-DEVICE.command`, or run:
   `docker compose up -d --build`
4. Open `http://localhost:3000` for the kiosk.

## Verify
- `docker compose ps` shows Kong and web running.
- `curl http://localhost:8000/api/v1/health` returns JSON with `ok:true`.
- `curl http://100.118.239.37:8000/api/v1/menu` returns the menu.
- `docker compose logs -f` shows gateway and kiosk requests.
- `docker compose down` stops this device.

## Notes
- Kong forwards `/api/v1` to `http://100.105.53.114:4000` (set in `kong/kong.yml`).
- Devices 3, 4, 5 and 6 call this device at `http://100.118.239.37:8000`.
- Kiosk `web/config.js` uses this laptop's hostname on port 8000 automatically.
