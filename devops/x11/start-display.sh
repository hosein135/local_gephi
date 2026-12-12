# X display for Gephi, adapted from ../mmi_cad_dev/nix/x11/start-display.sh.
# Use the desktop X server when DISPLAY already works. Otherwise start
# TigerVNC from Nix and publish it with noVNC, so the Gephi window has a screen.
#
# Sourced. Callers define nothing; info/warn/error are created if missing.

if ! declare -F info >/dev/null 2>&1; then
  info()  { printf '%s\n' "[gephi-ic] $*"; }
fi
if ! declare -F warn >/dev/null 2>&1; then
  warn()  { printf '%s\n' "[gephi-ic] $*" >&2; }
fi
if ! declare -F error >/dev/null 2>&1; then
  error() { printf '%s\n' "[gephi-ic] ERROR: $*" >&2; }
fi

gephi_x_cleanup() {
  if [ "${GEPHI_X_CLEANED:-0}" = 1 ]; then
    return 0
  fi
  GEPHI_X_CLEANED=1
  if [ "${GEPHI_NIX_X:-0}" != 1 ]; then
    return 0
  fi
  gephi_stop_pids \
    "${GEPHI_OPENBOX_PID:-}" \
    "${GEPHI_NOVNC_PID:-}" \
    "${GEPHI_XVNC_PID:-}"
  rm -f "/tmp/.X11-unix/X${GEPHI_X_NUM:-98}" "/tmp/.X${GEPHI_X_NUM:-98}-lock" 2>/dev/null || true
}

# cmdline with arguments separated by spaces. Empty if the process is gone.
gephi_proc_cmdline() {
  tr '\0' ' ' < "/proc/$1/cmdline" 2>/dev/null || true
}

# Xvnc from an earlier ./run.sh keeps the abstract socket @/tmp/.X11-unix/Xnn
# after the socket file is removed, so the next start dies with
# "server already running".
gephi_xvnc_pids() {
  local n="$1" pid cmd
  for pid in /proc/[0-9]*; do
    pid="${pid#/proc/}"
    case "$pid" in
      ''|*[!0-9]*) continue ;;
    esac
    cmd="$(gephi_proc_cmdline "$pid")"
    case "$cmd" in
      *"Xvnc :${n} "*|*"Xvnc :${n}"|*"Xtigervnc :${n} "*|*"Xtigervnc :${n}")
        printf '%s\n' "$pid"
        ;;
    esac
  done
}

gephi_novnc_pids() {
  local port="$1" pid cmd
  for pid in /proc/[0-9]*; do
    pid="${pid#/proc/}"
    case "$pid" in
      ''|*[!0-9]*) continue ;;
    esac
    cmd="$(gephi_proc_cmdline "$pid")"
    case "$cmd" in
      *websockify*"${port}"*|*novnc*"${port}"*)
        printf '%s\n' "$pid"
        ;;
    esac
  done
}

gephi_stop_pids() {
  local pid still i
  local -a pids=()
  for pid in "$@"; do
    [ -n "$pid" ] || continue
    pids+=("$pid")
    kill "$pid" 2>/dev/null || true
  done
  [ "${#pids[@]}" -gt 0 ] || return 0
  for i in 1 2 3 4 5 6 7 8 9 10; do
    still=""
    for pid in "${pids[@]}"; do
      if kill -0 "$pid" 2>/dev/null; then
        still=1
      fi
    done
    [ -z "$still" ] && return 0
    sleep 0.2
  done
  for pid in "${pids[@]}"; do
    kill -9 "$pid" 2>/dev/null || true
  done
  sleep 0.2
}

# Stop a leftover Gephi Xvnc and its noVNC proxy. Returns 0 when the display is free.
gephi_release_nix_x() {
  local n="$1" port="$2"
  local xvnc novnc
  xvnc="$(gephi_xvnc_pids "$n" | tr '\n' ' ')"
  novnc="$(gephi_novnc_pids "$port" | tr '\n' ' ')"
  # shellcheck disable=SC2086
  gephi_stop_pids $xvnc $novnc
  rm -f "/tmp/.X11-unix/X${n}" "/tmp/.X${n}-lock"
  if [ -n "$(gephi_xvnc_pids "$n")" ]; then
    return 1
  fi
  return 0
}

# True if DISPLAY names a local Unix X socket visible on this machine.
gephi_host_x_ok() {
  local disp n
  disp="${1:-${DISPLAY:-}}"
  [ -n "$disp" ] || return 1
  case "$disp" in
    :[0-9]*|unix:[0-9]*) ;;
    *) return 1 ;;
  esac
  n="${disp#unix:}"
  n="${n#:}"
  n="${n%%.*}"
  [ -S "/tmp/.X11-unix/X${n}" ]
}

