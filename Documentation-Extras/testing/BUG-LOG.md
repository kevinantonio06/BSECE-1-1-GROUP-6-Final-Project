# Bug Log

**System:** Freddy Fazbear's Pizzeria Restaurant Management System
**Group:** BSECE 1-1, Group 6, Presenter #1
**Document date:** 2026-12-20
**Sources:** Build notes, Device 1 Build 4.3 source and README, group leader confirmation on 2026-12-20

## 1. Status summary

| Metric | Value |
|---|---|
| Bugs observed during the final live demonstration | 0, confirmed by group leader |
| Bugs recorded during development | 5 |
| Fixed bugs | 5 |
| Open bugs | 0 |
| Known limitations, not bugs | 7, listed in section 4 |

The leader confirmed on 2026-12-20: all features shown in the demonstration worked and no bug was seen during the presentation. Evidence for Devices 1 to 5 was collected on 2026-12-21 to 2026-12-22. Device 6 log and screenshots were added on 2026-12-22; its log is partial because Docker was not running during the script run, while the screenshots show the portal interface.

## 2. Bug records

### BUG-001 Admin health chips showed a broken 500 page as ONLINE

| Field | Value |
|---|---|
| Date recorded | 2026-12-18 to 2026-12-19 |
| Component | Device 1 Admin dashboard health bar |
| Affected builds | Build 4 and Build 4.2 |
| Severity | High, misleading status |
| Symptom | Devices whose nginx returned an HTTP 500 error page still showed ONLINE on the Admin health bar |
| Cause | Browser probe used `fetch(..., { mode: 'no-cors' })`. An opaque response is treated as resolved by the browser, and the code accepted any resolved fetch as ONLINE without checking the HTTP status |
| Fix | Build 4.3 replaced the browser probes with a server-side endpoint `POST /api/v1/health/probe` on Device 1. It fetches each target and returns true only for HTTP status 200. Kong targets are forced to `/api/v1/health` |
| Affected files | Build 4.3 `api/server.js`, `web/index.html` |
| Verification | Endpoint test with targets `kiosk`, `kong`, `bad` port 59999, and `evil` example.com returned `{"kiosk":true,"kong":true,"bad":false,"evil":false}` |
| Status | Fixed in Build 4.3, confirmed working during live demonstration |

### BUG-002 Health chips flipped ONLINE and OFFLINE under mobile data

| Field | Value |
|---|---|
| Date recorded | 2026-12-18 to 2026-12-19 |
| Component | Device 1 Admin dashboard health bar |
| Affected builds | Build 4 early, Build 4.2 |
| Severity | Medium, unstable monitoring display |
| Symptom | Chips alternated ONLINE and OFFLINE when devices were connected through Tailscale DERP relays on mobile data with 0.7 to 2.1 second latency |
| Cause | Initial 3 second browser probe timeout was too short for relayed paths. Later build raised timeout to 8 seconds and added an overlap guard |
| Fix | Build 4.3 moved the probe to the Device 1 API server with a 6 second timeout per target and only accepts real HTTP 200 responses |
| Verification | Live demonstration ran on the final build with no health chip failure observed |
| Status | Fixed in Build 4.3 |

### BUG-003 Devices with old nginx config showed OFFLINE after Build 4.2

| Field | Value |
|---|---|
| Date recorded | 2026-12-19 |
| Component | Build 4.2 health probing across devices |
| Affected builds | Build 4.2 |
| Severity | High, false OFFLINE readings |
| Symptom | Devices that had not yet installed the Build 4.2 nginx config showed OFFLINE. On the leader Device 1 only Kong CE and ERPNext responded |
| Cause | Build 4.2 switched the browser probes to CORS mode and checked `r.ok === true`. The header `Access-Control-Allow-Origin: *` existed only in Build 4.2 nginx configs, so older devices blocked the browser read |
| Fix | Build 4.3 removed the browser CORS dependency for health by probing from the Device 1 API server. Only Device 1 needed new files, Devices 2 to 6 stayed on Build 4.2 |
| Verification | Documented test in Build 4.3 handoff. Final demonstration showed all chips ONLINE |
| Status | Fixed in Build 4.3 |

### BUG-004 Device 5 old container blocked port 3000

