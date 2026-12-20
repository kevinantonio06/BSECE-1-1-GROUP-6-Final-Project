# CMPE Demo Launcher (macOS) - Device 3 Cashier POS

One double-click brings up Tailscale, Docker Desktop, the POS container and the
browser on Carlo's MacBook. This is the macOS counterpart of
`launchers\device3-pos-build4\Launcher.exe` on Windows.

Built for macOS default `/bin/bash` 3.2. No Homebrew, Python or extra packages
needed. Uses only tools that ship with macOS: `curl`, `perl`, `nc`, `lsof`,
`open`, `find`.

## Folder layout

The launcher lives **outside** the device folder, so re-extracting an updated
`device3-pos-build4.zip` cannot delete it.

```
CMPE\
  launcher\
    START-DEVICE-POS.command   <- double-click this
    target.txt                 <- names the device folder beside it
    README.md
    launcher-log.txt           <- created after each run
  device3-pos-build4\                 <- extracted device3-pos-build4.zip
    docker-compose.yml
    nginx.conf
    web\
```

`target.txt` holds one line: `device3-pos-build4`. The launcher looks beside the
launcher folder first (`../device3-pos-build4`), then `~/Downloads`, `~/Desktop`,
`~/Documents`, and 4 levels down. If `target.txt` names a folder and a
different folder is found, the launcher stops instead of running the wrong
device.

## First run on macOS

If you received the folder inside a ZIP or download:

1. Unzip it so `launcher` and `device3-pos-build4` sit side by side.
2. If double-clicking says the file cannot be opened, or it opens in TextEdit:
   - Open **Terminal**, type `chmod +x ` (with a trailing space), drag
     `START-DEVICE-POS.command` into the window, press Enter.
   - Or remove the download quarantine flag for the whole folder:
     `xattr -dr com.apple.quarantine /path/to/launcher`
3. Double-click `START-DEVICE-POS.command`. A Terminal window opens and the
   launcher runs.
4. If macOS blocks it with *"cannot be opened because it is from an
   unidentified developer"*: Control-click (or right-click) the file, choose
   **Open**, then **Open** again. Or allow it in **System Settings > Privacy &
   Security > Open Anyway**.

macOS may ask for permission the first time Terminal reads `~/Desktop`,
`~/Documents` or `~/Downloads`. That only happens when the launcher has to
search for the device folder. Allow it once, or place the launcher beside
`device3-pos-build4` so no search is needed.

The Terminal window stays open at the end ("Press Enter to close") so you can
read the result. The full log is also saved to `launcher-log.txt` next to the
script.

## What it does

| # | Step | On failure |
|---|---|---|
| 1 | Finds the device folder from `target.txt`, refuses a mismatch | stops with E1-01 |
| 2 | Checks Tailscale CLI, opens the Tailscale app if not connected, waits up to 45 s | warns E2-01/02/03, continues |
| 3 | Finds Docker CLI, starts Docker.app if the engine is down, waits up to 90 s, checks Compose v2 | fails E3-01/03/04 |
| 4 | Checks port 3000. If our own stale container holds it, runs `docker compose down` for this project only. If a different program or container holds it, reports it and does **not** stop it | fails E4-01. Then runs `docker compose up -d --build` |
| 5 | Confirms `http://localhost:3000` returns HTTP 200 and the page title is `Freddy Fazbear's Pizzeria - Cashier POS` | fails E5-01/E5-02 |
| 6 | Reads `KONG_IP` / `API_BASE` from `web/config.js`, pings `/api/v1/health`. Warns if `config.js` still names an old Kong IP | warns E6-01/02/03/04 |
| 7 | Opens the folder in VS Code only if `--vscode` is passed | warns E7-01 only if asked |
| 8 | Opens `http://localhost:3000` in the default browser | warns |

Every step prints `OK`, `WARN` or `FAIL`. The bottom summary is one of:
`READY` (exit 0), `READY WITH WARNINGS` (exit 1), `NOT READY` (exit 2).

Nothing about the device folder is hardcoded: the port comes from
`docker-compose.yml` `ports:`, the served folder from `volumes:` (preferring
the nginx service), the expected title from `index.html`, and the API base from
`config.js`. A patched device package keeps working without editing the
launcher.

