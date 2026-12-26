#!/usr/bin/env bash
# Shared helpers for MODS OS build scripts. Source this file, do not execute it.
set -Eeuo pipefail

MODS_SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck disable=SC2034
MODS_VERSION="$(<"$MODS_SRC/VERSION")"

log()  { printf '[%s] INFO  %s\n' "$(date +%H:%M:%S)" "$*"; }
warn() { printf '[%s] WARN  %s\n' "$(date +%H:%M:%S)" "$*" >&2; }
die()  { local code="${2:-1}"; printf '[%s] ERROR %s\n' "$(date +%H:%M:%S)" "$1" >&2; exit "$code"; }

# Exit codes: 1 general, 2 usage, 3 missing dependency, 4 unsupported environment, 5 verification failed
require_cmd() {
    local c missing=()
    for c in "$@"; do command -v "$c" >/dev/null 2>&1 || missing+=("$c"); done
    ((${#missing[@]} == 0)) || die "Missing commands: ${missing[*]} (run scripts/install-dependencies.sh)" 3
}

detect_env() {
    if [[ -n "${TERMUX_VERSION:-}" && -z "${container:-}" ]]; then echo termux
    elif [[ "${container:-}" == proot-distro ]]; then echo proot
    else echo linux; fi
}

start_log() {
    mkdir -p "$MODS_SRC/build/logs"
    MODS_LOG="$MODS_SRC/build/logs/$1-$(date +%Y%m%d-%H%M%S).log"
    exec > >(tee -a "$MODS_LOG") 2>&1
    log "Log file: $MODS_LOG"
    # shellcheck disable=SC2154
    trap 'rc=$?; printf "ERROR at %s line %s (exit %s)\n" "${BASH_SOURCE[0]}" "$LINENO" "$rc" >&2' ERR
}

# Print package names from list files: comments stripped, duplicates removed.
read_packages() { sed -e 's/#.*//' -e 's/[[:space:]]//g' -- "$@" | awk 'NF && !seen[$0]++'; }
