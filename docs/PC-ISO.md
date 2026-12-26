# PC ISO (x86_64)
```bash
sudo bash scripts/install-dependencies.sh
sudo bash build/build-iso.sh                  # or --desktop xfce
```
Result: `build/dist/modsos-0.1.0-x86_64.iso`. Secure Boot is not supported; disable it.

The live system logs in as root on the console. With the xfce build, run `startxfce4`.
Network: `nmtui`.

## Installing (UEFI only)
You partition and format yourself; the installer never does. **Formatting destroys data: check the
device names with `lsblk`.** Example for an EMPTY disk `/dev/sdX`:
```bash
cfdisk /dev/sdX                 # GPT: 1 GiB "EFI System", rest "Linux filesystem"
mkfs.fat -F32 /dev/sdX1
mkfs.ext4 /dev/sdX2
mount /dev/sdX2 /mnt
mount --mkdir /dev/sdX1 /mnt/boot
mods-install --check
mods-install --target /mnt --user pai --desktop none
```
Refused: non-empty target (except `home`, `lost+found`), existing kernel on the EFI partition,
LUKS/LVM root. Log: `/var/log/mods-install.log`. Test in a virtual machine first.
