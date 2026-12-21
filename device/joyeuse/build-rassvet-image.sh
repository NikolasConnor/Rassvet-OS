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
command -v zip >/dev/null
command -v unzip >/dev/null
mkdir -p "$OUT"
cd "$OUT"
for image in boot.img dtbo.img recovery.img ubuntu.img.zst; do
  echo "Downloading $image"
  curl --fail --location --retry 3 --retry-delay 2 "$BASE_URL/$image" -o "$image"
  test -s "$image"
done
# Preserve exact upstream inputs before ubuntu.img.zst is replaced by the branded image.
{
  printf 'Source base URL: %s\\n' "$BASE_URL"
  for image in boot.img dtbo.img recovery.img ubuntu.img.zst; do
    hash="$(sha256sum "$image" | awk '{print $1}')"
    printf '%s  %s  %s/%s\\n' "$hash" "$image" "$BASE_URL" "$image"
  done
} > SOURCE-METADATA.txt
zstd --test ubuntu.img.zst
zstd --decompress --force ubuntu.img.zst -o ubuntu.img
test -s ubuntu.img
TARGET_SYSTEM_BYTES="${RASSVET_SYSTEM_PARTITION_BYTES:-4718592000}"
RAW_IMAGE_BYTES="$(stat -c '%s' ubuntu.img)"
FS_HEADER="$(sudo dumpe2fs -h ubuntu.img 2>/dev/null)"
FS_BLOCK_SIZE="$(printf '%s\n' "$FS_HEADER" | awk -F: '/^Block size:/ {gsub(/ /,"",$2); print $2}')"
FS_BLOCK_COUNT="$(printf '%s\n' "$FS_HEADER" | awk -F: '/^Block count:/ {gsub(/ /,"",$2); print $2}')"
FS_UUID="$(printf '%s\n' "$FS_HEADER" | awk -F: '/^Filesystem UUID:/ {sub(/^[ \t]+/,"",$2); print $2}')"
test -n "$FS_BLOCK_SIZE"
test -n "$FS_BLOCK_COUNT"
FS_BYTES="$((FS_BLOCK_SIZE * FS_BLOCK_COUNT))"
if (( RAW_IMAGE_BYTES > TARGET_SYSTEM_BYTES || FS_BYTES > TARGET_SYSTEM_BYTES )); then
  echo "ERROR: ubuntu.img does not fit audited system partition." >&2
  echo "raw image: $RAW_IMAGE_BYTES bytes; filesystem: $FS_BYTES bytes; target: $TARGET_SYSTEM_BYTES bytes" >&2
  exit 1
fi
printf 'Raw image: %s bytes\nFilesystem: %s bytes (%s x %s)\nTarget system partition: %s bytes\n' \
  "$RAW_IMAGE_BYTES" "$FS_BYTES" "$FS_BLOCK_COUNT" "$FS_BLOCK_SIZE" "$TARGET_SYSTEM_BYTES" | tee IMAGE-METADATA.txt
printf 'Filesystem UUID: %s\n' "$FS_UUID" >> IMAGE-METADATA.txt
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
sudo bash "$DEVICE_DIR/apply-rassvet-branding.sh" "$OUT/rootfs" "$VERSION"
sync
cleanup
trap - EXIT
sudo e2fsck -fn ubuntu.img
zstd --threads=0 -6 --force ubuntu.img -o ubuntu-rassvet.img.zst
# UBports Installer's core:unpack extracts ZIP archives through its bundled
# 7zip runtime. Do not feed the .zst stream to core:unpack: its bundled 7za
# format support is not guaranteed to include standalone Zstandard streams.
cp --reflink=auto ubuntu.img system.img
zip -1 -q rassvet-system.zip system.img
unzip -t rassvet-system.zip
test "$(unzip -Z1 rassvet-system.zip)" = "system.img"
rm -rf rootfs
rm -f ubuntu.img system.img
cat > BUILD-INFO.txt <<EOF
Рассвет ОС $VERSION — joyeuse
Human-facing OS identity: Рассвет ОС (os-release NAME/PRETTY_NAME, issue, motd, rassvet-about)
Hardware base: Halium 12 community port for Xiaomi Redmi Note 9 Pro Global
Userspace compatibility base: Ubuntu Touch 24.04
Ubuntu machine ID remains ubuntu for platform compatibility
Upstream image source: $BASE_URL
Images: boot.img, dtbo.img, recovery.img, ubuntu-rassvet.img.zst, rassvet-system.zip (contains system.img)
Rassvet identity overlay: applied
Status: EXPERIMENTAL / NOT CLEARED FOR FLASHING
The first phone boot is not yet proven; this bundle is not an independently validated mobile OS release.
Do not flash until the Rassvet installation path and rollback are validated.
EOF
find . -maxdepth 1 -type f ! -name SHA256SUMS -print0 | sort -z | xargs -0 sha256sum > SHA256SUMS
echo "Rassvet device integration bundle created in $OUT"
