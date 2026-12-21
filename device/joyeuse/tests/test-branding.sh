#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/rootfs/etc" "$TMP/rootfs/usr/bin"
printf '#!/bin/sh\\nexit 0\\n' > "$TMP/rootfs/usr/bin/dconf"
chmod +x "$TMP/rootfs/usr/bin/dconf"
cat > "$TMP/rootfs/etc/os-release" <<'EOF'
NAME="Ubuntu"
VERSION="24.04 LTS (Noble Numbat)"
ID=ubuntu
ID_LIKE=debian
VERSION_ID="24.04"
PRETTY_NAME="Ubuntu 24.04 LTS"
UBUNTU_CODENAME=noble
EOF
bash "$ROOT/device/joyeuse/apply-rassvet-branding.sh" "$TMP/rootfs" "0.1.0-alpha"
grep -Fx 'NAME="Рассвет ОС"' "$TMP/rootfs/etc/os-release"
grep -Fx 'PRETTY_NAME="Рассвет ОС 0.1.0-alpha (Ubuntu Touch 24.04 / Halium 12)"' "$TMP/rootfs/etc/os-release"
grep -Fx 'ID=ubuntu' "$TMP/rootfs/etc/os-release"
grep -Fx 'ID_LIKE=debian' "$TMP/rootfs/etc/os-release"
grep -Fx 'UBUNTU_CODENAME=noble' "$TMP/rootfs/etc/os-release"
grep -q '^Рассвет ОС 0.1.0-alpha$' "$TMP/rootfs/etc/issue"
test -x "$TMP/rootfs/usr/local/bin/rassvet-about"
test -s "$TMP/rootfs/usr/share/rassvet/rassvet-mark.svg"
test -s "$TMP/rootfs/usr/share/backgrounds/rassvet/rassvet-wallpaper.svg"
grep -qx 'system-db:local' "$TMP/rootfs/etc/dconf/profile/user"
grep -q "picture-uri='file:///usr/share/backgrounds/rassvet/rassvet-wallpaper.svg'" "$TMP/rootfs/etc/dconf/db/local.d/00-rassvet"
test -s "$TMP/rootfs/etc/systemd/system/rassvet-dconf-update.service"
test -L "$TMP/rootfs/etc/systemd/system/multi-user.target.wants/rassvet-dconf-update.service"
echo "Rassvet branding tests passed."
