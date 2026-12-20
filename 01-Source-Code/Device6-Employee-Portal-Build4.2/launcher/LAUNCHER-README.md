# CMPE Demo Launcher

One double-click brings up Tailscale, Docker, the web container, VS Code and the
browser for one device.

## Folder layout

The launcher lives **outside** the device folder, so re-extracting an updated
`deviceN-*.zip` cannot delete it.

```
1 Kevin\
  launcher\
    Launcher.exe          <- double-click this
    launcher.ps1          <- the logic (must stay next to the exe)
    launch.cmd            <- fallback if the exe is blocked
    target.txt            <- names the device folder below
    build\                <- only needed when rebuilding
  device6-employee-portal-build4\          <- replaced freely by patches
    docker-compose.yml
    web\
    README.md
```

`target.txt` holds one line, the device folder name:

```
device6-employee-portal-build4
```

An absolute path also works. If `target.txt` is missing the launcher still
finds the device by searching for `docker-compose.yml`, four levels down and
three up.

## Run it

Double-click **`Launcher.exe`**.

If SmartScreen blocks the exe on someone's PC:

```
launch.cmd
```

Or directly:

```
powershell -NoProfile -ExecutionPolicy Bypass -File launcher.ps1
```

## What it does

| # | Step | On failure |
|---|---|---|
| 1 | Finds the device folder from `target.txt`, else by searching | stops, tells you what to fix |
| 2 | Checks Tailscale, launches it if disconnected, waits up to 45 s | warns, continues |
| 3 | Finds the Docker CLI, starts the engine if down, waits up to 90 s | warns, falls back to Python |
| 4 | Serves the site, checking the page on the port is really ours | serves on the next port if not |
| 5 | Confirms the local page answers | fails loudly |
| 6 | Reads `API_BASE` from `config.js` and pings `/api/v1/health` | warns, tells you if device 1 is offline |
| 7 | Opens VS Code on the device folder | warns |
| 8 | Opens the browser | warns |

Every step prints `OK`, `WARN` or `FAIL`. Read the summary at the bottom.

## Survives patches

Nothing about the device folder is hardcoded. Each run reads:

| Read from | Used for |
|---|---|
| `docker-compose.yml` `ports:` | the port to serve, verify and open |
| `docker-compose.yml` `volumes:` | which folder actually gets served |
| `<serve folder>\index.html` `<title>` | fingerprint, so a stranger on the port is never mistaken for us |
| `<serve folder>\config.js` `API_BASE` | the server address to ping |

So a patch that renames `web\`, changes the port from 3000 to something else,
or rewrites the page title keeps working with no edit here.

## Options

```
-Port 3001              force a port instead of reading the compose file
-NoBrowser              skip step 8
-NoVSCode               skip step 7
-DockerWaitSeconds 120  wait longer for the engine
```

## Why it works on every PC

- Docker **CLI** is found through PATH, then the user install
  (`%LOCALAPPDATA%\Programs\DockerDesktop\...`), then the machine install
  (`C:\Program Files\Docker\Docker\...`).
- Docker **Desktop** is started only if the engine is not already running.
- Python is found in `Program Files\Python*` and `%LOCALAPPDATA%\Programs\Python`,
  and the Windows Store stub in `WindowsApps` is ignored because it serves nothing.
- If the Docker engine will not start, the page is served by Python instead.

## Rebuild the exe or change the icon

The exe only wraps `launcher.ps1`. Changing the script needs no rebuild.

```
powershell -File build\build-exe.ps1
```

Change the icon to any square image:

```
powershell -File build\use-icon.ps1 -Png "C:\path\to\my-icon.png"
```

The conversion needs `uv` or Python with Pillow, on the machine doing the build
only.

## Known issue it cannot fix

If Docker Desktop says *"unable to start"*, the engine itself is broken. Usual
cause: WSL2 needs `wsl --update`, or virtualization is off in BIOS. The launcher
falls back to Python and the page still serves, but Docker needs a manual fix.

## Error codes

Every warning and failure has a code. When the summary says NOT READY, send
`launcher-log.txt` (written next to the exe) to Kevin.

### Failures (exit code 2)

| Code | Meaning | What to do |
|---|---|---|
| E1-01 | Device folder not found | Make sure `target.txt` names your device folder and it sits next to `launcher` |
| E4-05 | No Docker engine and no Python | Install Docker Desktop or Python |
| E5-01 | Nothing answers on the port | Read the log, usually the container failed to start |

### Warnings (exit code 1)

| Code | Meaning |
|---|---|
| E1-02 | Could not find the served folder |
| E2-01 | Tailscale not found |
| E2-02 | Tailscale is logged out |
| E2-03 | Tailscale did not connect in 45 s |
| E3-01 | Docker CLI not found, using Python instead |
| E3-02 | Docker Desktop not found |
| E3-03 | Docker engine did not start, using Python instead |
| E4-01 | The port is serving a different page, moved to the next port |
| E4-02 | Port was already allocated, container recreated |
| E4-03 | compose up failed, retried once with --force-recreate |
| E4-04 | compose failed, fell back to Python |
| E6-01 | Could not read API_BASE from config.js |
| E6-02 | Device 1 host answers but the API does not |
| E6-03 | Cannot reach device 1 at all |
| E7-01 | VS Code not found |

Exit code 0 means ready, 1 means ready with warnings, 2 means not ready.

## If Windows or antivirus blocks the launcher

`Launcher.exe` is an unsigned console wrapper built with the compiler that ships
with Windows. Some machines flag unsigned programs like this. Pick whichever
matches what you see.

### "Windows protected your PC" (SmartScreen)

That is a reputation prompt, not a virus. Any unsigned program downloaded from the
internet gets it. Click **More info**, then **Run anyway**.

To stop it appearing again: right-click `Launcher.exe` > **Properties** >
tick **Unblock** > OK. In PowerShell the same thing is:

```
Unblock-File .\Launcher.exe
```

### Antivirus reports a threat

That is a false positive. The exe only runs `launcher.ps1`, and its full source is
in `build\Launcher.cs`. Three ways past it, easiest first:

1. Use **`launch.cmd`** instead of the exe. Same result, it just runs the script
   without the wrapper.
2. Add an exclusion: **Windows Security** > Virus & threat protection >
   Manage settings > Exclusions > Add an exclusion > Folder, pick the `launcher`
   folder.
3. If you want to report it as a false positive: Microsoft's portal at
   <https://www.microsoft.com/en-us/wdsi/filesubmission>.

What the exe is not: it does not download anything, does not hide itself, and
`build\Launcher.cs` is the whole program, about 60 lines. Reading it is the
honest way to check.
