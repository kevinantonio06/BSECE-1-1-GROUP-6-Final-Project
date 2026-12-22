# Documentation Extras

Supplementary documentation requested by the group leader in the MASTER PROMPT. These files are kept separate from the eight Google Classroom submission items.

**System:** Freddy Fazbear's Pizzeria Restaurant Management System
**Group:** BSECE 1-1, Group 6, Presenter #1
**Document date:** 2026-12-20

## 1. Contents

| File | Leader prompt section | Purpose |
|---|---|---|
| `README.md` | A, final report | Coverage map and reading guide |
| `COMPONENT-READMES.md` | B | Consolidated corrected component documentation for all six devices |
| `NETWORK-DOCUMENTATION.md` | E | Tailscale network, addresses, ports, Kong routing, troubleshooting |
| `testing/BUG-LOG.md` | I | Known bugs, symptoms, causes, fixes, status, limitations |
| `testing/TEST-CASES.md` | I | 42 test cases with expected, actual, and status |
| `testing/ACCEPTANCE-TEST.md` | I and section 4 | Formal acceptance checklist in restaurant workflow order |
| `evidence/EVIDENCE-INDEX.md` | section 3 | Supplementary photos and project history index |
| `evidence/` | section 3 | Supplementary photos: early build and final demonstration |

## 2. Coverage map of the leader MASTER PROMPT

| Prompt section | Deliverable | Location |
|---|---|---|
| A | Main README | `..\README.md` |
| B | Six component READMEs | Original per-device `README.md` inside each package in `01-Source-Code`, plus corrected consolidated notes in `COMPONENT-READMES.md` |
| C | API Dictionary | `..\02-API-Dictionary\API-DICTIONARY.md` |
| D | System architecture and diagram | `..\03-System-Architecture\` |
| E | Network documentation | `NETWORK-DOCUMENTATION.md` |
| F | Database documentation and JSON schema with relationships | `..\05-Database-Scripts\README.md` and `schema\db.schema.json` |
| G | System manual | `..\04-System-Manual\SYSTEM-MANUAL.md` |
| H | Deployment guide | `..\06-Deployment-Instructions\DEPLOYMENT-GUIDE.md` |
| I | Testing documentation | `testing\BUG-LOG.md`, `testing\TEST-CASES.md`, `testing\ACCEPTANCE-TEST.md` |
| J | Members and responsibilities | `..\08-Members-and-Responsibilities\MEMBERS-AND-RESPONSIBILITIES.md` |
| 3 | Evidence folders and index | `evidence\EVIDENCE-INDEX.md` and its subfolders |
| 4 | Final acceptance test | `testing\ACCEPTANCE-TEST.md` |
| 7 | Verification report | Listed in this README, section 3 |

## 3. Final verification report

### 3.1 Files created

Submission folder `BSECE 1-1 - GROUP #6 - PRESENTER #1\`:

- `README.md`
- `01-Source-Code\` with Device1-ERPNext-Admin-Build4.3, Device2-Kong-Kiosk-Build4.2, Device3-POS-Build4.2, Device4-KDS-Build4.2, Device5-Monitor-Build4.2, Device6-Employee-Portal-Build4.2, each with its launcher folder. Real `.env` and `launcher-log.txt` excluded
- `02-API-Dictionary\API-DICTIONARY.md`
- `03-System-Architecture\SYSTEM-ARCHITECTURE.md`, `architecture.mmd`, `architecture.png`, `make_architecture_png.py`
- `04-System-Manual\SYSTEM-MANUAL.md`
- `05-Database-Scripts\README.md`, `schema\db.schema.json`, `seed\` three files, `init-reset.ps1`
- `06-Deployment-Instructions\DEPLOYMENT-GUIDE.md`
- `07-Proof-of-Deployment\PROOF-OF-DEPLOYMENT.md`, `evidence\README.md`
- `08-Members-and-Responsibilities\MEMBERS-AND-RESPONSIBILITIES.md`

Extras folder `Documentation-Extras\`:

- `README.md`
- `COMPONENT-READMES.md`
- `NETWORK-DOCUMENTATION.md`
- `testing\BUG-LOG.md`, `testing\TEST-CASES.md`, `testing\ACCEPTANCE-TEST.md`
- `evidence\EVIDENCE-INDEX.md` and category folders

### 3.2 Documentation completed

- README, architecture, API dictionary, system manual, database documentation, deployment guide, members table
- Network documentation, component notes, bug log, test cases, acceptance test, evidence index
- No application source was modified. The copy in `01-Source-Code` matches the official builds except for the removed `.env` and launcher log

### 3.3 Missing information requiring group input

| Item | Owner | Status |
|---|---|---|
| Database scripts format | Confirmed through group leader: JSON Schema, seed files, and reset script accepted. No SQL required | Resolved |
| Screenshot evidence from the recapture session | Group | Captured for all six devices. Device 6 log is partial, see evidence README |
| Additional early build or progress screenshots | Kevin and group | Captured: early build phone screenshot, presentation-day and after-presentation photos added 2026-12-22 |
| Final submission method | Group leader and Presenter #1 | GitHub repository link, zip kept as backup. Submission pending |

### 3.4 Evidence capture status

Captured evidence for all six devices is stored in `..\07-Proof-of-Deployment\evidence\`. Device 6 log is partial (Docker was not running at capture), while its four screenshots show the Employee Portal. No required evidence items remain outstanding.

### 3.5 Tests that remain unverified by independent evidence

- All PASS results rely on group leader attestation from the live demonstration. Evidence for all six devices is stored in the evidence folder. The Device 6 log is partial; one screenshot shows localhost:3000 and the other three are page captures.
- Nine negative and secondary paths are marked NOT TESTED in `TEST-CASES.md`, and six summarized acceptance checks are listed in `ACCEPTANCE-TEST.md`.
- Physical printer output was not tested because no hardware printer was attached. Receipt and thermal print layouts were verified through the browser print popup.

### 3.6 Verification checks performed

| Check | Result |
|---|---|
| Every documented endpoint exists in Device 1 Build 4.3 `api/server.js` | Passed. 26 operations documented |
| Build 4.3 `POST /health/probe` included | Passed |
| Ports match all six Compose files | Passed |
| Tailscale addresses match live `tailscale status --json` | Passed. Stale addresses removed |
| Component README claims checked against source | Corrected. Device 1 README title updated to JSON API, matching the JSON store |
| Secret scan of submission folder for `.env` and launcher logs | Passed. No `.env`, no launcher-log.txt |
| Architecture diagram matches Compose services and routes | Passed |
