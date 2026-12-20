# Evidence Folder

This folder holds the captured proof of deployment on a separate machine.

**Status as of 2026-12-20:** empty. Capture session scheduled for 2026-12-21. The checklist is in `..\PROOF-OF-DEPLOYMENT.md`.

## Expected files

| File | Claim |
|---|---|
| PD-01-client-hostname-ip.png | Client hostname and local IP |
| PD-02-client-tailscale.png | Client Tailscale address and peer list |
| PD-03-client-systeminfo.png | Client OS and system information |
| PD-04-backend-hostname-ip.png | Backend host is a different machine |
| PD-05-backend-tailscale.png | Backend host Tailscale address and peer list |
| PD-06-device1-compose-ps.png | Device 1 containers healthy |
| PD-07-device2-compose-ps.png | Device 2 Kong and web healthy |
| PD-08-device3-6-compose-ps.png | Devices 3 to 6 containers healthy |
| PD-09-device1-processes.png | API runs as its own Node.js process |
| PD-10-kong-routes.png | Kong service and route configuration |
| PD-11-kong-logs.png | Gateway access logs during an order |
| PD-12-api-logs.png | API logs during an order |
| PD-13-client-gateway-health.png | Client reaches Kong over Tailscale |
| PD-14-client-backend-health.png | Client reaches Device 1 API over Tailscale |
| PD-15-db-json.png | Data stored only on Device 1 |
| PD-16-kds-on-device4.png | KDS runs on Device 4 |
| PD-17-pos-on-device3.png | POS runs on Device 3 |
| PD-18-monitor-on-device5.png | Monitor runs on Device 5 |
| PD-19-admin-health-bar.png | All node chips ONLINE |
| PD-20-portal-on-device6.png | Employee Portal runs on Device 6 |
| PD-21-compose-services.png | Each device is its own Compose project |
| PD-22-docker-ps.png | Distinct containers and published ports |
| PD-23-tailscale-six-nodes.png | Six separate hosts on the tailnet |
| PD-24-admin-from-client.png | Admin page opened from a remote client |

## Rules

- Capture real screens and real command output only.
- Blur or omit API keys, secrets, tokens, and `.env` contents.
- Keep the suggested file names so this index stays valid.
- After capture, update the Status column in `..\PROOF-OF-DEPLOYMENT.md` from PENDING to CAPTURED for each file present.
