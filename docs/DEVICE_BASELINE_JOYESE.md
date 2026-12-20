# Аппаратная база joyeuse: повторное использование готового порта

Статус: исследование и план интеграции. Документ не является инструкцией по прошивке.

## Подтверждённые исходные проекты

- Device port UBports: https://gitlab.com/ubports/porting/community-ports/android10/xiaomi-redmi-note-9-pro/xiaomi-miatoll — ветка `focal`.
- Kernel UBports: https://gitlab.com/ubports/porting/community-ports/android10/xiaomi-redmi-note-9-pro/kernel-xiaomi-sm6250 — ветка `halium-10.0-release`.
- В device port есть `deviceinfo`, `build.sh`, CI-конфигурация и Apache-2.0 LICENSE.
- В kernel repository есть `arch/arm64/configs/cust_defconfig`.
- Автоматический аудит источников выполняет `.github/workflows/audit-ubports-joyeuse.yml`: фиксирует commit SHA и сохраняет выбранные исходники как CI artifact.

## Устройство и несовместимость базовой прошивки

- Цель: Xiaomi Redmi Note 9 Pro Global, codename `joyeuse`, семейство `miatoll`.
- SoC: Qualcomm SM7125 / Snapdragon 720G, ARM64.
- Страница UBports требует штатную Android 10 firmware для установки порта.
- На целевом телефоне проекта сейчас MIUI 14 Global / Android 12.
- Следовательно, нельзя считать порт совместимым с текущей прошивкой без отдельной проверки vendor blobs, firmware и загрузочных разделов.

Официальная карточка: https://devices.ubuntu-touch.io/device/joyeuse/

## Принцип интеграции

Нельзя переименовать Ubuntu Touch ZIP в Рассвет и называть это собственной ОС. Используем аппаратные наработки: device configuration, init, kernel config, HAL и совместимые открытые компоненты. Собственная часть Рассвета — userspace, интерфейс, системные приложения, настройки, API, обновления и брендирование.

## Целевая архитектура

- Аппаратный слой: проверенные компоненты joyeuse и необходимые vendor blobs.
- Ядро: сначала оценить Halium 10 kernel 4.14 и его соответствие firmware; mainline SM7125 kernel из текущего workflow остаётся отдельной экспериментальной веткой.
- Userspace: Linux ARM64.
- Службы: systemd и D-Bus.
- Графика: Wayland.
- UI: Qt 6 / QML, собственная Рассвет Shell.
- Android APK: отдельный будущий слой совместимости.

## Порядок работ

1. Получить и зафиксировать точные commit SHA device port и kernel.
2. Разобрать `deviceinfo`, `build.sh`, CI, kernel config, firmware/vendor требования и разделы.
3. Составить таблицу соответствия текущей MIUI 14 Android 12 и требуемой Android 10 firmware.
4. Проверить лицензии и допустимость распространения каждого компонента.
5. Подготовить воспроизводимую сборку на ПК; на 8 ГБ RAM использовать WSL2 с лимитом 4 ГБ, 2 CPU и swap 4 ГБ.
6. Запустить собственный Рассвет userspace в VM независимо от телефона.
7. Только после решения проблемы vendor/firmware собирать тестовый boot/initramfs.
8. OrangeFox ZIP создавать последним, с проверкой модели и отказом на неподдерживаемой конфигурации.

## Запрет на преждевременную прошивку

До тестовой установки должны быть подтверждены совместимые firmware/vendor, kernel + DTB + modules, initramfs, fstab, динамические разделы, FBE, recovery и полный путь восстановления MIUI. Пока это не подтверждено, все артефакты — только исследовательские.
