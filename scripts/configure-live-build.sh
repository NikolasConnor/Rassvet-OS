#!/bin/sh
set -eu

ROOT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
cd "$ROOT_DIR"

lb config \
  --mode debian \
  --distribution bookworm \
  --architectures amd64 \
  --binary-images iso-hybrid \
  --bootloaders "grub-efi grub-pc" \
  --debian-installer false \
  --archive-areas "main contrib non-free-firmware" \
  --apt-recommends true \
  --apt-indices false \
  --memtest none \
  --iso-application "Rassvet OS" \
  --iso-publisher "Rassvet OS Project" \
  --iso-volume "RASSVET_0_1_ALPHA" \
  --bootappend-live "boot=live components username=user locales=ru_RU.UTF-8 keyboard-layouts=ru"
