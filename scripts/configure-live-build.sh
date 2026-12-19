#!/bin/sh
set -eu

ROOT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
cd "$ROOT_DIR"

ARCHIVE_AREAS="main contrib non-free-firmware"

lb config \
  --ignore-system-defaults \
  --source false \
  --mode debian \
  --distribution bookworm \
  --architectures amd64 \
  --binary-images iso-hybrid \
  --debian-installer false \
  --initsystem systemd \
  --linux-flavours amd64 \
  --archive-areas "$ARCHIVE_AREAS" \
  --parent-archive-areas "$ARCHIVE_AREAS" \
  --security false \
  --apt-recommends false \
  --apt-indices false \
  --memtest none \
  --iso-application "Rassvet OS" \
  --iso-publisher "Rassvet OS Project" \
  --iso-volume "RASSVET_0_1_ALPHA" \
  --bootappend-live "boot=live components username=user locales=ru_RU.UTF-8 keyboard-layouts=us,ru"