## Options

```
./START-DEVICE-POS.command --port 3001       check/open port 3001 instead of the compose port
./START-DEVICE-POS.command --no-browser      skip opening the browser
./START-DEVICE-POS.command --vscode          open the folder in VS Code too
./START-DEVICE-POS.command --docker-wait 120 wait longer for Docker
LAUNCHER_NO_PAUSE=1 ./START-DEVICE-POS.command
```

`--port` only changes which port the launcher checks and opens. Docker Compose
still binds the published port from `docker-compose.yml` (3000), so use
`--port` only when the container is already running on another port.

## Important: check `web/config.js` on Carlo's laptop

Current Kong is Device 2 at `100.118.239.37:8000`. Carlo's laptop was still
serving the old `100.124.158.98` config when last checked. The launcher warns
`E6-04` if `web/config.js` names a different Kong IP.

Fix: replace `device3-pos-build4/web/config.js` with the copy from
`config-updates/device3-pos-build4/web/config.js` (or from the fresh
`device3-pos-build4.zip`), then reload the page with Cmd+Shift+R. Nginx serves `web/`
bind-mounted, so no rebuild is needed.

## Error codes

Failures (exit code 2):

| Code | Meaning | What to do |
|---|---|---|
| E1-01 | Device folder not found, or target.txt mismatch | Put `device3-pos-build4` beside the launcher folder. Keep `target.txt` saying `device3-pos-build4` |
| E3-01 | Docker CLI not found | Install or repair Docker Desktop for Mac |
| E3-03 | Docker engine did not start in time | Open Docker Desktop manually, read its error, rerun |
| E3-04 | Docker Compose v2 missing | Update Docker Desktop |
| E4-01 | Port 3000 is owned by another program or container. Nothing was stopped | Close that program and rerun, or change the published port in docker-compose.yml |
| E4-04 | `docker compose up` failed | Read the 3 lines printed above the error and the log |
| E5-01 | Nothing answers on the port after 20 s | Check `docker compose logs` in the device folder |
| E5-02 | Page title does not match the POS | Something else is on the port. Free the port and rerun |
| E7-01 | VS Code requested with `--vscode` but not found | Ignore, or install VS Code |

Warnings (exit code 1): E1-02, E2-01, E2-02, E2-03, E4-02 (port allocated,
our container recreated), E4-03 (compose up retried once with
`--force-recreate`), E6-01, E6-02, E6-03, E6-04.

## Differences from the Windows launcher

- No `.exe` wrapper. A `.command` file is the macOS equivalent: Finder opens
  it in Terminal on double-click.
- No Python fallback. If Docker Desktop cannot start, the launcher reports
  `NOT READY` instead of serving the page with `python -m http.server`. macOS
  does not ship Python 3 reliably, and the POS needs the nginx container.
- A port held by an unrelated program is a hard failure (E4-01). The Windows
  launcher moves to the next port. On macOS the conflict is reported and
  nothing is killed.
- VS Code is opt-in with `--vscode` instead of opened by default.
- `launcher-log.txt` is plain text next to the script, same idea as Windows.

## Not yet tested on real macOS

This launcher was written on Windows. It passed `bash -n` syntax checking and
a mocked end-to-end run (fake `tailscale`/`docker`/`open`, real `curl` against
a local server on a path with spaces):

- normal run with page title match: READY WITH WARNINGS, only the expected
  E6-03 warning because the mock PC cannot reach the tailnet
- port conflict with a different page: E4-01, exit 2, the other server was not
  stopped
- Docker engine down: E3-02 + E3-03, exit 2

Still to verify on Carlo's MacBook or any Mac:

1. Docker off -> launcher opens Docker, waits, then brings POS up.
2. Tailscale off -> clear warning, page still opens, server check warns.
3. Normal run -> POS title appears, `docker compose ps` shows web healthy,
   Kong `/api/v1/health` returns 200.
4. Port 3000 held by another container -> message shown, unrelated container
   not stopped.
5. Real login/order flow against Device 2 Kong and Device 1 API.
6. Folder paths with spaces (mocked on Windows, needs one real macOS run).
7. Gatekeeper and quarantine behaviour on a real Safari/Chrome download.

If something fails, send `launcher-log.txt` to Kevin.
