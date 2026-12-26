#!/usr/bin/env bash
# Build the MODS OS ARM64 rootfs on a native aarch64 Linux host (root required).
# On Android/Termux use scripts/setup-termux.sh instead.
source "$(dirname "$0")/../scripts/lib/common.sh"
source "$MODS_SRC/scripts/lib/alarm.sh"

[[ "${1:-}" == -h || "${1:-}" == --help ]] && { echo "usage: sudo bash build/build-rootfs.sh"; exit 0; }
(($# == 0)) || die "unknown argument: $1" 2
[[ "$(detect_env)" == linux ]] || die "In Termux use: bash scripts/setup-termux.sh" 4
[[ "$(uname -m)" == aarch64 ]] || die "Needs a native aarch64 host (e.g. GitHub ubuntu-24.04-arm)" 4
((EUID == 0)) || die "Run as root (sudo)" 4
require_cmd bsdtar tar chroot mount umount mountpoint sha256sum

start_log build-rootfs
work="$MODS_SRC/build/work/aarch64"
root="$work/rootfs"
dist="$MODS_SRC/build/dist"
tarball="$MODS_SRC/build/cache/ArchLinuxARM-aarch64-latest.tar.gz"
out="$dist/modsos-$MODS_VERSION-aarch64-rootfs.tar.gz"

cleanup() {
    local m
    for m in "$root/opt/mods-src" "$root/dev" "$root/sys" "$root/proc" "$root"; do
        if mountpoint -q "$m" 2>/dev/null; then umount -R "$m" || umount -Rl "$m"; fi
    done
}
trap cleanup EXIT

# Never delete a tree that still has something mounted inside it
if grep -qF " $work" /proc/self/mounts; then die "Mounts left under $work; unmount them first"; fi
rm -rf -- "$work"
mkdir -p "$root" "$dist"

fetch_alarm "$tarball"
log "Extracting rootfs"
bsdtar -xpf "$tarball" -C "$root"

mount --bind "$root" "$root"
mount --make-rprivate "$root"
mount -t proc proc "$root/proc"
mount --rbind /sys "$root/sys"; mount --make-rslave "$root/sys"
mount --rbind /dev "$root/dev"; mount --make-rslave "$root/dev"
mkdir -p "$root/opt/mods-src"
mount --bind "$MODS_SRC" "$root/opt/mods-src"
mount -o remount,bind,ro "$root/opt/mods-src"

# Temporary DNS for the build; the original file or symlink is restored afterwards
mv "$root/etc/resolv.conf" "$work/resolv.conf.orig"
cp -L /etc/resolv.conf "$root/etc/resolv.conf"

chroot "$root" /usr/bin/env -i PATH=/usr/bin HOME=/root TERM=dumb \
    bash /opt/mods-src/rootfs/provision.sh /opt/mods-src

rm -f "$root/etc/resolv.conf"
mv "$work/resolv.conf.orig" "$root/etc/resolv.conf"
# Stop keyring agents still running inside the chroot
chroot "$root" gpgconf --homedir /etc/pacman.d/gnupg --kill all || true
# Unique data must not be shipped: package cache, machine-id, private signing key
rm -rf "$root"/var/cache/pacman/pkg/* "$root/etc/pacman.d/gnupg" "$root"/var/log/pacman.log
: > "$root/etc/machine-id"

umount "$root/opt/mods-src"; rmdir "$root/opt/mods-src"
for m in dev sys proc; do umount -R "$root/$m" || umount -Rl "$root/$m"; done

log "Exporting $out"
tar --numeric-owner --xattrs --acls --one-file-system -C "$root" -czpf "$out" .
(cd "$dist" && sha256sum "$(basename "$out")" > "$(basename "$out").sha256")
log "Done: $out"
