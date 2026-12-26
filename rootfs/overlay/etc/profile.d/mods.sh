# MODS OS environment (sourced by login shells)
export EDITOR="${EDITOR:-nano}"
export PAGER="${PAGER:-less}"
# proot sessions do not run PAM, so show the MOTD here
if [ "${container:-}" = "proot-distro" ] && [ -t 1 ] && [ -r /etc/motd ]; then
    cat /etc/motd
fi
