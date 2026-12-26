 #!/usr/bin/env bash
# Download and verify the official Arch Linux ARM generic tarball.

ALARM_URL="${ALARM_URL:-http://os.archlinuxarm.org/os/ArchLinuxARM-aarch64-latest.tar.gz}"
# Arch Linux ARM Build System signing key
ALARM_KEY="68B3537F39A313B3E574D06777193F152BDBE6A6"

# fetch_alarm <destination-file>
fetch_alarm() {
    local out="$1" gnupg status ks ok=0
    require_cmd curl gpg
    mkdir -p "$(dirname "$out")"
    if [[ ! -f "$out" ]]; then
        log "Downloading $ALARM_URL"
        curl -fL --retry 3 -o "$out.part" "$ALARM_URL"
        mv "$out.part" "$out"
    else
        log "Using cached tarball $out"
    fi
    curl -fL --retry 3 -o "$out.sig" "$ALARM_URL.sig"

    gnupg="$(mktemp -d)"
    # HTTPS first: gpg's own keyserver client (dirmngr) often fails in Termux.
    # The source of the key does not matter: the full fingerprint is checked below.
    for ks in https://keyserver.ubuntu.com https://pgp.mit.edu; do
        if curl -fsSL --retry 2 -o "$gnupg/key.asc" "$ks/pks/lookup?op=get&options=mr&search=0x$ALARM_KEY" \
            && GNUPGHOME="$gnupg" gpg --batch --import "$gnupg/key.asc"; then ok=1; break; fi
    done
    if ((!ok)); then
        for ks in hkps://keyserver.ubuntu.com hkps://keys.openpgp.org; do
            if GNUPGHOME="$gnupg" gpg --batch --keyserver "$ks" --recv-keys "$ALARM_KEY"; then ok=1; break; fi
        done
    fi
    if ((ok)); then
        status="$(GNUPGHOME="$gnupg" gpg --batch --status-fd 1 --verify "$out.sig" "$out" 2>/dev/null || true)"
        rm -rf "$gnupg"
        grep -Eq "^\[GNUPG:\] VALIDSIG .*$ALARM_KEY" <<<"$status" \
            || die "Signature check FAILED. Delete $out and retry." 5
        log "Signature verified"
    else
        rm -rf "$gnupg"
        [[ "${MODS_ALLOW_UNVERIFIED:-0}" == 1 ]] \
            || die "Cannot fetch signing key. Retry later, or set MODS_ALLOW_UNVERIFIED=1 to accept the risk." 5
        warn "Tarball NOT verified (MODS_ALLOW_UNVERIFIED=1)"
    fi
}
