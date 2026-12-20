#!/usr/bin/env bash
set -Eeuo pipefail

ROOTFS="${ROOTFS:-$PWD/out/joyeuse-rootfs}"
DIST="${DIST:-$PWD/dist/joyeuse}"
SUITE="bookworm"
MIRROR="http://deb.debian.org/debian"

fail() { echo "ROOTFS BUILD FAILED: $*" >&2; exit 1; }
[[ "$(id -u)" -eq 0 ]] || fail "run this script as root"
command -v debootstrap >/dev/null || fail "debootstrap is required"
command -v zstd >/dev/null || fail "zstd is required"
[[ -x /usr/bin/qemu-aarch64-static ]] || fail "qemu-aarch64-static is required"
[[ -d config/includes.chroot/usr/share/rassvet ]] || fail "Rassvet shell sources are missing"

rm -rf "$ROOTFS" "$DIST"
mkdir -p "$ROOTFS" "$DIST"

debootstrap --foreign --arch=arm64 --variant=minbase "$SUITE" "$ROOTFS" "$MIRROR"
install -D /usr/bin/qemu-aarch64-static "$ROOTFS/usr/bin/qemu-aarch64-static"
chroot "$ROOTFS" /debootstrap/debootstrap --second-stage

cat > "$ROOTFS/etc/apt/sources.list" <<EOF
deb $MIRROR $SUITE main
deb http://security.debian.org/debian-security ${SUITE}-security main
deb $MIRROR ${SUITE}-updates main
EOF

chroot "$ROOTFS" apt-get update
chroot "$ROOTFS" env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
  systemd systemd-sysv systemd-timesyncd dbus dbus-user-session polkitd \
  sudo passwd locales keyboard-configuration console-setup \
  network-manager iproute2 iputils-ping curl wget ca-certificates \
  weston wayland-protocols libwayland-client0 libwayland-cursor0 \
  libwayland-egl1 libwayland-server0 mesa-utils fonts-dejavu-core \
  qt6-wayland qml-qt6 qml6-module-qtquick qml6-module-qtquick-controls \
  qml6-module-qtquick-layouts qml6-module-qtquick-window qml6-module-qtqml \
  qml6-module-qtqml-workerscript \
  pipewire pipewire-pulse wireplumber alsa-utils \
  kmod udev util-linux nano less

# Install the same first-party shell source used by the desktop alpha.
install -D -m 0644 config/includes.chroot/usr/share/rassvet/Shell.qml \
  "$ROOTFS/usr/share/rassvet/Shell.qml"
install -D -m 0755 config/includes.chroot/usr/local/bin/start-rassvet \
  "$ROOTFS/usr/local/bin/start-rassvet"

cat > "$ROOTFS/usr/lib/os-release" <<'EOF'
NAME="Рассвет ОС"
PRETTY_NAME="Рассвет ОС 0.1.0-alpha (joyeuse)"
ID=rassvet
ID_LIKE=debian
VERSION="0.1.0-alpha"
VERSION_ID="0.1.0"
VERSION_CODENAME=alpha
HOME_URL="https://github.com/NikolasConnor/Rassvet-OS"
EOF
ln -sfn ../usr/lib/os-release "$ROOTFS/etc/os-release"
printf 'rassvet-joyeuse\n' > "$ROOTFS/etc/hostname"
cat > "$ROOTFS/etc/issue" <<'EOF'
Рассвет ОС 0.1.0-alpha — ARM64 / joyeuse
Техническая сборка для bring-up, не готова к загрузке на устройство.
EOF
cat > "$ROOTFS/etc/rassvet-release" <<'EOF'
name=Рассвет ОС
version=0.1.0-alpha
architecture=arm64
device=joyeuse
stage=rootfs-bring-up
bootable=false
EOF

echo 'ru_RU.UTF-8 UTF-8' > "$ROOTFS/etc/locale.gen"
chroot "$ROOTFS" locale-gen
printf 'LANG=ru_RU.UTF-8\n' > "$ROOTFS/etc/default/locale"
cat > "$ROOTFS/etc/default/keyboard" <<'EOF'
XKBMODEL="pc105"
XKBLAYOUT="us,ru"
XKBVARIANT=""
XKBOPTIONS="grp:alt_shift_toggle"
BACKSPACE="guess"
EOF

for group in audio video render input netdev sudo; do
  chroot "$ROOTFS" groupadd --system "$group" 2>/dev/null || true
done
chroot "$ROOTFS" useradd --create-home --shell /bin/bash --groups audio,video,render,input,netdev,sudo rassvet
chroot "$ROOTFS" passwd --lock rassvet
chroot "$ROOTFS" passwd --lock root
chroot "$ROOTFS" systemctl enable NetworkManager
chroot "$ROOTFS" systemctl enable systemd-timesyncd

