# Device 6 - Employee Portal

Tailscale IP: `100.70.163.86`
Runs: Employee Portal web (port 3000).

## Setup
1. Turn on Tailscale.
2. Run `START-DEVICE.bat` or `START-DEVICE.command`, or run:
   `docker compose up -d --build`
3. Open `http://localhost:3000`.
4. Log in with an Employee ID and PIN created on the Device 1 Admin dashboard.

## Verify
- `docker compose ps` shows web running.
- `curl http://localhost:3000` returns the portal page.
- `curl http://100.118.239.37:8000/api/v1/health` returns `ok:true`.
- `docker compose logs -f` shows access logs.
- `docker compose down` stops this device.

## Notes
- API calls go through Device 2 Kong at `http://100.118.239.37:8000` (`web/config.js`).
- All attendance and payroll data is stored by Device 1. This device is only the frontend.
- Payroll shown is a DEMO PAYROLL ESTIMATE, not an actual disbursement.
