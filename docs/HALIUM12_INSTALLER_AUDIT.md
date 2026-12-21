# Halium 12 installer audit — joyeuse

Audit date: 2026-12-21  
Upstream repository: https://gitlab.com/zubozrout/xiaomi-miatoll  
Pinned source commit: `72a1757ad296cb4b871f90aa9342c39be397f600`  
Reviewed file: `ubports-installer/miatoll.yml`

## Result

The upstream installer config is present at the pinned Halium 12 source commit and explicitly targets the miatoll family, including `joyeuse`. Its firmware confirmation describes stock MIUI 14 / Android 12. The upstream README identifies the tested Redmi Note 9 Pro Global firmware as `V14.0.3.0.SJZMIXM`, matching this device baseline.

This is an installer for the upstream Ubuntu Touch port, **not** for the current Rassvet artifact. Do not run it as a Rassvet installer.

## Audited installer sequence

1. If Bootstrap is enabled, download upstream `recovery.img` and `dtbo.img` from the update server.
2. Reboot to bootloader.
3. If Wipe Userdata is enabled, format `userdata` as ext4. The upstream README says a clean Android-to-port install erases all phone data.
4. If Bootstrap is enabled, flash `recovery` and `dtbo`.
5. If Partitioning is enabled, reboot to fastbootd.
6. Delete logical partition `product`.
7. Resize logical partition `system` to 4,718,592,000 bytes.
8. Reboot to bootloader when partitioning was requested.
9. Boot the downloaded recovery image.
10. Run `systemimage:install`, which obtains the OS system image from the configured systemimage server and installs the associated boot/rootfs payload.
11. Reboot to recovery.

## Important consequences

- The destructive operations are conditional: userdata formatting requires Wipe Userdata; deleting `product` and resizing `system` require Partitioning.
- A new install from Android requires both Wipe Userdata and Partitioning, with Bootstrap enabled.
- The owner has confirmed acceptance of a full userdata wipe for a future validated installation. That does not authorize running an unvalidated installer.
- The installer uses a mutable update-server path for recovery and dtbo, and the systemimage channel is also server-managed. These are upstream operational assets, not immutable release inputs.
- The current Rassvet archive contains a compressed ext4 rootfs and bundled boot/dtbo/recovery images. It does not contain this installer config or a Rassvet systemimage server/channel. Therefore `systemimage:install` cannot be assumed to install the Rassvet archive.
- The upstream README says the port was tested on Redmi Note 9 Pro Global (joyeuse); calls/SMS/MMS and Bluetooth pairing are not confirmed there.

## Required Rassvet implementation

1. Keep the upstream installer sequence as the reference; do not transplant the old Android 10 official miatoll config.
2. Decide and implement a supported Rassvet delivery mechanism: preferably a Rassvet-owned systemimage/update channel, or a separately audited installer action that installs the exact Rassvet rootfs image.
3. Pin all firmware/recovery/boot/dtbo/rootfs payloads to immutable URLs and SHA-256 hashes for a release candidate.
4. Validate the adapted YAML against the current UBports Installer v2 schema.
5. Add automated checks for model alias, MIUI baseline, every payload checksum, URL immutability, action order, and logical partition size.
6. Prepare and verify a matching stock MIUI 14 Global fastboot rollback package before any destructive operation.
7. Only then run a supervised real-device install and test boot, hardware, and rollback.

## Release decision

**NOT READY TO FLASH.** No OrangeFox ZIP or fastboot script is authorized by this audit. Keep `flashable_zip_allowed=false` and `installer_release_allowed=false` until the Rassvet-specific delivery path, immutable payloads, schema validation, device boot test, and rollback test all pass.