# Sanity checks against the actual ARM64 root filesystem.
test -x "$ROOTFS/usr/lib/systemd/systemd"
test -x "$ROOTFS/usr/bin/weston"
test -x "$ROOTFS/usr/lib/qt6/bin/qml"
test -s "$ROOTFS/usr/share/rassvet/Shell.qml"
test -s "$ROOTFS/usr/local/bin/start-rassvet"
grep -q '^ID=rassvet
tar --numeric-owner --xattrs --acls -C "$ROOTFS" -I 'zstd -T0 -10' \
  -cf "$DIST/rassvet-joyeuse-rootfs-arm64.tar.zst" .
sha256sum "$DIST/rassvet-joyeuse-rootfs-arm64.tar.zst" > "$DIST/SHA256SUMS"
cat > "$DIST/BUILD-INFO.txt" <<EOF
Рассвет ОС 0.1.0-alpha — ARM64 root filesystem
Device target: Xiaomi Redmi Note 9 Pro (joyeuse), Qualcomm SM7125
Base: Debian Bookworm arm64
Init: systemd
UI runtime: Qt 6 / QML / Weston
Contents: ARM64 root filesystem and first-party Rassvet shell
Kernel: NOT INCLUDED (separate kernel artifact)
Initramfs: NOT INCLUDED
Android boot image / vendor_boot / DTBO: NOT INCLUDED
Status: ROOTFS BRING-UP ARTIFACT ONLY — NOT BOOTABLE, NOT FLASHABLE
Do not use fastboot flash or write any device partition with this artifact.
EOF
echo "ARM64 ROOTFS BUILD PASSED"
 "$ROOTFS/usr/lib/os-release"
grep -q '^LANG=ru_RU.UTF-8
tar --numeric-owner --xattrs --acls -C "$ROOTFS" -I 'zstd -T0 -10' \
  -cf "$DIST/rassvet-joyeuse-rootfs-arm64.tar.zst" .
sha256sum "$DIST/rassvet-joyeuse-rootfs-arm64.tar.zst" > "$DIST/SHA256SUMS"
cat > "$DIST/BUILD-INFO.txt" <<EOF
Рассвет ОС 0.1.0-alpha — ARM64 root filesystem
Device target: Xiaomi Redmi Note 9 Pro (joyeuse), Qualcomm SM7125
Base: Debian Bookworm arm64
Init: systemd
UI runtime: Qt 6 / QML / Weston
Contents: ARM64 root filesystem and first-party Rassvet shell
Kernel: NOT INCLUDED (separate kernel artifact)
Initramfs: NOT INCLUDED
Android boot image / vendor_boot / DTBO: NOT INCLUDED
Status: ROOTFS BRING-UP ARTIFACT ONLY — NOT BOOTABLE, NOT FLASHABLE
Do not use fastboot flash or write any device partition with this artifact.
EOF
echo "ARM64 ROOTFS BUILD PASSED"
 "$ROOTFS/etc/default/locale"
chroot "$ROOTFS" dpkg --print-architecture | grep -qx arm64

# Remove build-only emulator and transient machine-specific state.
rm -f "$ROOTFS/usr/bin/qemu-aarch64-static"
rm -f "$ROOTFS/etc/ssh/ssh_host_"* 2>/dev/null || true
: > "$ROOTFS/etc/machine-id"
rm -f "$ROOTFS/var/lib/dbus/machine-id"
ln -s /etc/machine-id "$ROOTFS/var/lib/dbus/machine-id"
rm -rf "$ROOTFS/var/lib/apt/lists/"* "$ROOTFS/var/cache/apt/archives/"*.deb
find "$ROOTFS/var/log" -type f -exec sh -c ': > "$1"' _ {} \;

tar --numeric-owner --xattrs --acls -C "$ROOTFS" -I 'zstd -T0 -10' \
  -cf "$DIST/rassvet-joyeuse-rootfs-arm64.tar.zst" .
sha256sum "$DIST/rassvet-joyeuse-rootfs-arm64.tar.zst" > "$DIST/SHA256SUMS"
cat > "$DIST/BUILD-INFO.txt" <<EOF
Рассвет ОС 0.1.0-alpha — ARM64 root filesystem
Device target: Xiaomi Redmi Note 9 Pro (joyeuse), Qualcomm SM7125
Base: Debian Bookworm arm64
Init: systemd
UI runtime: Qt 6 / QML / Weston
Contents: ARM64 root filesystem and first-party Rassvet shell
Kernel: NOT INCLUDED (separate kernel artifact)
Initramfs: NOT INCLUDED
Android boot image / vendor_boot / DTBO: NOT INCLUDED
Status: ROOTFS BRING-UP ARTIFACT ONLY — NOT BOOTABLE, NOT FLASHABLE
Do not use fastboot flash or write any device partition with this artifact.
EOF
echo "ARM64 ROOTFS BUILD PASSED"
