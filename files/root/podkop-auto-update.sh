#!/bin/sh

LOCK="/tmp/podkop-auto-update.lock"
[ -e "$LOCK" ] && exit 0
touch "$LOCK"
trap 'rm -f "$LOCK"' EXIT

REPO_API="https://api.github.com/repos/itdoginfo/podkop/releases/latest"
INSTALL_URL="https://raw.githubusercontent.com/itdoginfo/podkop/refs/heads/main/install.sh"
INSTALLER="/tmp/podkop-install.sh"
LOG="/root/podkop-auto-update.log"
STATE="/root/podkop-auto-update.state"
BACKUP_DIR="/root/podkop-auto-update-backups"

log_msg() {
    mkdir -p "$(dirname "$LOG")"
    printf '%s %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" >> "$LOG"
    logger -t podkop-auto-update "$*"
}

normalize_version() {
    printf '%s' "$1" | sed 's/^v//; s/-r[0-9][0-9]*$//'
}

current_version() {
    /usr/bin/podkop show_version 2>/dev/null | head -1 | sed 's/[[:space:]]//g'
}

latest_version() {
    wget -q -T 30 -O - "$REPO_API" 2>/tmp/podkop-auto-update-api.err |
        tr ',' '\n' |
        sed -n 's/.*"tag_name"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' |
        head -1
}

write_state() {
    {
        echo "last_run=$(date '+%Y-%m-%d %H:%M:%S')"
        echo "current=$1"
        echo "latest=$2"
        echo "action=$3"
        echo "result=$4"
    } > "$STATE"
}

download_installer() {
    if command -v wget >/dev/null 2>&1; then
        wget -q -T 60 -O "$INSTALLER" "$INSTALL_URL"
    elif command -v curl >/dev/null 2>&1; then
        curl -fsSL --max-time 60 "$INSTALL_URL" -o "$INSTALLER"
    else
        return 1
    fi
}

do_install() {
    local current="$1" latest="$2" ts rc after
    ts="$(date '+%Y%m%d-%H%M%S')"
    mkdir -p "$BACKUP_DIR"
    uci export podkop > "$BACKUP_DIR/podkop.$ts.uci" 2>/dev/null || true
    cp /etc/sing-box/config.json "$BACKUP_DIR/sing-box-config.$ts.json" 2>/dev/null || true

    log_msg "installing Podkop update via official install.sh: current=$current latest=$latest"
    if ! download_installer; then
        log_msg "failed to download installer from $INSTALL_URL"
        write_state "$current" "$latest" "install" "download_failed"
        return 1
    fi

    sh "$INSTALLER" >> "$LOG" 2>&1
    rc=$?
    rm -f "$INSTALLER"

    after="$(current_version)"
    if [ "$rc" -eq 0 ]; then
        log_msg "installer finished successfully: before=$current after=$after latest=$latest"
        write_state "$after" "$latest" "install" "ok"
    else
        log_msg "installer failed with rc=$rc: before=$current after=$after latest=$latest"
        write_state "$after" "$latest" "install" "failed_rc_$rc"
    fi

    return "$rc"
}

main() {
    local mode current latest current_n latest_n
    mode="${1:-auto}"
    current="$(current_version)"
    latest="$(latest_version)"

    if [ -z "$latest" ]; then
        log_msg "failed to fetch latest Podkop release; api_error=$(cat /tmp/podkop-auto-update-api.err 2>/dev/null | tail -3)"
        write_state "$current" "" "$mode" "latest_fetch_failed"
        return 1
    fi

    current_n="$(normalize_version "$current")"
    latest_n="$(normalize_version "$latest")"

    if [ "$mode" = "force" ]; then
        do_install "$current" "$latest"
        return $?
    fi

    if [ "$current_n" = "$latest_n" ]; then
        log_msg "Podkop is up to date: current=$current latest=$latest"
        write_state "$current" "$latest" "$mode" "up_to_date"
        return 0
    fi

    if [ "$mode" = "check" ]; then
        log_msg "Podkop update available: current=$current latest=$latest"
        write_state "$current" "$latest" "$mode" "update_available"
        return 0
    fi

    do_install "$current" "$latest"
}

main "$@"
