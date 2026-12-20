# Device 4 - Kitchen Display System

Tailscale IP: `100.114.95.69`
Runs: KDS web (port 3000).

## Setup
1. Turn on Tailscale.
2. Run `START-DEVICE.bat` or `START-DEVICE.command`, or run:
   `docker compose up -d --build`
3. Open `http://localhost:3000`.
4. Click once inside the page so the browser allows the new-order audio chime.

## Verify
- `docker compose ps` shows web running.
- `curl http://localhost:3000` returns the KDS page.
- `curl http://100.118.239.37:8000/api/v1/health` returns `ok:true`.
- `docker compose logs -f` shows access logs.
- `docker compose down` stops this device.

## Notes
- API calls go through Device 2 Kong at `http://100.118.239.37:8000` (`web/config.js`).
- If you see a 500 page from nginx, an old container may hold port 3000. Run `docker compose down` in this folder, then start again.
