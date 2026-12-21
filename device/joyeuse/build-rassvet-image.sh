#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
DEVICE_DIR="$ROOT/device/joyeuse"
OUT="${RASSVET_OUT:-$ROOT/out/joyeuse}"
BASE_URL="${RASSVET_BASE_URL:-https://xiaomi-miatoll-d6e59a.gitlab.io/latest}"
VERSION="$(tr -d '\r\n' < "$ROOT/VERSION")"

command -v curl >/dev/null
command -v zstd >/dev/null
command -v e2fsck >/dev/null
command -v dumpe2fs >/dev/null
command -v mount >/dev/null
command -v sha256sum >/dev/null

mkdir -p "$OUT"
cd "$OUT"

for image in boot.img dtbo.img recovery.img ubuntu.img.zst; do
  echo "Downloading $image"
  curl --fail --location --retry 3 --retry-delay 2 \
    "$BASE_URL/$image" -o "$image"
  test -s "$image"
done

zstd --test ubuntu.img.zst
zstd --decompress --force ubuntu.img.zst -o ubuntu.img
test -s ubuntu.img

# The audited Halium 12 installer resizes the system logical partition to 4,718,592,000 bytes.
# Override only when a separately audited installer revision changes this target.
TARGET_SYSTEM_BYTES="${RASSVET_SYSTEM_PARTITION_BYTES:-4718592000}"
RAW_IMAGE_BYTES="$(stat -c '%s' ubuntu.img)"
FS_HEADER="$(sudo dumpe2fs -h ubuntu.img 2>/dev/null)"
FS_BLOCK_SIZE="$(printf '%s\\n' "$FS_HEADER" | awk -F: '/^Block size:/ {gsub(/ /,"",$2); print $2}')"
FS_BLOCK_COUNT="$(printf '%s\\n' "$FS_HEADER" | awk -F: '/^Block count:/ {gsub(/ /,"",$2); print $2}')"
FS_UUID="$(printf '%s\\n' "$FS_HEADER" | awk -F: '/^Filesystem UUID:/ {sub(/^[ \\t]+/,"",$2); print $2}')"
test -n "$FS_BLOCK_SIZE"
test -n "$FS_BLOCK_COUNT"
FS_BYTES="$((FS_BLOCK_SIZE * FS_BLOCK_COUNT))"
if (( RAW_IMAGE_BYTES > TARGET_SYSTEM_BYTES || FS_BYTES > TARGET_SYSTEM_BYTES )); then
  echo "ERROR: ubuntu.img does not fit audited system partition." >&2
  echo "raw image: $RAW_IMAGE_BYTES bytes; filesystem: $FS_BYTES bytes; target: $TARGET_SYSTEM_BYTES bytes" >&2
  exit 1
fi
printf 'Raw image: %s bytes\\nFilesystem: %s bytes (%s x %s)\\nTarget system partition: %s bytes\\n' \
  "$RAW_IMAGE_BYTES" "$FS_BYTES" "$FS_BLOCK_COUNT" "$FS_BLOCK_SIZE" "$TARGET_SYSTEM_BYTES" \
  | tee IMAGE-METADATA.txt
printf 'Filesystem UUID: %s\\n' "$FS_UUID" >> IMAGE-METADATA.txt

file ubuntu.img | grep -qiE 'ext[234] filesystem|Linux.*filesystem'

mkdir -p rootfs
sudo e2fsck -fn ubuntu.img
sudo mount -o loop,rw ubuntu.img rootfs
cleanup() {
  if mountpoint -q rootfs; then
    sync
    sudo umount rootfs
  fi
}
trap cleanup EXIT

sudo install -D -m 0644 "$DEVICE_DIR/rootfs-overlay/etc/rassvet-release" \
  rootfs/etc/rassvet-release
sudo install -D -m 0644 "$DEVICE_DIR/rootfs-overlay/usr/share/rassvet/brand.json" \
  rootfs/usr/share/rassvet/brand.json

sudo install -D -m 0755 /dev/stdin rootfs/usr/local/bin/rassvet-about <<'EOF'
#!/bin/sh
cat /etc/rassvet-release
EOF

sudo install -D -m 0644 /dev/stdin rootfs/etc/motd.d/10-rassvet <<'EOF'
Рассвет ОС 0.1.0-alpha
Мобильная система для Xiaomi Redmi Note 9 Pro (joyeuse).
EOF

sync
cleanup
trap - EXIT

sudo e2fsck -fn ubuntu.img
zstd --threads=0 --ultra -19 --force ubuntu.img -o ubuntu-rassvet.img.zst
rm -rf rootfs
rm -f ubuntu.img

cat > BUILD-INFO.txt <<EOF
Рассвет ОС 0.1.0-alpha — joyeuse
Hardware base: Halium 12 community port for Xiaomi Redmi Note 9 Pro Global
Userspace base: Ubuntu Touch 24.04
Upstream image source: $BASE_URL
Images: boot.img, dtbo.img, recovery.img, ubuntu-rassvet.img.zst
Brand overlay: applied
Status: EXPERIMENTAL / NOT CLEARED FOR FLASHING
This is a branded integration build, not an independently validated mobile OS release.
Do not flash until the Rassvet flashability gate is passed.
EOF

find . -maxdepth 1 -type f ! -name SHA256SUMS -print0 | sort -z | \
  xargs -0 sha256sum > SHA256SUMS

echo "Rassvet device integration bundle created in $OUT"
