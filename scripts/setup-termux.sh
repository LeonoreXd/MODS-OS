#!/usr/bin/env bash
# Create a MODS OS container inside Android Termux (no root needed).
source "$(dirname "$0")/lib/common.sh"
source "$MODS_SRC/scripts/lib/alarm.sh"

name="${MODS_CONTAINER:-modsos}"
reinstall=0
case "${1:-}" in
    "") ;;
    --reinstall) reinstall=1 ;;
    -h|--help) echo "usage: bash scripts/setup-termux.sh [--reinstall]"; exit 0 ;;
    *) die "unknown argument: $1" 2 ;;
esac
[[ "$(detect_env)" == termux ]] || die "Run this from the Termux shell (not inside a container)" 4
[[ "$(uname -m)" == aarch64 ]] || die "Only 64-bit ARM (aarch64) devices are supported" 4

bash "$MODS_SRC/scripts/install-dependencies.sh"
require_cmd proot-distro
start_log setup-termux

rootdir="$PREFIX/var/lib/proot-distro/containers/$name"
if [[ -d "$rootdir" ]]; then
    if ((reinstall)); then
        read -r -p "This DELETES all data in container '$name'. Type DELETE: " a
        [[ "$a" == DELETE ]] || die "Cancelled"
        proot-distro remove "$name"
    else
        log "Container '$name' exists; re-running provisioning"
    fi
fi
if [[ ! -d "$rootdir" ]]; then
    tarball="$MODS_SRC/build/cache/ArchLinuxARM-aarch64-latest.tar.gz"
    fetch_alarm "$tarball"
    proot-distro install "$tarball" --name "$name"
fi

proot-distro login "$name" --bind "$MODS_SRC:/opt/mods-src" -- \
    bash /opt/mods-src/rootfs/provision.sh /opt/mods-src
log "MODS OS is ready. Enter with: proot-distro login $name"
