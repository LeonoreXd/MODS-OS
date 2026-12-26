# Test status of the 0.1.0 source release
## Tested (offline, x86_64 Linux sandbox)
- `bash -n` on all scripts, exec bits, file references, package lists, workflow YAML parsing.
- `tests/run-tests.sh`: branding, `mods` argument handling, installer input validation and
  dry run, ISO profile patching against a **fixture**, not the real releng profile.

## NOT tested
- ShellCheck (not available when packaged; CI runs it).
- Downloading/verifying the Arch Linux ARM tarball and signing key.
- Termux setup and export on a device.
- ARM64 rootfs build.
- Real `mkarchiso` run, ISO boot, NetworkManager, desktop.
- A real installation, bootloader, user creation, update timer, pacman hook.
- GitHub Actions workflow execution and release upload.

Treat these as unverified until a CI run or device test passes, then update this file.