# True when a client can talk to the current DISPLAY.
gephi_display_works() {
  [ -n "${DISPLAY:-}" ] || return 1
  if command -v xset >/dev/null 2>&1; then
    xset q >/dev/null 2>&1 || return 1
    return 0
  fi
  gephi_host_x_ok
}

gephi_open_url() {
  local url="$1"
  local saved="${DISPLAY:-}"
  # The browser has to use the desktop display, not the Gephi Xvnc screen.
  if [ -n "${GEPHI_HOST_DISPLAY:-}" ]; then
    export DISPLAY="${GEPHI_HOST_DISPLAY}"
  fi
  if command -v xdg-open >/dev/null 2>&1 && xdg-open "$url" >/dev/null 2>&1; then
    :
  elif command -v gio >/dev/null 2>&1 && gio open "$url" >/dev/null 2>&1; then
    :
  elif command -v sensible-browser >/dev/null 2>&1 && sensible-browser "$url" >/dev/null 2>&1; then
    :
  elif command -v wslview >/dev/null 2>&1 && wslview "$url" >/dev/null 2>&1; then
    :
  elif command -v explorer.exe >/dev/null 2>&1 && explorer.exe "$url" >/dev/null 2>&1; then
    :
  fi
  if [ -n "$saved" ]; then
    export DISPLAY="$saved"
  fi
}

gephi_start_nix_x() {
  local xvnc log i sock reuse
  xvnc="$(command -v Xvnc || true)"
  if [ -z "$xvnc" ]; then
    error "Nix Xvnc is not on PATH (pkgs.tigervnc)."
    error "On Linux, enter this Nix shell with ./run.sh. On macOS, start XQuartz so DISPLAY is set."
    return 1
  fi

  GEPHI_X_NUM="${GEPHI_X_NUM:-98}"
  GEPHI_VNC_PORT="${GEPHI_VNC_PORT:-5902}"
  GEPHI_NOVNC_PORT="${GEPHI_NOVNC_PORT:-6081}"
  GEPHI_VNC_GEOMETRY="${GEPHI_VNC_GEOMETRY:-1920x1080}"
  log="${TMPDIR:-/tmp}/gephi-ic-xvnc.log"
  mkdir -p /tmp/.X11-unix
  chmod 1777 /tmp/.X11-unix 2>/dev/null || true

  export XAUTHORITY="${TMPDIR:-/tmp}/gephi-ic.Xauthority"
  : > "${XAUTHORITY}"
  chmod 600 "${XAUTHORITY}" 2>/dev/null || true

  if [ -n "${GEPHI_XKB_ROOT:-}" ]; then
    export XKB_CONFIG_ROOT="${GEPHI_XKB_ROOT}"
  elif [ -d /usr/share/X11/xkb ]; then
    export XKB_CONFIG_ROOT=/usr/share/X11/xkb
  fi

  sock="/tmp/.X11-unix/X${GEPHI_X_NUM}"
  reuse=0
  if ! gephi_release_nix_x "${GEPHI_X_NUM}" "${GEPHI_NOVNC_PORT}"; then
    warn "Display :${GEPHI_X_NUM} is still in use. Attaching to that Xvnc."
    reuse=1
    GEPHI_XVNC_PID="$(gephi_xvnc_pids "${GEPHI_X_NUM}" | head -n 1 || true)"
    export GEPHI_NIX_X=1
  fi

  if [ "$reuse" -eq 0 ]; then
    : > "${XAUTHORITY}"
    chmod 600 "${XAUTHORITY}" 2>/dev/null || true
    rm -f "${sock}" "/tmp/.X${GEPHI_X_NUM}-lock"

    local args=(
      ":${GEPHI_X_NUM}"
      -geometry "${GEPHI_VNC_GEOMETRY}"
      -depth 24
      -rfbport "${GEPHI_VNC_PORT}"
      -localhost
      -SecurityTypes None
      -AlwaysShared
      -ac
      -AcceptSetDesktopSize=1
      -auth "${XAUTHORITY}"
      -pn
    )
    if [ -n "${GEPHI_XKB_ROOT:-}" ] && [ -d "${GEPHI_XKB_ROOT}" ]; then
      args+=(-xkbdir "${GEPHI_XKB_ROOT}")
    fi

    info "Starting Nix Xvnc :${GEPHI_X_NUM} (VNC 127.0.0.1:${GEPHI_VNC_PORT})"
    "$xvnc" "${args[@]}" >"${log}" 2>&1 &
    GEPHI_XVNC_PID=$!
    export GEPHI_NIX_X=1

    for i in $(seq 1 80); do
      if [ -S "${sock}" ]; then
        break
      fi
      if ! kill -0 "${GEPHI_XVNC_PID}" 2>/dev/null; then
        if grep -q "server already running" "${log}" 2>/dev/null; then
          warn "Display :${GEPHI_X_NUM} was still taken. Attaching to the running Xvnc."
          reuse=1
          GEPHI_XVNC_PID="$(gephi_xvnc_pids "${GEPHI_X_NUM}" | head -n 1 || true)"
          export GEPHI_NIX_X=1
          break
        fi
        error "Xvnc exited. Log: ${log}"
        cat "${log}" >&2 || true
        return 1
      fi
      sleep 0.1
    done
    if [ "$reuse" -eq 0 ] && [ ! -S "${sock}" ]; then
      error "Xvnc did not create ${sock}. Log: ${log}"
      cat "${log}" >&2 || true
      return 1
    fi
  fi

  export DISPLAY=":${GEPHI_X_NUM}"
  export GEPHI_NIX_X=1

  if command -v xauth >/dev/null 2>&1; then
    xauth -f "${XAUTHORITY}" generate ":${GEPHI_X_NUM}" . trusted 2>/dev/null || true
  fi

  if command -v xsetroot >/dev/null 2>&1; then
    xsetroot -solid '#c5c8ce' 2>/dev/null || true
  fi

  local web=""
  if command -v novnc >/dev/null 2>&1; then
    web="$(command -v novnc)"
  elif [ -x /usr/bin/novnc ]; then
    web=/usr/bin/novnc
  fi
  if [ -n "$web" ] && [ -z "$(gephi_novnc_pids "${GEPHI_NOVNC_PORT}")" ]; then
    # VirtualBox NAT delivers the host's forwarded port to the guest NIC,
    # not to 127.0.0.1. The VNC server stays on loopback; only the web
    # proxy is reachable from the host.
    "$web" --listen "0.0.0.0:${GEPHI_NOVNC_PORT}" \
      --vnc "127.0.0.1:${GEPHI_VNC_PORT}" >"${TMPDIR:-/tmp}/gephi-ic-novnc.log" 2>&1 &
    GEPHI_NOVNC_PID=$!
  else
    GEPHI_NOVNC_PID="$(gephi_novnc_pids "${GEPHI_NOVNC_PORT}" | head -n 1 || true)"
  fi
  if [ -n "$web" ] || [ -n "${GEPHI_NOVNC_PID:-}" ]; then
    GEPHI_NOVNC_URL="http://127.0.0.1:${GEPHI_NOVNC_PORT}/vnc.html?autoconnect=1&reconnect=1&resize=remote"
    info "Gephi's window is not in this terminal. Open:"
    info "  ${GEPHI_NOVNC_URL}"
    if [ "${GEPHI_OPEN_BROWSER:-1}" != "0" ]; then
      gephi_open_url "${GEPHI_NOVNC_URL}"
    fi
  else
    warn "novnc not found — connect a VNC client to 127.0.0.1:${GEPHI_VNC_PORT}"
  fi
}

