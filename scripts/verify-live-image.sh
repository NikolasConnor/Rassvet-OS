#!/bin/sh
set -eu

IMAGE_ROOT="${1:-binary/live/filesystem.squashfs}"
fail() { echo "LIVE IMAGE VERIFICATION FAILED: $*" >&2; exit 1; }

command -v unsquashfs >/dev/null 2>&1 || fail "unsquashfs is not installed"
test -s "$IMAGE_ROOT" || fail "missing live filesystem: $IMAGE_ROOT"

# Inspect the actual SquashFS embedded in the ISO, not the temporary build chroot.
unsquashfs -cat "$IMAGE_ROOT" usr/lib/os-release | grep -q '^ID=rassvet$' || fail "Rassvet os-release branding missing"
unsquashfs -cat "$IMAGE_ROOT" usr/local/bin/start-rassvet | grep -q 'weston' || fail "start-rassvet does not invoke Weston"
unsquashfs -ll "$IMAGE_ROOT" usr/local/bin/start-rassvet | grep -q 'rwx' || fail "start-rassvet is not executable"
unsquashfs -cat "$IMAGE_ROOT" etc/systemd/system/getty@tty1.service.d/override.conf | grep -q -- '--autologin user' || fail "tty1 autologin override missing"
unsquashfs -cat "$IMAGE_ROOT" etc/skel/.profile | grep -q '/usr/local/bin/start-rassvet' || fail "live user's login profile does not start Rassvet"
unsquashfs -ll "$IMAGE_ROOT" usr/bin/weston | grep -q 'usr/bin/weston' || fail "Weston executable missing from live filesystem"
unsquashfs -cat "$IMAGE_ROOT" var/lib/dpkg/status | grep -q '^Package: live-config

echo "LIVE IMAGE VERIFICATION PASSED"
 || fail "live-config package missing from live filesystem"
unsquashfs -cat "$IMAGE_ROOT" var/lib/dpkg/status | grep -q '^Package: live-config-systemd

echo "LIVE IMAGE VERIFICATION PASSED"
 || fail "systemd live-config integration missing"
unsquashfs -cat "$IMAGE_ROOT" var/lib/dpkg/status | grep -q '^Package: systemd-sysv

echo "LIVE IMAGE VERIFICATION PASSED"
 || fail "systemd init package missing"
if unsquashfs -cat "$IMAGE_ROOT" var/lib/dpkg/status | grep -qE '^Package: (live-config-sysvinit|sysvinit-core)

echo "LIVE IMAGE VERIFICATION PASSED"
; then
  fail "unexpected SysV init package found in systemd image"
fi
unsquashfs -cat "$IMAGE_ROOT" etc/default/locale | grep -q '^LANG=ru_RU.UTF-8

echo "LIVE IMAGE VERIFICATION PASSED"
 || fail "Russian locale default missing"
unsquashfs -cat "$IMAGE_ROOT" etc/default/keyboard | grep -q 'XKBLAYOUT="us,ru"' || fail "English/Russian keyboard layout missing"

echo "LIVE IMAGE VERIFICATION PASSED"
