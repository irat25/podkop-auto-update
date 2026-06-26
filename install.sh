#!/bin/sh
set -eu

REPO_RAW="https://raw.githubusercontent.com/irat25/podkop-auto-update/main"
SCRIPT="/root/podkop-auto-update.sh"
HELPER="/usr/libexec/podkop-auto-update-luci"
CRON="/etc/crontabs/root"
CRON_LINE="*/30 * * * * /root/podkop-auto-update.sh"

download() {
    local url="$1" dst="$2"
    if command -v wget >/dev/null 2>&1; then
        wget -q -T 60 -O "$dst" "$url"
    elif command -v curl >/dev/null 2>&1; then
        curl -fsSL --max-time 60 "$url" -o "$dst"
    else
        echo "ERROR: wget or curl is required" >&2
        exit 1
    fi
}

mkdir -p /root /usr/libexec

download "$REPO_RAW/files/root/podkop-auto-update.sh" "$SCRIPT"
download "$REPO_RAW/files/usr/libexec/podkop-auto-update-luci" "$HELPER"
chmod +x "$SCRIPT" "$HELPER"

touch "$CRON"
grep -v '/root/podkop-auto-update.sh' "$CRON" > /tmp/podkop-auto-update-cron
printf '%s\n' "$CRON_LINE" >> /tmp/podkop-auto-update-cron
cat /tmp/podkop-auto-update-cron > "$CRON"
rm -f /tmp/podkop-auto-update-cron

/etc/init.d/cron restart >/dev/null 2>&1 || true

echo "Podkop Auto Update installed."
echo "Cron: $CRON_LINE"
echo "Status: /usr/libexec/podkop-auto-update-luci status"
