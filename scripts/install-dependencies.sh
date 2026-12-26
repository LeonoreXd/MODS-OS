#!/usr/bin/env bash
# Install build dependencies for Termux, Arch Linux or Debian/Ubuntu.
source "$(dirname "$0")/lib/common.sh"
env_name="$(detect_env)"
if [[ "$env_name" == termux ]]; then
    log "Installing Termux packages"
    pkg update -y
    pkg install -y proot-distro curl gnupg git zip unzip
elif command -v pacman >/dev/null; then
    ((EUID == 0)) || die "Run as root" 4
    log "Installing Arch packages"
    # Full upgrade on purpose: partial upgrades are unsupported on Arch
    pacman -Syu --noconfirm --needed archiso git curl gnupg shellcheck
elif command -v apt-get >/dev/null; then
    ((EUID == 0)) || die "Run as root (sudo)" 4
    log "Installing Debian/Ubuntu packages"
    apt-get update
    apt-get install -y libarchive-tools curl gnupg shellcheck
else
    die "Unsupported system: need pkg, pacman or apt-get" 4
fi
log "Dependencies installed"
