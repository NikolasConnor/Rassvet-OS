# Rassvet joyeuse installer design decision

Date: 2026-12-21
Status: **DESIGN ONLY — NOT FLASHABLE**

## Decision under evaluation

Prefer a Rassvet-owned, direct-image installation path using the UBports Installer v2 `fastboot:flash` action, rather than `systemimage:install`.

Reason:
- The UBports Installer v2 schema defines `fastboot:flash` with explicit partition, local file, and download-group fields.
- The same schema defines `systemimage:install` as a separate action that downloads and installs from a systemimage service. The v2 action has no per-action URL or local-image argument.
- Therefore the existing Rassvet bundle cannot be connected to `systemimage:install` merely by changing the device YAML. Doing so would still install from a configured systemimage server, not from `ubuntu-rassvet.img.zst`.

References:
- UBports Installer v2 action schema: https://github.com/ubports/installer-configs/blob/master/v2/schema/action.schema.yml
- UBports Installer v2 miatoll configuration: https://github.com/ubports/installer-configs/blob/master/v2/devices/miatoll.yml
- Halium install documentation: https://docs.ubports.com/en/latest/porting/build_and_boot/Halium_install.html

## Candidate installation flow (not yet approved)

1. Confirm the connected product is `joyeuse` (not merely another `miatoll` alias) and confirm the required MIUI 14 Global Android 12 firmware.
2. Download all payloads from immutable release URLs and verify SHA-256 before touching the device.
3. Enter bootloader and install only the pinned, audited boot/recovery/dtbo payloads.
4. Enter fastbootd for logical-partition operations.
5. Apply the exact Android-to-Halium logical-partition migration from the pinned Halium 12 source: remove `product` only if the pinned source requires it, then resize `system` to the audited 4,718,592,000-byte target.
6. Install the Rassvet ext4 system image into logical `system` using `fastboot:flash`, but only after proving that the decompressed image is the correct bootable system payload expected by this port.
7. Reboot through the recovery/boot path required by the pinned Halium 12 port and verify first boot.

This is a candidate architecture, not an executable sequence. In particular, steps 3–7 must be checked against the exact pinned source and tested on a recoverable device before an installer configuration is published.

## Known artifact measurements

The currently published integration bundle records:
- decompressed image size: 3,758,096,384 bytes;
- target logical system partition: 4,718,592,000 bytes;
- compressed payload: `ubuntu-rassvet.img.zst`.

The recorded size fits arithmetically, but that alone does not prove:
- the compressed stream decompresses to the recorded bytes;
- the ext4 filesystem is clean and mountable;
- the image contents are the correct system partition payload;
- fastbootd on this device accepts and correctly boots the image;
- the boot/recovery/dtbo images are a mutually compatible set.

## Required engineering checks before writing installer YAML

- Retrieve and pin the exact Halium 12 installer source and all payload source revisions.
- Verify the exact source image format and inspect its filesystem contents.
- Verify the decompressed byte count, ext4 metadata, filesystem check, and free-space requirements.
- Verify the supported decompression path in the actual UBports Installer runtime. Do not assume `core:unpack` accepts Zstandard without a test.
- Verify `fastboot:flash system` is executed in fastbootd and can handle this image size on miatoll.
- Confirm whether the pinned installer requires deleting `product` before resizing `system`; do not infer this from a different miatoll config or Android 10 port.
- Validate the final YAML against the UBports Installer v2 schema and run its download/checksum checks.
- Test installer logic in a no-device/dry-run harness wherever possible.
- Prepare a verified matching MIUI rollback package and recovery path.
- Only after all static gates pass, conduct a supervised first install and rollback test on the actual `joyeuse`.

## Non-negotiable release gates

Until real-device boot and rollback pass:
- `installer_config_validated=false`;
- `raw_system_image_fit_verified=false`;
- `real_device_boot_test_passed=false`;
- `rollback_test_passed=false`;
- `flashable_zip_allowed=false`;
- `installer_release_allowed=false`.

No OrangeFox ZIP, fastboot batch file, or UBports Installer YAML produced from this design note is authorized for flashing.
