#!/usr/bin/env bash
# Remove build output. --all also removes the download cache.
source "$(dirname "$0")/lib/common.sh"
all=0
case "${1:-}" in
    "") ;;
    --all) all=1 ;;
    -h|--help) echo "usage: bash scripts/clean-build.sh [--all]"; exit 0 ;;
    *) die "unknown argument: $1" 2 ;;
esac
if grep -qF " $MODS_SRC/build/" /proc/self/mounts; then
    die "Something is still mounted under build/. Unmount it (or reboot) before cleaning."
fi
rm -rf -- "$MODS_SRC/build/work" "$MODS_SRC/build/dist" "$MODS_SRC/build/logs"
((all)) && rm -rf -- "$MODS_SRC/build/cache"
log "Clean complete"
