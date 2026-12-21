# Windows bundle preflight

Run this before any further packaging work. It checks the extracted alpha bundle without writing to the phone.

From PowerShell:

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\Test-RassvetBundle.ps1 "C:\path\to\extracted\bundle"
```

The directory must contain `boot.img`, `dtbo.img`, `recovery.img`, `ubuntu-rassvet.img.zst`, `rassvet-system.zip`, `IMAGE-METADATA.txt`, `BUILD-INFO.txt`, and `SHA256SUMS`.

The script verifies every entry in `SHA256SUMS`, checks the recorded raw filesystem size against the audited 4,718,592,000-byte system partition, verifies that `rassvet-system.zip` contains exactly one `system.img` of the expected size, and tests the Zstandard stream if `zstd` is installed.

A successful result means only that the bundle passed these local integrity checks. It does **not** make the archive flashable. The installer configuration, destructive partition sequence, real-device boot, and rollback are still unvalidated. Do not flash this alpha bundle.
