# ARM64 configuration
ARM64 is a rootfs for proot/containers, not a bootable image. No kernel, bootloader or
systemd services are enabled. Package set: `packages/common.txt` + `packages/aarch64.txt`.
Provisioning steps: `rootfs/provision.sh`.
