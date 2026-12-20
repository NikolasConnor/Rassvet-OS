# Read-only inventory for Redmi Note 9 Pro (joyeuse).
# Does not reboot, unlock, flash, erase, or write device partitions.
$ErrorActionPreference = "Stop"

$adb = Get-Command adb -ErrorAction SilentlyContinue
if (-not $adb) {
    throw "ADB не найден. Установите Android Platform Tools и добавьте adb.exe в PATH."
}

$devices = & adb devices
$authorized = @($devices | Select-String -Pattern "^[^\s]+\s+device$")
if ($authorized.Count -ne 1) {
    throw "Нужно подключить один телефон с включённой USB-отладкой и подтвердить RSA-запрос. Найдено авторизованных устройств: $($authorized.Count)"
}

$report = [System.Collections.Generic.List[string]]::new()
function Add-Section([string]$title, [string[]]$lines) {
    $report.Add("")
    $report.Add("=== $title ===")
    foreach ($line in $lines) { if ($line -and $line.Trim()) { $report.Add($line.TrimEnd()) } }
}
function Adb-Read([string]$command) {
    $result = & adb shell $command 2>&1
    return @($result | ForEach-Object { "$_" })
}

$report.Add("RASSVET OS — JOYEUSE READ-ONLY DEVICE INVENTORY")
$report.Add("Generated: $(Get-Date -Format o)")
$report.Add("Safety: no partition writes, no reboot, no unlock operations.")

Add-Section "Device identity (non-unique fields only)" (Adb-Read "getprop ro.product.device; getprop ro.product.model; getprop ro.product.vendor.device; getprop ro.board.platform; getprop ro.hardware; getprop ro.build.version.release; getprop ro.build.version.sdk")
Add-Section "Boot configuration" (Adb-Read "getprop ro.boot.slot_suffix; getprop ro.boot.dynamic_partitions; getprop ro.boot.boot_devices; getprop ro.bootmode; getprop ro.boot.verifiedbootstate; getprop ro.boot.vbmeta.device_state")
Add-Section "Device tree model" (Adb-Read "tr -d '\\000' < /proc/device-tree/model 2>/dev/null; tr '\\000' '\\n' < /proc/device-tree/compatible 2>/dev/null")
Add-Section "Display-related properties" (Adb-Read "getprop | grep -iE 'panel|mdss|display|dsi' | head -100")
Add-Section "DRM connectors" (Adb-Read "for f in /sys/class/drm/card*-*/status; do [ -r \\$f ] && echo \\$f: \\$(cat \\$f); done")
Add-Section "Root availability" (Adb-Read "su -c id")
Add-Section "Read-only partition map and sizes" (Adb-Read 'su -c "for n in boot vendor_boot dtbo vbmeta recovery; do p=/dev/block/by-name/$n; if [ -e \"$p\" ]; then echo \"$n $(readlink -f \"$p\") $(blockdev --getsize64 \"$p\" 2>/dev/null)\"; fi; done"')
Add-Section "Panel nodes in device tree" (Adb-Read 'su -c "find /sys/firmware/devicetree/base -maxdepth 7 -type d \\( -iname \"*panel*\" -o -iname \"*dsi*\" \\) -print 2>/dev/null | head -80"')
Add-Section "Panel and display kernel messages" (Adb-Read 'su -c "dmesg 2>/dev/null | grep -iE \"panel|mdss|display|dsi|drm\" | tail -100"')

$out = Join-Path (Get-Location) "joyeuse-device-report.txt"
$report | Set-Content -Path $out -Encoding UTF8
Write-Host "Готово. Отчёт сохранён: $out"
Write-Host "Перед отправкой проверьте его содержимое и удалите любые данные, которые не хотите раскрывать."
