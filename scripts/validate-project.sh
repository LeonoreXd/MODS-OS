#!/usr/bin/env bash
# Static validation. --strict fails if ShellCheck is not installed.
source "$(dirname "$0")/lib/common.sh"
strict=0
case "${1:-}" in
    "") ;;
    --strict) strict=1 ;;
    -h|--help) echo "usage: bash scripts/validate-project.sh [--strict]"; exit 0 ;;
    *) die "unknown argument: $1" 2 ;;
esac
cd "$MODS_SRC" || exit 1
fail=0
ok() { echo "PASS  $1"; }
no() { echo "FAIL  $1"; fail=1; }

required=(README.md LICENSE .gitignore VERSION THIRD_PARTY.md
  build/build-rootfs.sh build/build-iso.sh rootfs/provision.sh installer/mods-install
  scripts/setup-termux.sh scripts/install-dependencies.sh scripts/validate-project.sh
  scripts/clean-build.sh scripts/export-rootfs.sh scripts/lib/common.sh scripts/lib/alarm.sh
  packages/common.txt packages/aarch64.txt packages/x86_64.txt packages/desktop-xfce.txt
  branding/splash.png branding/logo.svg .github/workflows/build.yml tests/run-tests.sh
  rootfs/overlay/usr/bin/mods rootfs/overlay/usr/lib/mods/apply-branding
  rootfs/overlay/usr/share/mods/os-release docs/TERMUX.md docs/PC-ISO.md docs/GITHUB.md docs/TESTING.md)
m=0; for f in "${required[@]}"; do [[ -s "$f" ]] || { echo "  missing: $f"; m=1; }; done
((m)) && no "required files" || ok "required files (${#required[@]})"

mapfile -t shells < <({ find build scripts tests rootfs installer \( -path build/work -o -path tests/fixtures \) -prune -o -type f -print \
    | while read -r f; do head -n1 "$f" 2>/dev/null | grep -aq '^#!.*bash' && echo "$f"; done; } | sort)
m=0; for f in "${shells[@]}"; do
    bash -n "$f" || m=1
    [[ -x "$f" ]] || { echo "  not executable: $f"; m=1; }
done
((m)) && no "bash syntax and exec bits" || ok "bash syntax and exec bits (${#shells[@]} scripts)"

if command -v shellcheck >/dev/null; then
    shellcheck -S warning -e SC1091 "${shells[@]}" && ok shellcheck || no shellcheck
elif ((strict)); then no "shellcheck not installed"
else echo "SKIP  shellcheck not installed"; fi

# Every repo path mentioned in scripts, docs and workflows must exist
m=0
while read -r ref; do [[ -e "$ref" ]] || { echo "  broken reference: $ref"; m=1; }; done < <(
    grep -rhoE '(build|scripts|tests|docs|packages|installer|rootfs|configs|branding)/[A-Za-z0-9_./-]+\.(sh|txt|md|png|svg)' \
        README.md docs scripts build/*.sh tests/*.sh rootfs/provision.sh .github | sort -u)
((m)) && no "file references" || ok "file references"

m=0; for f in packages/*.txt; do
    d="$(sed 's/#.*//;s/[[:space:]]//g' "$f" | awk 'NF' | sort | uniq -d)"
    [[ -z "$d" ]] || { echo "  duplicate in $f: $d"; m=1; }
done
((m)) && no "package lists" || ok "package lists"

grep -q "VERSION_ID=\"$MODS_VERSION\"" rootfs/overlay/usr/share/mods/os-release \
    && ok "version consistent ($MODS_VERSION)" || no "os-release version differs from VERSION"

if command -v python3 >/dev/null && python3 -c 'import yaml' 2>/dev/null; then
    python3 -c 'import yaml,glob;[yaml.safe_load(open(f)) for f in glob.glob(".github/workflows/*.yml")]' \
        && ok "workflow YAML" || no "workflow YAML"
else echo "SKIP  workflow YAML (python3 + pyyaml not available)"; fi

if grep -rIEn --exclude-dir=work --exclude-dir=cache --exclude-dir=logs --exclude-dir=.git \
    '(ghp_[A-Za-z0-9]{30,}|github_pat_[A-Za-z0-9_]{30,}|sk-[A-Za-z0-9]{32,}|AKIA[0-9A-Z]{16}|BEGIN [A-Z ]*PRIVATE KEY)' . ; then
    no "secret scan"
else ok "secret scan"; fi

((fail)) && die "validation failed" 5
log "Validation passed"
