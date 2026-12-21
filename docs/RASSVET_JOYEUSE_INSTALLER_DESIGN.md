# Rassvet joyeuse installer design decision

Date: 2026-12-21
Status: **DESIGN ONLY — NOT FLASHABLE**

## Verified installer runtime behavior

Inspection of the UBports Installer 0.11.2 source confirms:
- `systemimage:install` calls the systemimage API, fetches the selected channel/device `index.json`, downloads OTA payloads and signatures, then writes an `ubuntu_command` for recovery. It is not a local-image flashing action.
- `fastboot:flash` takes a local cached file path and calls the fastboot client to flash the named partition.
- `core:unpack` delegates archive extraction to the bundled `7zip-min` package (`^1.4.5`). The upstream 7zip-min 1.4.x documentation lists ZIP, gzip, bzip2, tar, etc., but not standalone Zstandard `.zst` streams. Therefore the existing `.zst` payload must not be passed directly to `core:unpack`.

To remove this format mismatch, the device build now additionally creates `rassvet-system.zip`, containing one uncompressed ext4 image entry named `system.img`. The build workflow checks the ZIP structure, and the Windows preflight checks its entry name and uncompressed size. This is packaging work only; it has not yet been run in CI or tested by the Installer app.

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

## Image-to-partition mapping

UBports' standalone-kernel documentation states that `system.img` and `rootfs.img` can represent the same Ubuntu Touch rootfs payload: when the boot image includes the `systempart` kernel command-line parameter, the image belongs in the logical `system` partition; without it, the rootfs image is placed on userdata as `/data/ubuntu.img`. The current Rassvet build assumes the system-partition layout and checks the image against the 4,718,592,000-byte `system` target, but the actual bundled `boot.img` command line has not yet been extracted and verified. This is a hard gate: inspect the exact boot image and confirm `systempart` before authorizing a `system` flash.

Reference: https://docs.ubports.com/porting/build_and_boot/standalone_kernel_build.html

## Dynamic-partition constraint

The AOSP fastbootd specification confirms that logical partitions are handled by userspace fastboot, not ordinary bootloader fastboot. It defines `reboot fastboot`, `getvar is-userspace`, logical-partition resize/delete, and `flash <partition> <file>` operations in fastbootd. Therefore a direct write to logical `system` must occur only after a confirmed transition to fastbootd; a plain bootloader fastboot connection is not sufficient.

Reference: https://source.android.com/docs/core/architecture/bootloader/fastbootd

## Candidate installation flow (not yet approved)

1. Confirm the connected product is `joyeuse` (not merely another `miatoll` alias) and confirm the required MIUI 14 Global Android 12 firmware.
2. Download all payloads from immutable release URLs and verify SHA-256 before touching the device.
3. Enter bootloader and install only the pinned, audited boot/recovery/dtbo payloads.
4. Enter fastbootd for logical-partition operations.
5. Confirm `getvar is-userspace=yes` in fastbootd before any logical-partition operation.
6. Apply the exact Android-to-Halium logical-partition migration from the pinned Halium 12 source: remove `product` only if the pinned source requires it, then resize `system` to the audited 4,718,592,000-byte target.
7. Install the Rassvet ext4 system image into logical `system` using `fastboot:flash`, but only after proving that the decompressed image is the correct bootable system payload expected by this port.
8. Reboot through the recovery/boot path required by the pinned Halium 12 port and verify first boot.

This is a candidate architecture, not an executable sequence. In particular, steps 3–7 must be checked against the exact pinned source and tested on a recoverable device before an installer configuration is published.

## Known artifact measurements

The currently published integration bundle records:
- decompressed image size: 3,758,096,384 bytes;
- target logical system partition: 4,718,592,000 bytes;
- compressed payload: `ubuntu-rassvet.img.zst`.

The updated build pipeline is intended to add `rassvet-system.zip` with a single `system.img` entry. That ZIP does not exist in the already-downloaded artifact; it will appear only after a successful new build.

The recorded size fits arithmetically, but that alone does not prove:
- the compressed stream decompresses to the recorded bytes;
- the ext4 filesystem is clean and mountable;
- the image contents are the correct system partition payload;
- fastbootd on this device accepts and correctly boots the image;
- the boot/recovery/dtbo images are a mutually compatible set.

## Manual-install prerequisite

UBports' port-finalization guide explicitly requires installing the prepared boot/recovery/system components manually in their correct locations, confirming that the port boots and works, and only then preparing and testing an installer config. This project has not passed that prerequisite on `joyeuse`; the installer remains blocked regardless of whether the YAML is syntactically valid.

Reference: https://docs.ubports.com/de/latest/porting/finalize/

## Required engineering checks before writing installer YAML

- Retrieve and pin the exact Halium 12 installer source and all payload source revisions.
- Verify the exact source image format and inspect its filesystem contents.
- Verify the decompressed byte count, ext4 metadata, filesystem check, and free-space requirements.
- Verify the ZIP extraction path in the actual UBports Installer runtime; the old `.zst` file is retained for audit/reproducibility but is not the installer download payload.
- Verify `fastboot:flash system` is executed in fastbootd and can handle this image size on miatoll.
- Extract the exact bundled `boot.img` and confirm its kernel command line includes the `systempart` argument pointing to the device's system partition.
- Confirm that the upstream `ubuntu.img` is the intended complete Ubuntu Touch rootfs image for the logical `system` partition, not an Android `system.img` or a userdata rootfs image. Do not infer this from the filename alone.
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
