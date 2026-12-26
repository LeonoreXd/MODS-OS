#!/usr/bin/env bash
# Runs INSIDE an Arch Linux ARM system (chroot or proot) and turns it into MODS OS.
# Usage: provision.sh <source-dir>
set -Eeuo pipefail
src="${1:?usage: provision.sh <source-dir>}"
[[ "$(uname -m)" == aarch64 ]] || { echo "ERROR: aarch64 only" >&2; exit 4; }
[[ -f /etc/arch-release ]] || { echo "ERROR: not an Arch system" >&2; exit 4; }
source "$src/scripts/lib/common.sh"

pm() { pacman --disable-sandbox "$@"; }

# CheckSpace cannot read mount points reliably inside proot/chroot
sed -i 's/^CheckSpace/#CheckSpace/' /etc/pacman.conf

log "Initialising pacman keyring"
pacman-key --init
pacman-key --populate archlinuxarm

# A rootfs has no use for a kernel
if pacman -Qq linux-aarch64 >/dev/null 2>&1; then
    log "Removing kernel package"
    pm -Rns --noconfirm linux-aarch64 || warn "kernel removal failed, continuing"
fi

log "Upgrading base system"
pm -Syu --noconfirm
mapfile -t pkgs < <(read_packages "$src/packages/common.txt" "$src/packages/aarch64.txt")
log "Installing ${#pkgs[@]} packages"
pm -S --noconfirm --needed "${pkgs[@]}"

log "Applying MODS OS overlay"
cp -r --no-preserve=ownership "$src/rootfs/overlay/." /
chmod 755 /usr/bin/mods /usr/lib/mods/apply-branding
chmod 440 /etc/sudoers.d/10-mods-wheel
/usr/lib/mods/apply-branding
sed -i 's/^#\(en_US.UTF-8 UTF-8\)/\1/' /etc/locale.gen
locale-gen
echo 'LANG=en_US.UTF-8' > /etc/locale.conf

# The upstream tarball ships well-known default passwords (alarm/alarm, root/root)
if id alarm >/dev/null 2>&1; then userdel -r alarm || warn "could not remove user alarm"; fi
passwd -l root

[[ "$(. /etc/os-release; echo "$ID")" == modsos ]] || { echo "ERROR: branding validation failed" >&2; exit 5; }
command -v sudo nano curl >/dev/null || { echo "ERROR: package validation failed" >&2; exit 5; }
sed -i 's/^#CheckSpace/CheckSpace/' /etc/pacman.conf
log "Provisioning complete"
