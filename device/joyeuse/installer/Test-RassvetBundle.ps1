[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [string]$BundlePath = (Get-Location).Path
)

$ErrorActionPreference = "Stop"
$required = @(
    "boot.img",
    "dtbo.img",
    "recovery.img",
    "ubuntu-rassvet.img.zst",
    "rassvet-system.zip",
    "IMAGE-METADATA.txt",
    "SOURCE-METADATA.txt",
    "BUILD-INFO.txt",
    "SHA256SUMS"
)
$root = (Resolve-Path -LiteralPath $BundlePath).Path

Write-Host "Rassvet OS - joyeuse bundle preflight" -ForegroundColor Cyan
Write-Host "Directory: $root"

$missing = @($required | Where-Object { -not (Test-Path -LiteralPath (Join-Path $root $_) -PathType Leaf) })
if ($missing.Count -gt 0) {
    throw "Missing required files: $($missing -join ', ')"
}

$sumLines = Get-Content -LiteralPath (Join-Path $root "SHA256SUMS")
$checked = 0
foreach ($line in $sumLines) {
    if ($line -notmatch '^([0-9a-fA-F]{64})\s+\*?(.+?)\s*$') {
        throw "Invalid SHA256SUMS entry: $line"
    }

    $expected = $Matches[1].ToLowerInvariant()
    $relative = $Matches[2] -replace '^[.][/\\]', ''
    $file = Join-Path $root $relative
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) {
        throw "Checksum entry points to missing file: $relative"
    }

    $actual = (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($actual -ne $expected) {
        throw "SHA-256 mismatch for $relative. Expected $expected; actual $actual"
    }
    $checked++
}

if ($checked -lt 6) {
    throw "Too few checksum entries ($checked); expected at least six."
}

$sourceMetadata = Get-Content -LiteralPath (Join-Path $root "SOURCE-METADATA.txt") -Raw
$sourceRows = @([regex]::Matches($sourceMetadata, '(?m)^([0-9a-f]{64})  (boot.img|dtbo.img|recovery.img|ubuntu.img.zst)  (https://\S+)\s*
$rawMatch = [regex]::Match($metadata, '(?m)^Raw image:\s*(\d+)\s*bytes')
$fsMatch = [regex]::Match($metadata, '(?m)^Filesystem:\s*(\d+)\s*bytes')
$targetMatch = [regex]::Match($metadata, '(?m)^Target system partition:\s*(\d+)\s*bytes')
if (-not ($rawMatch.Success -and $fsMatch.Success -and $targetMatch.Success)) {
    throw "IMAGE-METADATA.txt is incomplete or has an unsupported format."
}

$rawBytes = [int64]$rawMatch.Groups[1].Value
$fsBytes = [int64]$fsMatch.Groups[1].Value
$targetBytes = [int64]$targetMatch.Groups[1].Value
if ($rawBytes -le 0 -or $fsBytes -le 0 -or $targetBytes -ne 4718592000) {
    throw "Unexpected image metadata or target partition size."
}
if ($rawBytes -gt $targetBytes -or $fsBytes -gt $targetBytes) {
    throw "System image does not fit the audited target partition."
}

Add-Type -AssemblyName System.IO.Compression.FileSystem
$zipPath = Join-Path $root "rassvet-system.zip"
$zip = [System.IO.Compression.ZipFile]::OpenRead($zipPath)
try {
    $entries = @($zip.Entries)
    if ($entries.Count -ne 1 -or $entries[0].FullName -ne "system.img") {
        throw "rassvet-system.zip must contain exactly one file named system.img."
    }
    if ([int64]$entries[0].Length -ne $rawBytes) {
        throw "system.img size in ZIP does not match IMAGE-METADATA.txt."
    }
}
finally {
    $zip.Dispose()
}

$buildInfo = Get-Content -LiteralPath (Join-Path $root "BUILD-INFO.txt") -Raw
if ($buildInfo -notmatch 'Рассвет ОС|Rassvet OS') {
    throw "Build information does not identify Rassvet OS."
}
if ($buildInfo -notmatch 'NOT CLEARED FOR FLASHING') {
    throw "Expected safety marker is missing; refusing to classify this as the known experimental bundle."
}

$zstd = Get-Command zstd -ErrorAction SilentlyContinue
if ($zstd) {
    & $zstd.Source --test (Join-Path $root "ubuntu-rassvet.img.zst")
    if ($LASTEXITCODE -ne 0) {
        throw "zstd integrity test failed."
    }
    Write-Host "Zstandard stream: PASS" -ForegroundColor Green
}
else {
    Write-Warning "zstd is not installed; compressed stream integrity was not tested."
}

Write-Host ""
Write-Host "PASS - $checked SHA-256 entries verified." -ForegroundColor Green
Write-Host ("Raw image: {0:N0} bytes" -f $rawBytes)
Write-Host ("Filesystem: {0:N0} bytes" -f $fsBytes)
Write-Host ("Target partition: {0:N0} bytes" -f $targetBytes)
Write-Host "Installer payload ZIP: PASS (system.img entry and size verified)" -ForegroundColor Green
Write-Host ""
Write-Host "BLOCKED FOR FLASHING: this script only validates the bundle. It does not validate the device installer, partition actions, boot, or rollback." -ForegroundColor Yellow
))
if ($sourceRows.Count -ne 4 -or $sourceMetadata -notmatch '(?m)^Source base URL: https://') {
    throw "SOURCE-METADATA.txt must contain four upstream SHA-256 records and an HTTPS source base URL."
}

