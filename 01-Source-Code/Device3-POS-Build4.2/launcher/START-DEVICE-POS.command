#!/bin/bash
# CMPE Demonstration Launcher (macOS, Build 4) - Device 3 Cashier POS
# One double-click brings up Tailscale, Docker, the POS container and the browser.
# Works with the macOS default /bin/bash 3.2. No Homebrew needed.

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
STARTED_AT=$(date +%s)

# ---------------------------------------------------------------- options

PORT=0
NO_BROWSER=0
OPEN_VSCODE=0
DOCKER_WAIT_SECONDS=90
EXPECTED_KONG_IP="100.118.239.37"

usage() {
  cat <<'EOF'
CMPE Demo Launcher (macOS) - Device 3 Cashier POS

Usage: ./START-DEVICE-POS.command [options]

Options:
  --port N              force a port instead of reading docker-compose.yml
  --no-browser          skip opening the browser
  --vscode              also open the device folder in VS Code
  --docker-wait N       seconds to wait for the Docker engine (default 90)
  --help                show this help

Environment:
  LAUNCHER_NO_PAUSE=1   do not wait for Enter at the end

Exit codes: 0 READY, 1 READY WITH WARNINGS, 2 NOT READY
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --port) [ -n "$2" ] && PORT="$2"; shift 2 ;;
    --port=*) PORT="${1#*=}"; shift ;;
    --no-browser) NO_BROWSER=1; shift ;;
    --vscode) OPEN_VSCODE=1; shift ;;
    --docker-wait) [ -n "$2" ] && DOCKER_WAIT_SECONDS="$2"; shift 2 ;;
    --docker-wait=*) DOCKER_WAIT_SECONDS="${1#*=}"; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1"; usage; exit 2 ;;
  esac
done

case "$PORT" in ''|*[!0-9]*) echo "--port must be a number"; exit 2 ;; esac
case "$DOCKER_WAIT_SECONDS" in ''|*[!0-9]*) echo "--docker-wait must be a number"; exit 2 ;; esac

# ---------------------------------------------------------------- output

if [ -t 1 ]; then
  C_RESET=$'\033[0m'; C_CYAN=$'\033[36m'; C_DCYAN=$'\033[36m'
  C_GREEN=$'\033[32m'; C_YELLOW=$'\033[33m'; C_RED=$'\033[31m'; C_GRAY=$'\033[90m'; C_WHITE=$'\033[97m'
else
  C_RESET=""; C_CYAN=""; C_DCYAN=""; C_GREEN=""; C_YELLOW=""; C_RED=""; C_GRAY=""; C_WHITE=""
fi

LOG_LINES=()
WARNINGS=()
FAILURES=()

add_log() { LOG_LINES+=("$1"); }
step()    { printf '\n  %s%s%s\n' "$C_WHITE" "$1" "$C_RESET"; add_log ""; add_log "== $1"; }
ok()      { printf '    %s[ OK ]%s  %s\n' "$C_GREEN" "$C_RESET" "$1"; add_log "OK    $1"; }
info()    { printf '            %s%s%s\n' "$C_GRAY" "$1" "$C_RESET"; add_log "      $1"; }
warn()    {
  local m="$1" code="${2:-}"
  local tag="[WARN]"; [ -n "$code" ] && tag="[WARN $code]"
  printf '    %s%s%s  %s\n' "$C_YELLOW" "$tag" "$C_RESET" "$m"
  if [ -n "$code" ]; then WARNINGS+=("$code  $m"); add_log "$tag $m"; else WARNINGS+=("$m"); add_log "$tag $m"; fi
}
bad()     {
  local m="$1" code="${2:-}"
  local tag="[FAIL]"; [ -n "$code" ] && tag="[FAIL $code]"
  printf '    %s%s%s  %s\n' "$C_RED" "$tag" "$C_RESET" "$m"
  if [ -n "$code" ]; then FAILURES+=("$code  $m"); add_log "$tag $m"; else FAILURES+=("$m"); add_log "$tag $m"; fi
}
header() {
  [ -t 1 ] && printf '\033[2J\033[H'
  printf '\n  %s============================================================%s\n' "$C_DCYAN" "$C_RESET"
  printf '    %sCMPE Demonstration Launcher%s\n' "$C_CYAN" "$C_RESET"
  printf '    %sDevice: %s%s\n' "$C_GRAY" "$1" "$C_RESET"
  printf '  %s============================================================%s\n' "$C_DCYAN" "$C_RESET"
}

