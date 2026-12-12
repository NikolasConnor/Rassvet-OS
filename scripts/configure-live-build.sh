#!/bin/sh
set -eu

ROOT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
cd "$ROOT_DIR"

lb config \
  --mode debian \
  --distribution bookworm \
  --architectures amd64 \
  --binary-images iso-hybrid \
  --debian-installer false \
  --linux-flavours amd64 \
  --archive-areas "main contrib non-free-firmware" \
  --security false \
  --apt-recommends false \
  --apt-indices false \
  --memtest none \
  --iso-application "Rassvet OS" \
  --iso-publisher "Rassvet OS Project" \
  --iso-volume "RASSVET_0_1_ALPHA" \
  --bootappend-live "boot=live components username=user locales=ru_RU.UTF-8 keyboard-layouts=ru"