$metadata = Get-Content -LiteralPath (Join-Path $root "IMAGE-METADATA.txt") -Raw
$rawMatch = [regex]::Match($metadata, '(?m)^Raw image:\s*(\d+)\s*bytes')
$fsMatch = [regex]::Match($metadata, '(?m)^Filesystem:\s*(\d+)\s*bytes')
$targetMatch = [regex]::Match($metadata, '(?m)^Target system partition:\s*(\d+)\s*bytes')
if (-not ($rawMatch.Success -and $fsMatch.Success -and $targetMatch.Success)) {
    throw "IMAGE-METADATA.txt is incomplete or has an unsupported format."
}

$rawBytes = [int64]$rawMatch.Groups[1].Value
$fsBytes = [int64]$fsMatch.Groups[1].Value
$targetBytes = [int64]$targetMatch.Groups[1].Value
if ($rawBytes -le 0 -or $fsBytes -le 0 -or $targetBytes -ne 4718592000) {
    throw "Unexpected image metadata or target partition size."
}
if ($rawBytes -gt $targetBytes -or $fsBytes -gt $targetBytes) {
    throw "System image does not fit the audited target partition."
}

Add-Type -AssemblyName System.IO.Compression.FileSystem
$zipPath = Join-Path $root "rassvet-system.zip"
$zip = [System.IO.Compression.ZipFile]::OpenRead($zipPath)
try {
    $entries = @($zip.Entries)
    if ($entries.Count -ne 1 -or $entries[0].FullName -ne "system.img") {
        throw "rassvet-system.zip must contain exactly one file named system.img."
    }
    if ([int64]$entries[0].Length -ne $rawBytes) {
        throw "system.img size in ZIP does not match IMAGE-METADATA.txt."
    }
}
finally {
    $zip.Dispose()
}

$buildInfo = Get-Content -LiteralPath (Join-Path $root "BUILD-INFO.txt") -Raw
if ($buildInfo -notmatch 'Рассвет ОС|Rassvet OS') {
    throw "Build information does not identify Rassvet OS."
}
if ($buildInfo -notmatch 'NOT CLEARED FOR FLASHING') {
    throw "Expected safety marker is missing; refusing to classify this as the known experimental bundle."
}

$zstd = Get-Command zstd -ErrorAction SilentlyContinue
if ($zstd) {
    & $zstd.Source --test (Join-Path $root "ubuntu-rassvet.img.zst")
    if ($LASTEXITCODE -ne 0) {
        throw "zstd integrity test failed."
    }
    Write-Host "Zstandard stream: PASS" -ForegroundColor Green
}
else {
    Write-Warning "zstd is not installed; compressed stream integrity was not tested."
}

Write-Host ""
Write-Host "PASS - $checked SHA-256 entries verified." -ForegroundColor Green
Write-Host ("Raw image: {0:N0} bytes" -f $rawBytes)
Write-Host ("Filesystem: {0:N0} bytes" -f $fsBytes)
Write-Host ("Target partition: {0:N0} bytes" -f $targetBytes)
Write-Host "Installer payload ZIP: PASS (system.img entry and size verified)" -ForegroundColor Green
Write-Host ""
Write-Host "BLOCKED FOR FLASHING: this script only validates the bundle. It does not validate the device installer, partition actions, boot, or rollback." -ForegroundColor Yellow