# ---------------------------------------------------------------- helpers

trim() {
  local s="$1"
  s="${s#"${s%%[![:space:]]*}"}"
  s="${s%"${s##*[![:space:]]}"}"
  printf '%s' "$s"
}

find_tool() {
  local name="$1"; shift
  if [ -n "$name" ] && command -v "$name" >/dev/null 2>&1; then
    command -v "$name"
    return 0
  fi
  local c
  for c in "$@"; do
    if [ -n "$c" ] && [ -x "$c" ]; then
      printf '%s\n' "$c"
      return 0
    fi
  done
  return 1
}

http_code() {
  curl -s -o /dev/null -w '%{http_code}' -m "${2:-5}" "$1" 2>/dev/null
}

get_title() {
  local body
  body=$(curl -sS -m "${2:-6}" "$1" 2>/dev/null) || return 1
  printf '%s' "$body" | tr '\r\n' '  ' | perl -ne 'if (/<title[^>]*>(.*?)<\/title>/is) { my $t=$1; $t =~ s/^\s+//; $t =~ s/\s+$//; print $t }' 2>/dev/null
  return 0
}

get_local_title() {
  [ -f "$1" ] || return 1
  perl -0777 -ne 'if (/<title[^>]*>(.*?)<\/title>/is) { my $t=$1; $t =~ s/^\s+//; $t =~ s/\s+$//; print $t }' "$1" 2>/dev/null
  return 0
}

title_key() {
  printf '%s' "$1" | LC_ALL=C tr -cd 'A-Za-z0-9' | LC_ALL=C tr 'A-Z' 'a-z' | cut -c1-40
}

compose_file_in() {
  local d="$1" n
  for n in docker-compose.yml docker-compose.yaml compose.yml compose.yaml; do
    if [ -f "$d/$n" ]; then printf '%s\n' "$d/$n"; return 0; fi
  done
  return 1
}

resolve_compose_dir() {
  local d="$1" max="${2:-3}" hit
  [ -n "$d" ] && [ -d "$d" ] || return 1
  if compose_file_in "$d" >/dev/null; then (cd "$d" && pwd); return 0; fi
  hit=$(find "$d" -maxdepth "$max" -type f \( -name docker-compose.yml -o -name docker-compose.yaml -o -name compose.yml -o -name compose.yaml \) -print -quit 2>/dev/null)
  if [ -n "$hit" ]; then (cd "$(dirname "$hit")" && pwd); return 0; fi
  return 1
}

compose_scope() {
  # Prefer the nginx service block, so multi-service compose files work.
  local file="$1" block
  block=$(awk '
    function flush() {
      if (cur != "" && block ~ /image:[[:space:]]*[^[:space:]]*nginx/) { printf "%s", block; found=1; return 1 }
      return 0
    }
    /^services:[[:space:]]*$/ { in_svc=1; next }
    in_svc && /^[^[:space:]#]/ { if (flush()) exit; in_svc=0; next }
    in_svc && /^  [A-Za-z0-9_.-]+:[[:space:]]*$/ {
      if (flush()) exit
      cur=$1; block=$0 "\n"; next
    }
    in_svc && cur != "" { block = block $0 "\n" }
    END { if (!found) flush() }
  ' "$file" 2>/dev/null)
  if [ -n "$block" ]; then printf '%s\n' "$block"; else cat "$file"; fi
}

parse_port() {
  local file="$1"
  compose_scope "$file" | grep -E '^[[:space:]]*-[[:space:]]*"?[0-9]+:[0-9]+' | head -n 1 | \
    sed -E 's/^[[:space:]]*-[[:space:]]*"?([0-9]+):[0-9]+.*$/\1/'
}

parse_serve_dir() {
  local file="$1" root="$2" line raw hostpath cand
  line=$(compose_scope "$file" | grep -E '^[[:space:]]*-[[:space:]]*"?\.\.?/' | head -n 1)
  [ -n "$line" ] || return 1
  raw=$(printf '%s' "$line" | sed -E 's/^[[:space:]]*-[[:space:]]*//; s/^"//')
  hostpath="${raw%%:*}"
  case "$hostpath" in
    /*) cand="$hostpath" ;;
    *)  cand="$root/$hostpath" ;;
  esac
  if [ -d "$cand" ]; then (cd "$cand" && pwd); return 0; fi
  return 1
}

get_target_hint() {
  local n p line
  for n in target.txt device.txt; do
    p="$SCRIPT_DIR/$n"
    if [ -f "$p" ]; then
      line=$(head -n 1 "$p" | tr -d '\r')
      line=$(trim "$line")
      if [ -n "$line" ]; then printf '%s\n' "$line"; return 0; fi
    fi
  done
  return 1
}

# ---------------------------------------------------------------- end of run

complete_launcher() {
  local elapsed=$(( $(date +%s) - STARTED_AT ))
  local verdict log_path diag_line

  if [ "${#FAILURES[@]}" -gt 0 ]; then verdict="NOT READY"
  elif [ "${#WARNINGS[@]}" -gt 0 ]; then verdict="READY WITH WARNINGS"
  else verdict="READY"
  fi

  log_path="$SCRIPT_DIR/launcher-log.txt"
  {
    echo "CMPE Demo Launcher log (macOS)"
    echo "generated : $(date '+%Y-%m-%d %H:%M:%S')"
    echo "device    : ${DEVICE_NAME:-unknown}"
    echo "computer  : $(scutil --get ComputerName 2>/dev/null || hostname 2>/dev/null || echo unknown)   user: ${USER:-unknown}"
    echo "os        : macOS $(sw_vers -productVersion 2>/dev/null || echo unknown) $(uname -m 2>/dev/null)"
    echo "bash      : $BASH_VERSION"
    echo "script dir: $SCRIPT_DIR"
    echo "target.txt: ${HINT:-(none)}"
    echo "project   : ${PROJECT_ROOT:-(not found)}"
    echo "serve dir : ${WEB_DIR:-(none)}"
    echo "port      : ${PORT}"
    echo "tailscale : ${TS_CLI:-(not found)}"
    echo "docker cli: ${DOCKER_CLI:-(not found)}"
    echo ""
    echo "--- docker ---"
    if [ -n "$DOCKER_CLI" ] && [ "${DOCKER_UP:-0}" = 1 ]; then
      "$DOCKER_CLI" version --format 'client {{.Client.Version}} / server {{.Server.Version}}' 2>&1
      "$DOCKER_CLI" ps -a --format '{{.Names}} | {{.Image}} | {{.Status}} | {{.Ports}}' 2>&1
    else
      echo "(engine not running)"
    fi
    echo ""
    echo "--- steps ---"
    local l
    for l in "${LOG_LINES[@]}"; do echo "$l"; done
    echo ""
    echo "--- result ---"
    echo "$verdict  (${elapsed}s)"
    local w f
    for w in "${WARNINGS[@]}"; do echo "WARN  $w"; done
    for f in "${FAILURES[@]}"; do echo "FAIL  $f"; done
  } > "$log_path" 2>/dev/null || {
    log_path="${TMPDIR:-/tmp}/launcher-log.txt"
    {
      echo "CMPE Demo Launcher log (macOS)"
      echo "generated : $(date '+%Y-%m-%d %H:%M:%S')"
      echo "result    : $verdict"
      local l2
      for l2 in "${LOG_LINES[@]}"; do echo "$l2"; done
    } > "$log_path" 2>/dev/null
  }

  printf '\n  %s============================================================%s\n' "$C_DCYAN" "$C_RESET"
  if [ "$verdict" = "READY" ]; then
    printf '    %sREADY%s\n' "$C_GREEN" "$C_RESET"
  elif [ "$verdict" = "READY WITH WARNINGS" ]; then
    printf '    %sREADY WITH WARNINGS%s\n' "$C_YELLOW" "$C_RESET"
  else
    printf '    %sNOT READY%s\n' "$C_RED" "$C_RESET"
  fi
  if [ "${#WARNINGS[@]}" -gt 0 ]; then
    printf '\n'
    local x
    for x in "${WARNINGS[@]}"; do printf '    %s! %s%s\n' "$C_YELLOW" "$x" "$C_RESET"; done
  fi
  if [ "${#FAILURES[@]}" -gt 0 ]; then
    printf '\n'
    local y
    for y in "${FAILURES[@]}"; do printf '    %sx %s%s\n' "$C_RED" "$y" "$C_RESET"; done
  fi
  printf '\n    %slog: %s%s\n' "$C_GRAY" "$log_path" "$C_RESET"
  if [ "${#FAILURES[@]}" -gt 0 ]; then
    printf '    %sSend that launcher-log.txt to Kevin.%s\n' "$C_YELLOW" "$C_RESET"
  fi
  printf '\n    %sfinished in %ss%s\n' "$C_GRAY" "$elapsed" "$C_RESET"
  printf '  %s============================================================%s\n\n' "$C_DCYAN" "$C_RESET"

  if [ -t 0 ] && [ "${LAUNCHER_NO_PAUSE:-0}" != "1" ]; then
    printf '  %sPress Enter to close this window.%s ' "$C_GRAY" "$C_RESET"
    read -r _dummy
  fi

  if [ "${#FAILURES[@]}" -gt 0 ]; then exit 2; fi
  if [ "${#WARNINGS[@]}" -gt 0 ]; then exit 1; fi
  exit 0
}

# ---------------------------------------------------------------- main

if [ "$(uname -s 2>/dev/null)" != "Darwin" ]; then
  echo "This launcher is for macOS. On Windows use launchers\\device3-pos-build4\\Launcher.exe."
  exit 2
fi

PROJECT_ROOT=""
HINT=""
HINT_USED=0
HINT_ERROR=""
HINT=$(get_target_hint) || HINT=""
DEVICE_NAME="unknown"
DOCKER_CLI=""
TS_CLI=""
DOCKER_UP=0
SERVED=0
REUSED=0
WEB_DIR=""

# ---- resolve project folder

if [ -n "$HINT" ]; then
  if [ "${HINT#/}" != "$HINT" ]; then
    if r=$(resolve_compose_dir "$HINT" 3); then PROJECT_ROOT="$r"; HINT_USED=1; fi
  else
    for cand in "$SCRIPT_DIR/../$HINT" "$SCRIPT_DIR/$HINT" "$HOME/Downloads/$HINT" "$HOME/Desktop/$HINT" "$HOME/Documents/$HINT"; do
      if [ -n "$PROJECT_ROOT" ]; then break; fi
      if r=$(resolve_compose_dir "$cand" 3); then PROJECT_ROOT="$r"; HINT_USED=1; fi
    done
    if [ -z "$PROJECT_ROOT" ]; then
      leaf="$(basename "$HINT")"
      for root in "$HOME/Downloads" "$HOME/Desktop" "$HOME/Documents" "$(dirname "$SCRIPT_DIR")"; do
        [ -n "$PROJECT_ROOT" ] && break
        [ -d "$root" ] || continue
        hit=$(find "$root" -maxdepth 4 -type d -name "$leaf" -print -quit 2>/dev/null)
        if [ -n "$hit" ]; then
          if r=$(resolve_compose_dir "$hit" 3); then PROJECT_ROOT="$r"; HINT_USED=1; fi
        fi
      done
    fi
    if [ -z "$PROJECT_ROOT" ]; then
      HINT_ERROR="target.txt names '$HINT' but no folder with that name and a docker-compose.yml was found."
    fi
  fi
else
  if r=$(resolve_compose_dir "$(dirname "$SCRIPT_DIR")" 4); then PROJECT_ROOT="$r"; fi
  if [ -z "$PROJECT_ROOT" ]; then
    if r=$(resolve_compose_dir "$SCRIPT_DIR" 4); then PROJECT_ROOT="$r"; fi
  fi
fi

if [ -n "$PROJECT_ROOT" ]; then
  DEVICE_NAME="$(basename "$PROJECT_ROOT")"
elif [ -n "$HINT" ]; then
  DEVICE_NAME="$HINT"
fi

# Refuse to run against a different device folder than target.txt names.
if [ -n "$PROJECT_ROOT" ] && [ -n "$HINT" ] && [ "$(basename "$PROJECT_ROOT")" != "$(basename "$HINT")" ]; then
  HINT_ERROR="target.txt names '$(basename "$HINT")' but resolved '$PROJECT_ROOT'."
  PROJECT_ROOT=""
fi

COMPOSE_FILE=""
COMPOSE_PORT=""
if [ -n "$PROJECT_ROOT" ]; then
  COMPOSE_FILE=$(compose_file_in "$PROJECT_ROOT") || COMPOSE_FILE=""
  if [ -n "$COMPOSE_FILE" ]; then
    COMPOSE_PORT=$(parse_port "$COMPOSE_FILE")
  fi
fi
if [ "$PORT" -le 0 ]; then
  if [ -n "$COMPOSE_PORT" ]; then PORT="$COMPOSE_PORT"; else PORT=3000; fi
fi

if [ -n "$PROJECT_ROOT" ]; then
  if [ -n "$COMPOSE_FILE" ]; then
    if wd=$(parse_serve_dir "$COMPOSE_FILE" "$PROJECT_ROOT"); then WEB_DIR="$wd"; fi
  fi
  if [ -z "$WEB_DIR" ] && [ -d "$PROJECT_ROOT/web" ]; then WEB_DIR="$PROJECT_ROOT/web"; fi
  if [ -z "$WEB_DIR" ]; then WEB_DIR="$PROJECT_ROOT"; fi
fi

header "$DEVICE_NAME"

# ---- step 1: project

step "1/8  Locating the project"
if [ -z "$PROJECT_ROOT" ]; then
  bad "Project folder not found." "E1-01"
  [ -n "$HINT_ERROR" ] && info "$HINT_ERROR"
  info "Fix: put this launcher folder beside the device3-pos-build4 folder, and keep target.txt naming it."
  info "Searched: beside the launcher, Downloads, Desktop, Documents, and 4 levels down."
  complete_launcher
fi
ok "Project folder: $PROJECT_ROOT"
if [ "$HINT_USED" = 1 ]; then info "from target.txt: '$HINT'"
elif [ -n "$HINT" ]; then info "target.txt present but not needed: '$HINT'"
else
  info "no target.txt, this was found by searching"
  info "add target.txt naming your device folder so the right one is always used"
fi
if [ -n "$WEB_DIR" ] && [ -f "$WEB_DIR/index.html" ]; then
  ok "serving folder: $(basename "$WEB_DIR")"
else
  warn "could not find index.html in the served folder" "E1-02"
fi
if [ -n "$COMPOSE_PORT" ]; then info "port $PORT read from docker-compose.yml"
else info "port $PORT (no published port found in the compose file)"; fi

# ---- step 2: tailscale

step "2/8  Tailscale"
TS_CLI=$(find_tool tailscale \
  "/Applications/Tailscale.app/Contents/MacOS/Tailscale" \
  "/usr/local/bin/tailscale" \
  "/opt/homebrew/bin/tailscale" 2>/dev/null) || TS_CLI=""
if [ -z "$TS_CLI" ]; then
  warn "Tailscale not found. Local page still works, server API will not." "E2-01"
else
  info "tailscale: $TS_CLI"
  TS_OPEN_GUI=0
  [ -d "/Applications/Tailscale.app" ] && TS_OPEN_GUI=1

  status_out=$("$TS_CLI" status 2>&1)
  if printf '%s' "$status_out" | grep -Eqi 'Logged out|NeedsLogin'; then
    info "Logged out, opening Tailscale so you can sign in..."
    [ "$TS_OPEN_GUI" = 1 ] && open -a "Tailscale" >/dev/null 2>&1
    warn "Tailscale is logged out. Sign in using the window that opened, then rerun." "E2-02"
  elif printf '%s' "$status_out" | grep -Eq '^[[:space:]]*100\.'; then
    peer_ip=$(printf '%s\n' "$status_out" | grep -E '^[[:space:]]*100\.' | head -n 1 | awk '{print $1}')
    ok "Tailscale connected: $peer_ip"
  else
    info "Not connected, launching Tailscale..."
    if [ "$TS_OPEN_GUI" = 1 ]; then open -a "Tailscale" >/dev/null 2>&1 || true
    else info "Tailscale app not found in /Applications, waiting anyway..."; fi
    TS_UP=0
    i=0
    while [ "$i" -lt 45 ]; do
      sleep 1
      i=$((i + 1))
      status_out=$("$TS_CLI" status 2>&1)
      if printf '%s' "$status_out" | grep -Eq '^[[:space:]]*100\.'; then
        peer_ip=$(printf '%s\n' "$status_out" | grep -E '^[[:space:]]*100\.' | head -n 1 | awk '{print $1}')
        ok "Tailscale connected after ${i}s: $peer_ip"
        TS_UP=1
        break
      fi
      if [ $((i % 15)) -eq 0 ]; then info "still waiting... ${i}s"; fi
    done
    if [ "$TS_UP" != 1 ]; then
      warn "Tailscale did not connect. Click its menu bar icon and sign in." "E2-03"
    fi
  fi
fi

# ---- step 3: docker

step "3/8  Docker engine"
DOCKER_CLI=$(find_tool docker \
  "/Applications/Docker.app/Contents/Resources/bin/docker" \
  "/usr/local/bin/docker" \
  "/opt/homebrew/bin/docker" 2>/dev/null) || DOCKER_CLI=""

if [ -z "$DOCKER_CLI" ]; then
  bad "Docker CLI not found. Install Docker Desktop for Mac." "E3-01"
else
  info "docker: $DOCKER_CLI"
  if "$DOCKER_CLI" info >/dev/null 2>&1; then
    ver=$("$DOCKER_CLI" info --format '{{.ServerVersion}}' 2>/dev/null)
    ok "Docker engine running (${ver:-unknown})"
    DOCKER_UP=1
  else
    info "Engine is down, starting Docker Desktop..."
    if [ -d "/Applications/Docker.app" ]; then
      open -a "Docker" >/dev/null 2>&1 || true
      info "Launched: /Applications/Docker.app"
    else
      warn "Docker Desktop app not found in /Applications." "E3-02"
    fi
    elapsed=0
    while [ "$elapsed" -lt "$DOCKER_WAIT_SECONDS" ]; do
      sleep 3
      elapsed=$((elapsed + 3))
      if "$DOCKER_CLI" info >/dev/null 2>&1; then
        ver=$("$DOCKER_CLI" info --format '{{.ServerVersion}}' 2>/dev/null)
        ok "Docker engine ready after ${elapsed}s (${ver:-unknown})"
        DOCKER_UP=1
        break
      fi
      if [ $((elapsed % 15)) -eq 0 ]; then info "waiting... ${elapsed}s"; fi
    done
    if [ "$DOCKER_UP" != 1 ]; then
      bad "Docker engine did not start within ${DOCKER_WAIT_SECONDS} s." "E3-03"
      info "Open Docker Desktop manually and check its error message, then rerun."
    fi
  fi
  if [ "$DOCKER_UP" = 1 ]; then
    if "$DOCKER_CLI" compose version >/dev/null 2>&1; then
      ok "Docker Compose v2 available"
    else
      bad "Docker Compose v2 not available. Update Docker Desktop." "E3-04"
      DOCKER_UP=0
    fi
  fi
fi

# ---- step 4: serve

step "4/8  Serving the interface"
LOCAL_TITLE=""
OUR_KEY=""
if [ -n "$WEB_DIR" ] && [ -f "$WEB_DIR/index.html" ]; then
  LOCAL_TITLE=$(get_local_title "$WEB_DIR/index.html")
  OUR_KEY=$(title_key "$LOCAL_TITLE")
fi
if [ -n "$OUR_KEY" ]; then info "expecting page: '$LOCAL_TITLE'"; fi

OCC_CODE=$(http_code "http://localhost:$PORT/" 3)
if [ -n "$OCC_CODE" ] && [ "$OCC_CODE" != "000" ]; then
  OCC_TITLE=$(get_title "http://localhost:$PORT/" 4)
  if [ -n "$OUR_KEY" ] && [ "$(title_key "$OCC_TITLE")" = "$OUR_KEY" ]; then
    ok "Already serving our page on port $PORT, reusing it"
    SERVED=1
    REUSED=1
  else
    info "Port $PORT is serving a different page: '${OCC_TITLE:-HTTP $OCC_CODE}'"
    owners=""
    if [ -n "$DOCKER_CLI" ] && [ "$DOCKER_UP" = 1 ]; then
      owners=$("$DOCKER_CLI" ps --filter "publish=$PORT" --format '{{.Names}}' 2>/dev/null | tr '\n' ' ')
    fi
    leaf_lc=$(printf '%s' "$(basename "$PROJECT_ROOT")" | tr 'A-Z' 'a-z')
    mine=""
    for o in $owners; do
      o_lc=$(printf '%s' "$o" | tr 'A-Z' 'a-z')
      case "$o_lc" in
        "$leaf_lc"*) mine="$mine $o" ;;
      esac
    done
    if [ -n "$mine" ]; then
      info "our stale container holds the port:$mine -> removing it"
      ( cd "$PROJECT_ROOT" && "$DOCKER_CLI" compose down ) >/dev/null 2>&1
      sleep 2
      ok "Removed our stale container"
    else
      if [ -n "$owners" ]; then
        info "held by Docker container(s): $owners"
      else
        holder=$(lsof -nP -iTCP:"$PORT" -sTCP:LISTEN 2>/dev/null | awk 'NR==2 {print $1" (pid "$2")"}')
        if [ -n "$holder" ]; then info "held by: $holder"; else info "not held by Docker, something else owns it"; fi
      fi
      bad "Port $PORT is owned by another program. It was not stopped." "E4-01"
      info "Free port $PORT and rerun, or change the published port in docker-compose.yml."
      complete_launcher
    fi
  fi
fi

if [ "$SERVED" != 1 ] && [ "$DOCKER_UP" = 1 ] && [ -n "$PROJECT_ROOT" ]; then
  info "docker compose up -d --build"
  out=$( cd "$PROJECT_ROOT" && "$DOCKER_CLI" compose up -d --build 2>&1 )
  rc=$?
  if [ "$rc" -ne 0 ] && printf '%s' "$out" | grep -Eqi 'port is already allocated|address already in use|bind for|ports are not available'; then
    warn "Port $PORT is already allocated, recreating our container" "E4-02"
    ( cd "$PROJECT_ROOT" && "$DOCKER_CLI" compose down ) >/dev/null 2>&1
    sleep 2
    out=$( cd "$PROJECT_ROOT" && "$DOCKER_CLI" compose up -d --build --force-recreate 2>&1 )
    rc=$?
  elif [ "$rc" -ne 0 ]; then
    warn "compose up failed, retrying once with --force-recreate" "E4-03"
    out=$( cd "$PROJECT_ROOT" && "$DOCKER_CLI" compose up -d --build --force-recreate 2>&1 )
    rc=$?
  fi
  if [ "$rc" -eq 0 ]; then
    ok "Container started"
    SERVED=1
  else
    bad "docker compose up failed." "E4-04"
    info "$(printf '%s' "$out" | tr -d '\r' | awk 'NF' | head -n 3 | tr '\n' '|')"
  fi
fi

# ---- step 5: verify local page

step "5/8  Checking http://localhost:$PORT/"
if [ "$SERVED" = 1 ]; then
  i=0
  page_up=0
  while [ "$i" -lt 20 ]; do
    code=$(http_code "http://localhost:$PORT/" 2)
    if [ "$code" = "200" ]; then page_up=1; break; fi
    sleep 1
    i=$((i + 1))
  done
  if [ "$page_up" = 1 ]; then
    ok "Interface is answering"
    PAGE_TITLE=$(get_title "http://localhost:$PORT/" 5)
    if [ -n "$OUR_KEY" ] && [ "$(title_key "$PAGE_TITLE")" != "$OUR_KEY" ]; then
      bad "Page title does not match. Expected '$LOCAL_TITLE', got '$PAGE_TITLE'" "E5-02"
    elif [ -n "$LOCAL_TITLE" ]; then
      ok "Page title matches: $PAGE_TITLE"
    fi
    if [ "$DOCKER_UP" = 1 ] && [ -n "$DOCKER_CLI" ] && [ "$REUSED" != 1 ] && [ -n "$PROJECT_ROOT" ]; then
      ps_out=$( cd "$PROJECT_ROOT" && "$DOCKER_CLI" compose ps --format '{{.Name}} | {{.Status}}' 2>/dev/null | head -n 3 )
      [ -n "$ps_out" ] && info "container: $ps_out"
    fi
  else
    bad "Nothing answering on port $PORT after 20 s" "E5-01"
  fi
else
  info "skipped, interface was not served"
fi

# ---- step 6: verify the API in config.js

step "6/8  Checking the main server (Kong / Device 1)"
CFG=""
for d in "$WEB_DIR" "$PROJECT_ROOT"; do
  if [ -n "$d" ] && [ -f "$d/config.js" ]; then CFG="$d/config.js"; break; fi
done
API_BASE=""
KONG_IP_FOUND=""
if [ -n "$CFG" ]; then
  raw_cfg=$(cat "$CFG" 2>/dev/null)
  API_BASE=$(printf '%s\n' "$raw_cfg" | sed -nE "s/.*API_BASE[[:space:]]*=[[:space:]]*'(https?:\/\/[^']+)'.*/\1/p" | head -n 1)
  if [ -z "$API_BASE" ]; then
    API_BASE=$(printf '%s\n' "$raw_cfg" | sed -nE 's/.*API_BASE[[:space:]]*=[[:space:]]*"(https?:\/\/[^"]+)".*/\1/p' | head -n 1)
  fi
  KONG_IP_FOUND=$(printf '%s\n' "$raw_cfg" | sed -nE "s/.*KONG_IP[[:space:]]*=[[:space:]]*['\"]([0-9]+\.[0-9]+\.[0-9]+\.[0-9]+)['\"].*/\1/p" | head -n 1)
  if [ -z "$API_BASE" ]; then
    if printf '%s' "$raw_cfg" | grep -q 'window\.NODES'; then
      API_BASE="http://localhost:$PORT"
    elif printf '%s' "$raw_cfg" | grep -q 'location\.hostname'; then
      API_BASE="http://localhost:8000"
    elif [ -n "$KONG_IP_FOUND" ]; then
      API_BASE="http://$KONG_IP_FOUND:8000"
    fi
  fi
fi

if [ -n "$KONG_IP_FOUND" ] && [ "$KONG_IP_FOUND" != "$EXPECTED_KONG_IP" ]; then
  warn "config.js points at old Kong IP $KONG_IP_FOUND. Current Kong is $EXPECTED_KONG_IP." "E6-04"
  info "Replace web/config.js from config-updates/device3-pos-build4/web/config.js, then press Ctrl/Cmd+Shift+R in the browser."
fi

if [ -z "$API_BASE" ]; then
  warn "Could not read API_BASE from config.js" "E6-01"
else
  info "API_BASE = $API_BASE"
  health="${API_BASE%/}/api/v1/health"
  code=$(http_code "$health" 5)
  if [ "$code" = "200" ]; then
    ok "Server reachable: $health"
  else
    host=$(printf '%s' "$API_BASE" | sed -E 's#^https?://([^/:]+).*#\1#')
    port=$(printf '%s' "$API_BASE" | sed -nE 's#^https?://[^/:]+:([0-9]+).*#\1#p')
    [ -z "$port" ] && port=80
    if nc -z -w 2 "$host" "$port" >/dev/null 2>&1; then
      warn "Server host answers but the API does not. Device 1 app may be down." "E6-02"
    else
      warn "Cannot reach $host:$port. Device 1 or Device 2 is offline, or Tailscale is not connected." "E6-03"
    fi
    info "The POS page will load but login and orders will fail until this is fixed."
  fi
fi

# ---- step 7: vs code (optional on macOS)

step "7/8  VS Code"
if [ "$OPEN_VSCODE" != 1 ]; then
  info "skipped (use --vscode to open the folder in VS Code)"
elif command -v code >/dev/null 2>&1; then
  code -n "$PROJECT_ROOT" >/dev/null 2>&1 && ok "Opened $PROJECT_ROOT" || warn "VS Code failed to open" "E7-01"
elif [ -d "/Applications/Visual Studio Code.app" ]; then
  open -a "Visual Studio Code" "$PROJECT_ROOT" >/dev/null 2>&1 && ok "Opened $PROJECT_ROOT" || warn "VS Code failed to open" "E7-01"
else
  warn "VS Code not found" "E7-01"
fi

# ---- step 8: browser

step "8/8  Browser"
if [ "$NO_BROWSER" = 1 ]; then
  info "skipped"
elif [ "${#FAILURES[@]}" -gt 0 ]; then
  info "not opening the browser because the launcher is NOT READY"
else
  open "http://localhost:$PORT/" >/dev/null 2>&1 && ok "Opened http://localhost:$PORT/" || warn "Could not open the browser. Open http://localhost:$PORT/ manually."
fi

complete_launcher
