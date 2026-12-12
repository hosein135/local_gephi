#!/usr/bin/env bash
# ISCAS'85 netlists in SQLite and GEXF, opened in the Gephi desktop window.
#
#   ./run.sh                 # build the database and open c17 in Gephi
#   ./run.sh c880            # open that circuit
#   ./run.sh --prep-only     # Nix env and the database only
#   ./run.sh --vnc           # force Nix TigerVNC + noVNC (see ../mmi_cad_dev)
#   ./run.sh --force-setup   # rebuild the cached Nix env
set -euo pipefail

RED='\033[0;31m'; YELLOW='\033[1;33m'; GREEN='\033[0;32m'; CYAN='\033[0;36m'; NC='\033[0m'
info()  { echo -e "${GREEN}[gephi-ic]${NC} $*"; }
warn()  { echo -e "${YELLOW}[gephi-ic]${NC} $*"; }
error() { echo -e "${RED}[gephi-ic]${NC} $*" >&2; }
step()  { echo -e "${CYAN}[gephi-ic]${NC} $*"; }

sanitize_shell_file() {
    local f="$1"
    [ -f "${f}" ] || return 0
    if ! grep -q $'\r' "${f}" 2>/dev/null; then
        return 0
    fi
    local tmp="${f}.lf.$$"
    tr -d '\r' < "${f}" > "${tmp}" && mv -f "${tmp}" "${f}"
}

sanitize_shell_file "${BASH_SOURCE[0]}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "${SCRIPT_DIR}"
FLAKE_DIR="${SCRIPT_DIR}/devops"
NIX_PIN_VERSION="2.28.5"
NIX_INSTALL_URL="https://releases.nixos.org/nix/nix-${NIX_PIN_VERSION}/install"

FORCE_SETUP=false
PREP_ONLY=false
DO_LAUNCH=false
GEPHI_ONLY=""

while [ "$#" -gt 0 ]; do
    case "$1" in
        --help|-h)
            cat <<'EOF'
ISCAS'85 circuits in the Gephi desktop window (pkgs.gephi from Nixpkgs).

  ./run.sh                  build the database and open c17 in Gephi
  ./run.sh c880             open that circuit
  ./run.sh half-adder       open the lite half-adder database
  ./run.sh --gephi c880     same
  ./run.sh iscas85-catalog  open the eleven circuits grouped by block
  ./run.sh --prep-only      Nix env and the SQLite / GEXF database
  ./run.sh --vnc            force the Nix X server (TigerVNC + noVNC)
  ./run.sh --host-x         require the desktop DISPLAY
  ./run.sh --force-setup    rebuild the cached Nix env

A working X server is used when DISPLAY already connects. Otherwise Nix
starts Xvnc on :98 and prints http://127.0.0.1:6081/vnc.html — the same
display path as ../mmi_cad_dev. GEPHI_USE_XVNC=1 and GEPHI_USE_HOST_X=1
match --vnc and --host-x. GEPHI_OPEN_BROWSER=0 skips opening that URL.

Packages come from devops/.tack (nixpkgs 25.05): pkgs.gephi and python3.
EOF
            exit 0 ;;
        --__launch)    DO_LAUNCH=true ;;
        --force-setup) FORCE_SETUP=true ;;
        --prep-only)   PREP_ONLY=true ;;
        --vnc)         export GEPHI_USE_XVNC=1 ;;
        --host-x)      export GEPHI_USE_HOST_X=1 ;;
        --gephi)
            shift
            GEPHI_ONLY="${1:-c17}"
            ;;
        c[0-9]*|iscas85-catalog|half-adder|full-adder|mux2)
            GEPHI_ONLY="$1"
            ;;
        *)
            warn "Unknown argument: $1" ;;
    esac
    shift || true
done

source_nix_profile() {
    if [ -f /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh ]; then
        # shellcheck source=/dev/null
        . /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
    elif [ -f "${HOME}/.nix-profile/etc/profile.d/nix.sh" ]; then
        # shellcheck source=/dev/null
        . "${HOME}/.nix-profile/etc/profile.d/nix.sh"
    elif [ -f /etc/profile.d/nix.sh ]; then
        # shellcheck source=/dev/null
        . /etc/profile.d/nix.sh
    fi
}

enable_flakes() {
    export NIX_CONFIG="${NIX_CONFIG:-}
experimental-features = nix-command flakes
warn-dirty = false
"
}

ensure_nix() {
    source_nix_profile || true
    enable_flakes
    if command -v nix >/dev/null 2>&1; then
        info "Nix: $(nix --version 2>/dev/null | head -n 1)"
        return 0
    fi
    step "Nix not found — installing Nix ${NIX_PIN_VERSION} ..."
    command -v curl >/dev/null 2>&1 || { error "curl is required to install Nix."; return 1; }
    local installer="${TMPDIR:-/tmp}/nix-${NIX_PIN_VERSION}-install.sh"
    curl -fsSL "${NIX_INSTALL_URL}" -o "${installer}"
    sh "${installer}" --no-daemon --yes --no-channel-add
    rm -f "${installer}"
    source_nix_profile || true
    command -v nix >/dev/null 2>&1 || {
        error "Nix installed but not on PATH. Open a new terminal and run ./run.sh again."
        return 1
    }
}

enter_shell() {
    if [ "${DO_LAUNCH}" = true ]; then
        return 0
    fi
    ensure_nix
    local extra=()
    [ "${FORCE_SETUP}" = true ] && extra+=(--force-setup)
    [ "${PREP_ONLY}" = true ] && extra+=(--prep-only)
    [ "${GEPHI_USE_XVNC:-0}" = 1 ] && extra+=(--vnc)
    [ "${GEPHI_USE_HOST_X:-0}" = 1 ] && extra+=(--host-x)
    if [ -n "${GEPHI_ONLY}" ]; then
        extra+=(--gephi "${GEPHI_ONLY}")
    fi
    step "Opening the Nix shell (pkgs.gephi, python3, Xvnc) ..."
    exec nix develop "${FLAKE_DIR}" --accept-flake-config --command \
        bash "${SCRIPT_DIR}/run.sh" --__launch "${extra[@]}"
}

enter_shell

export GEPHI_IC_ROOT="${SCRIPT_DIR}"
step "Building the ISCAS'85 SQLite database and GEXF files ..."
gephi-ic-load

if [ "${PREP_ONLY}" = true ] && [ -z "${GEPHI_ONLY}" ]; then
    info "Database: ${GEPHI_IC_DB}"
    info "GEXF:     ${GEPHI_IC_GEXF}"
    exit 0
fi

exec gephi-ic-open "${GEPHI_ONLY:-c17}"
