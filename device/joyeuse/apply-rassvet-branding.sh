#!/usr/bin/env bash
set -Eeuo pipefail
ROOTFS="${1:?Usage: apply-rassvet-branding.sh ROOTFS VERSION}"
VERSION="${2:?Usage: apply-rassvet-branding.sh ROOTFS VERSION}"
DEVICE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
test -d "$ROOTFS/etc"
test -f "$ROOTFS/etc/os-release"
install -D -m 0644 "$DEVICE_DIR/rootfs-overlay/etc/rassvet-release" "$ROOTFS/etc/rassvet-release"
install -D -m 0644 "$DEVICE_DIR/rootfs-overlay/usr/share/rassvet/brand.json" "$ROOTFS/usr/share/rassvet/brand.json"
install -D -m 0644 "$DEVICE_DIR/rootfs-overlay/usr/share/rassvet/rassvet-mark.svg" "$ROOTFS/usr/share/rassvet/rassvet-mark.svg"
install -D -m 0644 "$DEVICE_DIR/rootfs-overlay/usr/share/rassvet/IDENTITY.txt" "$ROOTFS/usr/share/rassvet/IDENTITY.txt"
install -D -m 0644 "$DEVICE_DIR/rootfs-overlay/usr/share/rassvet/rassvet-wallpaper.svg" "$ROOTFS/usr/share/backgrounds/rassvet/rassvet-wallpaper.svg"

# Give the first user session a Rassvet wallpaper without replacing Lomiri.
mkdir -p "$ROOTFS/etc/dconf/profile" "$ROOTFS/etc/dconf/db/local.d"
if [ ! -f "$ROOTFS/etc/dconf/profile/user" ]; then
  printf '%s\n' 'user-db:user' > "$ROOTFS/etc/dconf/profile/user"
fi
if ! grep -qx 'system-db:local' "$ROOTFS/etc/dconf/profile/user"; then
  printf '%s\n' 'system-db:local' >> "$ROOTFS/etc/dconf/profile/user"
fi
cat > "$ROOTFS/etc/dconf/db/local.d/00-rassvet" <<'EOF'
[org/gnome/desktop/background]
picture-uri='file:///usr/share/backgrounds/rassvet/rassvet-wallpaper.svg'
picture-uri-dark='file:///usr/share/backgrounds/rassvet/rassvet-wallpaper.svg'
picture-options='zoom'
EOF
if [ -x "$ROOTFS/usr/bin/dconf" ]; then
  mkdir -p "$ROOTFS/etc/systemd/system/multi-user.target.wants"
  cat > "$ROOTFS/etc/systemd/system/rassvet-dconf-update.service" <<'EOF'
[Unit]
Description=Compile Рассвет ОС desktop defaults
After=local-fs.target
Before=graphical.target
ConditionPathExists=/etc/dconf/db/local.d/00-rassvet
ConditionPathExists=/usr/bin/dconf

[Service]
Type=oneshot
ExecStart=/usr/bin/dconf update
RemainAfterExit=yes

[Install]
WantedBy=multi-user.target
EOF
  ln -sfn ../rassvet-dconf-update.service "$ROOTFS/etc/systemd/system/multi-user.target.wants/rassvet-dconf-update.service"
fi

# Preserve Ubuntu's machine-readable ID for Halium and package compatibility.
awk -v name='NAME="Рассвет ОС"' \
    -v pretty='PRETTY_NAME="Рассвет ОС '"$VERSION"' (Ubuntu Touch 24.04 / Halium 12)"' \
    -v version='VERSION="Рассвет ОС '"$VERSION"'"' '
  /^NAME=/ { print name; seen_name=1; next }
  /^PRETTY_NAME=/ { print pretty; seen_pretty=1; next }
  /^VERSION=/ { print version; seen_version=1; next }
  { print }
  END { if (!seen_name) print name; if (!seen_pretty) print pretty; if (!seen_version) print version }
' "$ROOTFS/etc/os-release" > "$ROOTFS/etc/os-release.rassvet"
cat "$ROOTFS/etc/os-release.rassvet" > "$ROOTFS/etc/os-release"
rm "$ROOTFS/etc/os-release.rassvet"
if [ -f "$ROOTFS/etc/lsb-release" ]; then
  awk -v desc='DISTRIB_DESCRIPTION="Рассвет ОС '"$VERSION"'"' '
    /^DISTRIB_DESCRIPTION=/ { print desc; seen=1; next }
    { print }
    END { if (!seen) print desc }
  ' "$ROOTFS/etc/lsb-release" > "$ROOTFS/etc/lsb-release.rassvet"
  cat "$ROOTFS/etc/lsb-release.rassvet" > "$ROOTFS/etc/lsb-release"
  rm "$ROOTFS/etc/lsb-release.rassvet"
fi
install -D -m 0644 /dev/stdin "$ROOTFS/etc/issue" <<EOF
Рассвет ОС $VERSION
Xiaomi Redmi Note 9 Pro Global (joyeuse)
EOF
install -D -m 0644 /dev/stdin "$ROOTFS/etc/issue.net" <<EOF
Рассвет ОС $VERSION
EOF
install -D -m 0644 /dev/stdin "$ROOTFS/etc/motd.d/10-rassvet" <<EOF
Рассвет ОС $VERSION
Мобильная система для Xiaomi Redmi Note 9 Pro (joyeuse).
EOF
install -D -m 0755 /dev/stdin "$ROOTFS/usr/local/bin/rassvet-about" <<'EOF'
#!/bin/sh
printf '%s\n' 'Рассвет ОС'
cat /etc/rassvet-release
printf '\n%s\n' 'Аппаратная платформа: Halium 12'
printf '%s\n' 'Пользовательская среда: Ubuntu Touch 24.04'
EOF
printf 'Rassvet OS %s identity overlay applied. Ubuntu compatibility ID remains unchanged.\n' "$VERSION"
