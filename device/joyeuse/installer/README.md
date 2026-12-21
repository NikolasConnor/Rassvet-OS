# Rassvet installer — joyeuse

Status: **NOT READY TO FLASH**.

This directory documents the installer contract. Do not publish an OrangeFox ZIP or a UBports Installer configuration until every requirement below is met.

## Device baseline

- Device: Xiaomi Redmi Note 9 Pro Global (`joyeuse`, `miatoll` family)
- Required firmware: MIUI 14 Global `V14.0.3.0.SJZMIXM` (Android 12)
- Bootloader: unlocked
- Recovery currently used by the owner: OrangeFox for miatoll

## Correct installation model

The audited Halium 12 port uses the UBports Installer / fastbootd flow. It is not an OrangeFox recovery ZIP workflow. Its Android-to-Halium migration requires a userdata wipe because MIUI userdata encryption is incompatible with the target layout. The installer also changes logical partition sizing in `super`.

The existing Rassvet integration artifact is **not** an installer:
- `boot.img`, `dtbo.img`, and `recovery.img` are bundled;
- the Rassvet root filesystem is currently stored as `ubuntu-rassvet.img.zst`;
- the archive has no installer config, no OTA metadata, and no supported recovery updater;
- the current bundle must not be flashed.

## Rassvet identity layer

The current mobile alpha now applies a Rassvet-specific identity layer to the root filesystem:

- human-facing `/etc/os-release` values identify the system as **Рассвет ОС 0.1.0-alpha**;
- `/etc/issue`, `/etc/issue.net`, and the login message show the Rassvet name;
- `rassvet-about` reports the Rassvet release and its hardware base;
- the Rassvet mark and a dedicated Russian-language wallpaper are installed;
- a first-boot systemd unit compiles the default wallpaper settings before the graphical session.

The machine-readable `ID=ubuntu` is deliberately preserved because the Halium/Ubuntu Touch base and its tools depend on it. The current graphical shell is still Lomiri; this alpha is a Rassvet-branded mobile distribution on the audited Halium 12 base, not yet a separately developed shell. The wallpaper and OS identity are real rootfs changes, not just labels in the build archive.

## Current installer design

The current design investigation prefers a Rassvet-owned direct-image path using the UBports Installer v2 `fastboot:flash` action. The existing `systemimage:install` action is not a local-file installer and cannot install this bundle by YAML-only changes. The design is documented in [`docs/RASSVET_JOYEUSE_INSTALLER_DESIGN.md`](../../../docs/RASSVET_JOYEUSE_INSTALLER_DESIGN.md). This route remains unvalidated; no installer YAML or flashing script is approved.

## Requirements before publishing an installer

1. Pin the exact Halium 12 source commit and all image URLs.
2. Build a Rassvet-branded system image and publish it at a stable HTTPS URL.
3. Publish SHA-256 checksums for every downloaded image.
4. Validate image type, filesystem integrity, uncompressed byte size, and fit against the target logical partition.
5. Port the upstream device installer config without changing unverified partition operations.
6. Make the destructive userdata wipe an explicit, visible installer option with a clear warning.
7. Validate the YAML against the current UBports Installer v2 schema.
8. Run automated checks for model alias, firmware baseline, download URLs, checksums, action order, and partition sizes.
9. Keep `flashable_zip_allowed` false until a real-device boot test and recovery/rollback test pass.

## Safety invariants

- Never lock the bootloader.
- Never erase or format partitions outside the audited installer sequence.
- Never ship placeholder checksums or mutable `latest` URLs in a release config.
- Never label a package flashable based only on a successful CI build.
- Preserve a clear route back to the matching stock MIUI firmware before any destructive installation.
