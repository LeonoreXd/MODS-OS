#!/usr/bin/env bash
# Export the Termux container as a proot-distro backup (load with: proot-distro restore FILE).
source "$(dirname "$0")/lib/common.sh"
name="${MODS_CONTAINER:-modsos}"
[[ "$(detect_env)" == termux ]] || die "Run this from the Termux shell" 4
require_cmd proot-distro sha256sum
dist="$MODS_SRC/build/dist"; mkdir -p "$dist"
out="${1:-$dist/modsos-$MODS_VERSION-termux-backup-$(date +%Y%m%d-%H%M%S).tar.gz}"
[[ ! -e "$out" ]] || die "Refusing to overwrite $out"
warn "The backup contains everything in the container (accounts, keys, your files). Do not publish it."
proot-distro backup "$name" --output "$out"
(cd "$(dirname "$out")" && sha256sum "$(basename "$out")" > "$(basename "$out").sha256")
log "Exported: $out"
