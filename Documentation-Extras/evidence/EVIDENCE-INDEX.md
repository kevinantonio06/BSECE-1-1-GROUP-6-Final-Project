# Evidence Index

**System:** Freddy Fazbear's Pizzeria Restaurant Management System
**Group:** BSECE 1-1, Group 6, Presenter #1
**Document date:** 2026-12-22
**Status:** Optional extended checklist. Actual captured evidence for all six devices is stored in `..\..\07-Proof-of-Deployment\evidence\`. Device 6 log is partial; see that README.

## 1. Status after the 2026-12-21 recapture

The simplified recapture produced real artifacts for Devices 1 to 5, and Device 6 was captured separately on 2026-12-22. They are stored in the Classroom submission evidence folder: `..\..\07-Proof-of-Deployment\evidence\README.md`. The Device 6 log is partial because Docker was not running during that script run, but its screenshots show the portal working. This extras index remains the expanded checklist for optional screenshots.

## 1.1 Captured project photos

Three supplementary project history images were added on 2026-12-22.

| File | What it shows |
|---|---|
| `early-builds/early-build-snapshot.png` | Early build snapshot. A photo of a monitor showing the first single-page menu prototype with placeholder layout and prices, before the six-device system |
| `final-demonstration/presentation-day.png` | Presentation day. Group members gathered around laptops during the live demonstration |
| `final-demonstration/after-presentation.png` | After the presentation. Group photo with the six laptops open to the system interfaces and the instructor |

## 2. Folder categories

| Folder | Purpose |
|---|---|
| `early-builds/` | Early build snapshots and prototype screenshots. Currently holds the first single-page prototype photo |
| `system-functionality/` | Screenshots of each interface and its features, S01 to S20 in the System Manual |
| `deployment/` | Container status, logs, launcher output, and compose files proving deployment |
| `network-connectivity/` | Tailscale status, hostnames, IP addresses, system information |
| `final-demonstration/` | Evidence captured during the live or recaptured end-to-end demonstration |

## 3. System functionality checklist

Source list: `..\..\04-System-Manual\SYSTEM-MANUAL.md` section 7.

| ID | Screenshot | Folder | Status |
|---|---|---|---|
| S01 | Admin dashboard with node health chips ONLINE | system-functionality or final-demonstration | NEEDED |
| S02 | Admin Daily Sales Z-Read with paid orders | system-functionality | NEEDED |
| S03 | Admin Menu availability and Inventory panels | system-functionality | NEEDED |
| S04 | Admin Employees Directory | system-functionality | NEEDED |
| S05 | Kiosk welcome screen | system-functionality | NEEDED |
| S06 | Kiosk Dine In party size screen | system-functionality | NEEDED |
| S07 | Kiosk menu and customization panel | system-functionality | NEEDED |
| S08 | Kiosk order confirmation | system-functionality | NEEDED |
| S09 | Kiosk Take Out flow | system-functionality | NEEDED |
| S10 | POS with active order and totals | system-functionality | NEEDED |
| S11 | POS Kiosk orders lobby | system-functionality | NEEDED |
| S12 | POS Cash payment dialog | system-functionality | NEEDED |
| S13 | POS Payment received and receipt layout | system-functionality | NEEDED |
| S14 | POS Void order confirmation | system-functionality | NEEDED |
| S15 | KDS preparing tickets with Rush and Delayed tags | system-functionality | NEEDED |
| S16 | KDS Ready for Pickup footer and Prep stock | system-functionality | NEEDED |
| S17 | Monitor PREPARING and READY FOR PICKUP columns | system-functionality | NEEDED |
| S18 | Employee Portal sign in | system-functionality | NEEDED |
| S19 | Employee Portal clocked in with attendance log | system-functionality | NEEDED |
| S20 | Employee Portal payslip preview | system-functionality | NEEDED |

## 4. Deployment and network checklist

Source list: `07-Proof-of-Deployment/PROOF-OF-DEPLOYMENT.md` section 4.

| ID | Capture | Folder | Status |
|---|---|---|---|
| PD-01 | Client hostname and IP | network-connectivity | NEEDED |
| PD-02 | Client Tailscale status | network-connectivity | NEEDED |
| PD-03 | Client system information | network-connectivity | NEEDED |
| PD-04 | Device 1 hostname and IP | network-connectivity | NEEDED |
| PD-05 | Device 1 Tailscale status | network-connectivity | NEEDED |
| PD-06 | Device 1 docker compose ps | deployment | NEEDED |
| PD-07 | Device 2 docker compose ps | deployment | NEEDED |
| PD-08 | Devices 3 to 6 docker compose ps | deployment | NEEDED |
| PD-09 | Device 1 container processes | deployment | NEEDED |
| PD-10 | Kong routes and services | deployment | NEEDED |
| PD-11 | Kong access logs during an order | deployment | NEEDED |
| PD-12 | Device 1 API logs during an order | deployment | NEEDED |
| PD-13 | Client gateway health check | network-connectivity | NEEDED |
| PD-14 | Client direct backend health check | network-connectivity | NEEDED |
| PD-15 | db.json on Device 1 | deployment | NEEDED |
| PD-16 | KDS running on Device 4 | final-demonstration | NEEDED |
| PD-17 | POS running on Device 3 | final-demonstration | NEEDED |
| PD-18 | Monitor running on Device 5 | final-demonstration | NEEDED |
| PD-19 | Admin health bar all ONLINE | final-demonstration | NEEDED |
| PD-20 | Portal running on Device 6 | final-demonstration | NEEDED |
| PD-21 | Compose services per device | deployment | NEEDED |
| PD-22 | docker ps container list | deployment | NEEDED |
| PD-23 | Tailscale six nodes | network-connectivity | NEEDED |
| PD-24 | Admin opened from a client machine | final-demonstration | NEEDED |

## 5. Project history checklist

| Item | Source | Status |
|---|---|---|
| Additional early build or progress screenshots | Group members, Kevin to gather | Optional |
| Early prototype screenshot | Group members | CAPTURED: `early-builds/early-build-snapshot.png` |
| Build 4.2 and 4.3 packaging milestones | Build history, if any captures exist | NEEDED |
| Presentation slide deck or demo script, if any | Group members | NEEDED |

## 6. Rules for adding evidence

1. Capture real screens and real console output only.
2. Blur or omit API keys, secrets, tokens, and `.env` contents.
3. Name files with the ID and short slug, for example `S08-kiosk-order-confirmation.png`.
4. Add one line per file in this index under the matching table with status CAPTURED and the claim it supports.
5. Actual captured evidence for all six devices is stored in `..\..\07-Proof-of-Deployment\evidence\` with `Device#-description.png` names. Use that folder and its README for the actual captured evidence. This extras checklist remains optional.
