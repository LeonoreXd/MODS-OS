#!/usr/bin/env bash
# Behaviour tests that run on any Linux without root or network.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
pass=0 fail=0
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
t() { # t <expected-exit> <name> <command...>
    local want="$1" name="$2" rc=0; shift 2
    "$@" >"$tmp/out" 2>&1 || rc=$?
    if ((rc == want)); then echo "PASS  $name"; pass=$((pass+1))
    else echo "FAIL  $name (exit $rc, want $want)"; sed 's/^/      /' "$tmp/out"; fail=$((fail+1)); fi
}

# Branding and CLI against a fake root
root="$tmp/root"; mkdir -p "$root/etc" "$root/usr/lib"
cp -r rootfs/overlay/. "$root/"
echo 'ID=arch' > "$root/usr/lib/os-release"
ln -s ../usr/lib/os-release "$root/etc/os-release"
t 0 "apply-branding runs" env MODS_ROOT="$root" bash rootfs/overlay/usr/lib/mods/apply-branding
t 0 "os-release is MODS OS" grep -qx 'ID=modsos' "$root/etc/os-release"
t 0 "upstream os-release untouched" grep -qx 'ID=arch' "$root/usr/lib/os-release"
t 0 "apply-branding is repeatable" env MODS_ROOT="$root" bash rootfs/overlay/usr/lib/mods/apply-branding
m=rootfs/overlay/usr/bin/mods
t 0 "mods help" bash $m help
t 0 "mods version" env MODS_ROOT="$root" bash $m version
t 0 "mods info" env MODS_ROOT="$root" bash $m info
t 2 "mods rejects unknown command" bash $m nope
t 2 "mods user rejects bad name" bash $m user add 'Bad Name'

i=installer/mods-install
t 0 "installer help" bash $i --help
t 2 "installer needs arguments" bash $i
t 2 "installer rejects target /" bash $i --target / --user pai
t 2 "installer rejects root as user" bash $i --target /mnt --user root
t 2 "installer rejects bad desktop" bash $i --target /mnt --user pai --desktop kde
t 0 "installer dry run" bash $i --target /mnt --user pai --dry-run
t 1 "installer has no partition/format commands" grep -Eq '^[^#]*\b(mkfs(\.[a-z0-9]+)?|fdisk|sfdisk|sgdisk|parted|wipefs|dd) ' $i

w="$tmp/iso"
t 0 "ISO profile prepares" env RELENG_DIR="$PWD/tests/fixtures/releng" MODS_ISO_WORK="$w" bash build/build-iso.sh --prepare-only --desktop xfce
p="$w/profile"
t 0 "boot entry rebranded" grep -q 'MODS OS live' "$p/efiboot/loader/entries/01.conf"
t 1 "systemd-networkd removed" test -e "$p/airootfs/etc/systemd/system/multi-user.target.wants/systemd-networkd.service"
t 0 "NetworkManager enabled" test -L "$p/airootfs/etc/systemd/system/multi-user.target.wants/NetworkManager.service"
t 0 "desktop packages added" grep -qx xfce4 "$p/packages.x86_64"
t 1 "no duplicate packages" bash -c "sort '$p/packages.x86_64' | uniq -d | grep -q ."
t 0 "profiledef overrides apply" bash -c "source '$p/profiledef.sh'; [[ \$iso_name == modsos && \${file_permissions[/usr/bin/mods]} == 0:0:755 ]]"
t 0 "installer payload in ISO" test -f "$p/airootfs/usr/share/mods/overlay/usr/bin/mods"
t 2 "build-iso rejects bad desktop" bash build/build-iso.sh --desktop kde
t 2 "clean-build rejects bad flag" bash scripts/clean-build.sh --nope

echo "Result: $pass passed, $fail failed"
((fail == 0))
