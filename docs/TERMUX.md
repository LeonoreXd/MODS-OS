# Termux
Use Termux from F-Droid or GitHub, 64-bit ARM, several GB free. Needs proot-distro 5.x
(`pkg install proot-distro`).

```bash
pkg install -y unzip
unzip MODS-OS-0.1.0-source.zip && cd MODS-OS
bash scripts/setup-termux.sh
```
Keep the project inside the Termux home, not `/sdcard` (no exec permissions there).

The script downloads the official Arch Linux ARM tarball, verifies its GPG signature, installs it
as container `modsos` and runs `rootfs/provision.sh`. Re-run it safely; `--reinstall` wipes it.
The default `alarm` user is removed and the root password is locked (proot logs in without one).

Backup: `bash scripts/export-rootfs.sh`, load with `proot-distro restore FILE`.
The CI rootfs tarball installs with `proot-distro install ./modsos-0.1.0-aarch64-rootfs.tar.gz --name modsos`;
then run `mods update` once to create the pacman keyring.

## proot limitations
- No real root, kernel, systemd, services, mounts or iptables. `systemctl` does not work.
- Slower than native. pacman runs with its download sandbox disabled (`mods` does this for you;
  plain pacman needs `--disable-sandbox`).
- An ISO cannot be built here. Use GitHub Actions.
