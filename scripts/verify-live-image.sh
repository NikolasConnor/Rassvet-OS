#!/bin/sh
set -eu

IMAGE_ROOT="${1:-binary/live/filesystem.squashfs}"
fail() { echo "LIVE IMAGE VERIFICATION FAILED: $*" >&2; exit 1; }
squash_cat() { unsquashfs -cat "$IMAGE_ROOT" "$1"; }

command -v unsquashfs >/dev/null 2>&1 || fail "unsquashfs is not installed"
test -s "$IMAGE_ROOT" || fail "missing live filesystem: $IMAGE_ROOT"

squash_cat usr/lib/os-release | grep -qx 'ID=rassvet' || fail "Rassvet os-release branding missing"
squash_cat usr/local/bin/start-rassvet | grep -q -- '--shell=kiosk-shell.so' || fail "Rassvet does not use the Weston kiosk shell"
squash_cat usr/local/bin/start-rassvet | grep -q -- '--no-config' || fail "Weston is not isolated from host/default configuration"
squash_cat usr/local/bin/start-rassvet | grep -q 'WAYLAND_DISPLAY' || fail "launcher does not reuse an explicitly provided Wayland session"
if squash_cat usr/local/bin/start-rassvet | grep -q 'for socket in'; then
  fail "launcher must not guess Wayland sockets or attach to an unrelated desktop"
fi
squash_cat usr/local/bin/start-rassvet | grep -q '/usr/share/rassvet/Shell.qml' || fail "Rassvet graphical shell is not launched"
unsquashfs -ll "$IMAGE_ROOT" usr/lib/qt6/bin/qml | grep -q 'usr/lib/qt6/bin/qml' || fail "Qt QML viewer executable missing"
unsquashfs -ll "$IMAGE_ROOT" usr/lib/x86_64-linux-gnu/weston/kiosk-shell.so | grep -q 'kiosk-shell.so' || fail "Weston kiosk shell plugin missing"
squash_cat var/lib/dpkg/status | grep -q '^Package: qml-qt6$' || fail "Qt QML viewer package missing"
squash_cat usr/share/rassvet/Shell.qml | grep -q 'Добро пожаловать' || fail "Rassvet shell welcome screen missing"
unsquashfs -ll "$IMAGE_ROOT" usr/local/bin/start-rassvet | grep -q 'rwx' || fail "start-rassvet is not executable"
squash_cat etc/systemd/system/getty@tty1.service.d/override.conf | grep -q -- '--autologin user' || fail "tty1 autologin override missing"
squash_cat etc/skel/.profile | grep -q '/usr/local/bin/start-rassvet' || fail "live user's login profile does not start Rassvet"
unsquashfs -ll "$IMAGE_ROOT" usr/bin/weston | grep -q 'usr/bin/weston' || fail "Weston executable missing from live filesystem"

squash_cat var/lib/dpkg/status | grep -q '^Package: live-config$' || fail "live-config package missing from live filesystem"
squash_cat var/lib/dpkg/status | grep -q '^Package: live-config-systemd$' || fail "systemd live-config integration missing"
squash_cat var/lib/dpkg/status | grep -q '^Package: systemd-sysv$' || fail "systemd init package missing"
if squash_cat var/lib/dpkg/status | grep -qE '^Package: (live-config-sysvinit|sysvinit-core)$'; then
  fail "unexpected SysV init package found in systemd image"
fi
squash_cat etc/default/locale | grep -qx 'LANG=ru_RU.UTF-8' || fail "Russian locale default missing"
squash_cat etc/default/keyboard | grep -qx 'XKBLAYOUT="us"' || fail "US English keyboard layout missing"

echo "LIVE IMAGE VERIFICATION PASSED"
