# Device 3 - Cashier POS

Tailscale IP: `100.83.133.63`
Runs: POS web (port 3000).

## Setup
1. Turn on Tailscale.
2. Run `START-DEVICE.bat` or `START-DEVICE.command`, or run:
   `docker compose up -d --build`
3. Open `http://localhost:3000`.

## Verify
- `docker compose ps` shows web running.
- `curl http://localhost:3000` returns the POS page.
- `curl http://100.118.239.37:8000/api/v1/health` returns `ok:true`.
- `docker compose logs -f` shows access logs.
- `docker compose down` stops this device.

## Notes
- API calls go through Device 2 Kong at `http://100.118.239.37:8000` (`web/config.js`).
- Test server address: `http://100.118.239.37:8000/api/v1/menu`.
