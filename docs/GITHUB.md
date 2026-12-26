# GitHub Actions
Push from Termux (keeps the `.github` folder and executable bits, unlike web upload):
```bash
cd MODS-OS
git init -b main
git add .
git commit -m "MODS OS 0.1.0"
git remote add origin https://github.com/USER/MODS-OS.git
git push -u origin main
```
When git asks for a password, use a personal access token with repository contents and
workflows write access. Never put it in a file.

- Every push/PR: validation and tests.
- Push to `main` or manual run: ARM64 rootfs and x86_64 ISO, downloadable as artifacts.
- Release: `git tag v0.1.0 && git push origin v0.1.0` (tag must match `VERSION`).

The ARM64 job uses `ubuntu-24.04-arm` (free for public repos; private repos depend on your plan).
GitHub limits each release file to 2 GiB, which matters for large desktop ISOs.
