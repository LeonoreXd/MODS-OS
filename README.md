# MODS OS 0.1.0
**Your System. Your Rules.** — Arch-based distribution by LeonoreMods.

| Target | Output | Built where |
|---|---|---|
| ARM64 | rootfs for proot (not bootable) | Termux, or an aarch64 Linux / GitHub runner |
| x86_64 | live ISO + installer | x86_64 Arch, or GitHub Actions |

## Quick start (Termux, no root)
```bash
bash scripts/setup-termux.sh
proot-distro login modsos
mods info
```

## Commands
| Script | Purpose |
|---|---|
| `scripts/setup-termux.sh` | install MODS OS in Termux |
| `scripts/export-rootfs.sh` | back up the Termux container |
| `scripts/install-dependencies.sh` | build tools (Termux, Arch, Ubuntu) |
| `build/build-rootfs.sh` | ARM64 rootfs tarball (root, aarch64) |
| `build/build-iso.sh` | x86_64 ISO (root, Arch) |
| `scripts/validate-project.sh` | static checks |
| `tests/run-tests.sh` | behaviour tests |
| `scripts/clean-build.sh` | remove build output |

Exit codes: 0 ok, 1 error, 2 bad usage, 3 missing dependency, 4 wrong environment, 5 verification failed.
Logs: `build/logs/`. Output: `build/dist/`.

## Inside MODS OS
`mods help` — info, update, check, install, remove, search, user add, net, doctor.

## Docs
- [Termux](docs/TERMUX.md)
- [PC ISO and installer](docs/PC-ISO.md)
- [GitHub Actions and releases](docs/GITHUB.md)
- [Test status](docs/TESTING.md)