# Pick a display, then leave DISPLAY set for the caller that starts Gephi.
gephi_start_display() {
  export GEPHI_HOST_DISPLAY="${DISPLAY:-}"
  if [ "${GEPHI_USE_XVNC:-0}" = "1" ]; then
    gephi_start_nix_x || return 1
  elif [ "${GEPHI_USE_HOST_X:-0}" = "1" ]; then
    if ! gephi_display_works; then
      error "GEPHI_USE_HOST_X=1 but DISPLAY=${DISPLAY:-<unset>} is not a working X server."
      return 1
    fi
    info "Using host X server DISPLAY=${DISPLAY}"
  elif gephi_display_works; then
    info "Using desktop DISPLAY=${DISPLAY}  (./run.sh --vnc for browser/noVNC)"
  else
    gephi_start_nix_x || return 1
  fi
  if [ -n "${DISPLAY:-}" ] && command -v xset >/dev/null 2>&1; then
    local i ok=0
    for i in 1 2 3 4 5 6 7 8 9 10; do
      if xset q >/dev/null 2>&1; then
        ok=1
        break
      fi
      sleep 0.1
    done
    if [ "$ok" != 1 ]; then
      warn "Cannot connect to X DISPLAY=${DISPLAY} — the Gephi window will not appear."
      return 1
    fi
  fi
  if [ "${GEPHI_NIX_X:-0}" = 1 ] && [ -z "${GEPHI_OPENBOX_PID:-}" ] && command -v openbox >/dev/null 2>&1; then
    openbox >"${TMPDIR:-/tmp}/gephi-ic-openbox.log" 2>&1 &
    GEPHI_OPENBOX_PID=$!
  fi
}
