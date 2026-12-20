# Локальная сборка Рассвета на Windows 11

Целевая машина: Windows 11, 8 ГБ RAM. Сборка выполняется внутри WSL2 Ubuntu; телефон не подключать для прошивки на этом этапе.

## 1. Установить WSL2

Открой PowerShell от имени администратора:

```powershell
wsl --install -d Ubuntu-24.04
```

Перезагрузи Windows, если установщик попросит. Запусти Ubuntu из меню Пуск и создай Linux-пользователя.

## 2. Ограничить ресурсы WSL

Создай файл `%UserProfile%\.wslconfig` со следующим содержимым:

```ini
[wsl2]
memory=4GB
processors=2
swap=4GB
localhostForwarding=true
```

Применить настройки из PowerShell:

```powershell
wsl --shutdown
```

## 3. Подготовить Ubuntu

В терминале Ubuntu:

```bash
sudo apt update
sudo apt install -y git curl wget ca-certificates build-essential bc bison flex   libssl-dev libelf-dev device-tree-compiler dwarves kmod   gcc-aarch64-linux-gnu binutils-aarch64-linux-gnu   python3 python3-pip rsync cpio xz-utils zstd
```

## 4. Получить проект

```bash
git clone https://github.com/NikolasConnor/Rassvet-OS.git
cd Rassvet-OS
git fetch origin
git switch architecture/joyeuse-reuse-halium
```

## 5. Правила сборки на 8 ГБ

- Начинать с `-j2`, не использовать `-j$(nproc)`.
- Хранить рабочую копию внутри Linux-файловой системы WSL (например, `~/src`), а не в `/mnt/c`.
- Не запускать одновременно несколько полных сборок.
- Не собирать kernel и rootfs параллельно.
- Проверять свободное место перед сборкой; желательно иметь не менее 40 ГБ свободного места.
- Если Windows начинает активно использовать файл подкачки, остановить сборку и снизить параллелизм до `-j1`.

Сборка локально пока не создаёт безопасный установочный ZIP. Сначала необходимо закончить исследование совместимости Halium/vendor/firmware для joyeuse.