| Field | Value |
|---|---|
| Date recorded | 2026-12-19 12:48 from `elizalauncher-log.txt` |
| Component | Device 5 deployment |
| Affected builds | Upgrade from older Device 5 package to Build 4.2 |
| Severity | High, Device 5 Monitor could not start |
| Symptom | Launcher log showed an old container `device5-monitor-web-1` in state Up unhealthy holding `0.0.0.0:3000`. The new container `device5-monitor-build4-web-1` stayed in Created state and could not bind port 3000. Launcher reported E4-02, E4-04, E4-05, then E5-01 |
| Cause | `docker compose down` in the new folder only removes containers of its own compose project. The old package had a different project name and kept owning port 3000 |
| Fix | Remove the old container `docker rm -f device5-monitor-web-1`, delete the old `device5-monitor` folder so it cannot restart, then run `docker compose up -d --force-recreate` in the Build 4.2 folder. Upgrade procedure documented in the deployment guide |
| Verification | Leader confirmed final live demonstration had no bugs. Device 5 displayed the Monitor during the demonstration |
| Status | Fixed |

### BUG-005 Device 3 `web/config.js` still named the old Kong address

| Field | Value |
|---|---|
| Date recorded | 2026-12-19 |
| Component | Device 3 POS frontend configuration |
| Affected builds | Device 3 package before Build 4.2 refresh |
| Severity | Medium, POS could not reach the API |
| Symptom | Carlo's laptop was still serving `KONG_IP = '100.124.158.98'`, a stale address from before the tailnet rejoin. The macOS launcher warns E6-04 when the configured Kong IP differs from 100.118.239.37 |
| Cause | Old `web/config.js` remained on the machine while Kong moved to Device 2 at 100.118.239.37 |
| Fix | Replace `device3-pos-build4/web/config.js` with the current copy containing `KONG_IP = '100.118.239.37'` and hard refresh with Cmd+Shift+R. nginx bind-mounts `web`, so no rebuild is needed |
| Verification | Official Device 3 Build 4.2 package contains the correct `100.118.239.37` value. POS worked in the live demonstration |
| Status | Fixed |

## 3. Build differences related to fixes

| Build | Devices | Change |
|---|---|---|
| Build 4 | All six | Base six-device packages with launchers |
| Build 4.2 | Devices 2 to 6 plus Device 1 base | CORS headers on nginx, 8 second probes with overlap guard, Device 5 monitor styling fix, menu images compressed, new logo |
| Build 4.3 | Device 1 only | Server-side `POST /api/v1/health/probe`, Admin health bar uses it, removes dependency on other devices' CORS configs |

## 4. Known limitations, not defects

| Item | Note |
|---|---|
| No TLS between devices | API and frontends use plain HTTP on the private tailnet |
| No login on Admin, Kiosk, POS, KDS, Monitor | Access control relies on tailnet membership. Only the Employee Portal has ID and PIN sign in |
| Single JSON file storage | Suitable for project scale. Not a multi-writer database |
| No physical receipt printer | Receipt and thermal print layout verified through the browser print dialog. No hardware printer attached during the demonstration |
| Browser audio gesture requirement | KDS chime and Monitor announcements need one click inside the page before audio can play |
| One device package per laptop on port 3000 | Two packages from different builds cannot share a laptop at the same time |
| ERPNext HRMS optional | Employee and Checkin sync needs the HRMS app. Failures never block local attendance |
| ERPNext stock sync failed during recapture | At the 2026-12-22 capture, 5 stock jobs were queued and ERPNext rejected Stock Entry requests with 417 ValidationError for missing Valuation Rate. Manual stock posting needs valid valuation rates. The 2026-12-19 live demo synced per leader |
| macOS launcher verification | Launcher passed syntax and mocked tests. Source handoff noted a real-device run still pending at that time |

## 5. Documentation defects corrected in this package

| Item | Old text | Corrected text |
|---|---|---|
| Storage label | Device 1 README title and older project notes say SQLite | Data is stored in one JSON file `api-data/db.json`. No SQL database and no SQLite driver exist |
| Leader prompt IP table | Listed stale Device 2 to 6 addresses | Replaced with live Tailscale addresses in the README, network doc, and all device descriptions |
| Tailnet suffix | Handoff says `tail1fb130.ts.net` | Live MagicDNS suffix is `tailab96a8.ts.net` |
| Device 3 launcher README | Mentions old Kong IP `100.124.158.98` as an example warning | Current `config.js` uses `100.118.239.37`. Noted for awareness, source README left unmodified |
