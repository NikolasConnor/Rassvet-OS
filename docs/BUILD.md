# Сборка через GitHub Actions

## Запуск

1. Откройте вкладку **Actions** репозитория.
2. Выберите **Build Rassvet OS ISO**.
3. Нажмите **Run workflow** на ветке `main`.
4. Дождитесь завершения job.
5. Скачайте artifact `rassvet-os-0.1.0-alpha-iso`.

Внутри находятся ISO, `SHA256SUMS` и `BUILD-INFO.txt`.

## Среда сборки

GitHub Actions Ubuntu 24.04 устанавливает live-build, debootstrap, squashfs-tools, xorriso и GRUB. Образ собирается для amd64 на базе Debian Bookworm.

## Диагностика

Если сборка завершается ошибкой, откройте упавший шаг и сохраните полный лог. Не меняйте версии пакетов наугад: сначала определите точную ошибку APT или live-build.

## Воспроизводимость

Workflow фиксирует архитектуру и релиз Debian. Для строгой побитовой воспроизводимости в дальнейшем потребуется Debian snapshot, фиксация версий пакетов и инструментов.
