#!/usr/bin/env bash
# Build the MODS OS x86_64 live ISO with Archiso. Base profile = upstream "releng",
# copied at build time and patched in build/work (the system copy is never modified).
source "$(dirname "$0")/../scripts/lib/common.sh"

usage() { echo "usage: sudo bash build/build-iso.sh [--desktop none|xfce] [--prepare-only]"; }
desktop=none; prepare_only=0
while (($#)); do
    case "$1" in
        --desktop) desktop="${2:-}"; shift 2 || die "--desktop needs a value" 2 ;;
        --prepare-only) prepare_only=1; shift ;;
        -h|--help) usage; exit 0 ;;
        *) usage >&2; die "unknown argument: $1" 2 ;;
    esac
done
[[ "$desktop" == none || "$desktop" == xfce ]] || die "desktop must be none or xfce" 2

releng="${RELENG_DIR:-/usr/share/archiso/configs/releng}"
work="${MODS_ISO_WORK:-$MODS_SRC/build/work/x86_64}"
profile="$work/profile"
dist="$MODS_SRC/build/dist"
if ((!prepare_only)); then
    [[ "$(uname -m)" == x86_64 ]] || die "ISO builds need an x86_64 Arch host (not Termux)" 4
    ((EUID == 0)) || die "Run as root" 4
    require_cmd mkarchiso sha256sum
    start_log build-iso
fi
[[ -f "$releng/profiledef.sh" ]] || die "releng profile not found at $releng (install archiso)" 3

if grep -qF " $work" /proc/self/mounts; then die "Mounts left under $work; unmount them first"; fi
rm -rf -- "$work"
mkdir -p "$profile" "$dist"
cp -a "$releng/." "$profile/"
air="$profile/airootfs"

log "Adding packages (desktop: $desktop)"
lists=("$MODS_SRC/packages/common.txt" "$MODS_SRC/packages/x86_64.txt")
[[ "$desktop" == xfce ]] && lists+=("$MODS_SRC/packages/desktop-xfce.txt")
{ cat "$profile/packages.x86_64"; echo; read_packages "${lists[@]}"; } > "$work/pkgs"
read_packages "$work/pkgs" > "$profile/packages.x86_64"

log "Copying overlays"
mkdir -p "$air/usr/share/mods" "$air/usr/local/bin"
cp -r "$MODS_SRC/rootfs/overlay/." "$air/"
cp -r "$MODS_SRC/configs/x86_64/airootfs/." "$air/"
# Payload used by the installer on the live system
cp -r "$MODS_SRC/rootfs/overlay" "$air/usr/share/mods/overlay"
cp -r "$MODS_SRC/packages" "$air/usr/share/mods/packages"
cp "$MODS_SRC/installer/mods-install" "$air/usr/local/bin/mods-install"

log "Switching live networking to NetworkManager"
units="$air/etc/systemd/system"
if [[ -d "$units" ]]; then
    find "$units" \( -name 'systemd-networkd*' -o -name 'iwd.service' -o -name 'dbus-org.freedesktop.network1.service' \) -exec rm -rf {} +
fi
mkdir -p "$units/multi-user.target.wants"
ln -sfn /usr/lib/systemd/system/NetworkManager.service "$units/multi-user.target.wants/NetworkManager.service"

log "Applying boot branding"
for d in efiboot grub syslinux; do
    [[ -d "$profile/$d" ]] || continue
    find "$profile/$d" -type f \( -name '*.conf' -o -name '*.cfg' \) \
        -exec sed -i -e 's/Arch Linux install medium/MODS OS live/g' -e 's/Arch Linux/MODS OS/g' {} +
done
[[ -d "$profile/syslinux" ]] && cp "$MODS_SRC/branding/splash.png" "$profile/syslinux/splash.png"

log "Patching profiledef.sh"
cat >> "$profile/profiledef.sh" <<PROFILE

# --- MODS OS overrides ---
iso_name="modsos"
iso_label="MODSOS_\$(date +%Y%m)"
iso_publisher="LeonoreMods"
iso_application="MODS OS live/install medium"
iso_version="$MODS_VERSION"
file_permissions["/usr/bin/mods"]="0:0:755"
file_permissions["/usr/bin/mods-tools"]="0:0:755"
file_permissions["/usr/lib/mods/apply-branding"]="0:0:755"
file_permissions["/usr/local/bin/mods-install"]="0:0:755"
file_permissions["/etc/sudoers.d/10-mods-wheel"]="0:0:440"
PROFILE
bash -n "$profile/profiledef.sh"

if ((prepare_only)); then log "Profile prepared at $profile"; exit 0; fi
log "Running mkarchiso"
mkarchiso -v -w "$work/mkarchiso" -o "$dist" "$profile"
iso="$dist/modsos-$MODS_VERSION-x86_64.iso"
[[ -s "$iso" ]] || die "Expected ISO not found: $iso" 5
grep -qx 'ID=modsos' "$work/mkarchiso/x86_64/airootfs/etc/os-release" \
    || die "Branding hook did not run inside the ISO" 5
(cd "$dist" && sha256sum "$(basename "$iso")" > "$(basename "$iso").sha256")
log "Done: $iso"
