# Рассвет ОС — порт на Redmi Note 9 Pro (joyeuse)

## Подтверждённая сборка ядра

Ветка `mobile/joyeuse-mainline-kernel` собирает ARM64-ядро из `sm7125-mainline/linux`, ref `linux-6.14.7`, и DTB-варианты Huaxing/Tianma. Результат — отдельный kernel artifact; он не является образом для запуска.

## Этап ARM64 rootfs

Workflow `Build Rassvet Joyeuse ARM64 rootfs` собирает Debian Bookworm arm64 root filesystem с systemd, NetworkManager, Weston, Qt 6/QML, русской локалью и первой оболочкой «Рассвет». Это уже целевая ARM64 пользовательская среда, но пока не готовый образ телефона.

Артефакт содержит:
- ARM64 root filesystem в tar.zst;
- контрольную сумму SHA-256;
- BUILD-INFO с явным статусом сборки.

В нём намеренно нет ядра, initramfs, Android boot image, vendor_boot или DTBO. Он не загружается на телефон самостоятельно и не предназначен для fastboot.

## Что остаётся до первого запуска

1. Установить фактический вариант панели дисплея (Huaxing или Tianma) и проверить остальные аппаратные ревизии.
2. Исследовать текущую схему загрузки устройства: boot image header, boot/vendor_boot, DTBO, разделы и vendor firmware — только чтением.
3. Подготовить совместимые initramfs и загрузочную упаковку, не меняя разделы.
4. Проверить поддержку дисплея, тачскрина, USB, Wi-Fi, аудио и питания в ядре.
5. Отдельно доказать безопасный способ временной загрузки именно на этом устройстве.

## Защита устройства

Android, пользовательские данные и Magisk должны оставаться нетронутыми. До отдельной проверки загрузочной цепочки запрещены `fastboot flash`, `fastboot erase` и любые записи в `boot`, `vendor_boot`, `dtbo`, `vbmeta` и другие разделы.
