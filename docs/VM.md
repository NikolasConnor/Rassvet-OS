# Запуск ISO в виртуальной машине Windows 11

## VirtualBox

Рекомендуемые параметры:

- Имя: Рассвет ОС 0.1.0-alpha
- Тип: Linux; версия: Debian (64-bit)
- RAM: 8192 MB (минимум 4096 MB)
- CPU: 4 (минимум 2)
- Диск: VDI, динамический, 64 GB
- EFI: включить
- Видео: 128 MB
- Сеть: NAT
- Оптический привод: ISO Рассвет ОС

Загрузитесь с подключённого ISO и выберите live-среду.

## QEMU

Создайте виртуальный диск один раз:

```powershell
qemu-img create -f qcow2 rassvet.qcow2 64G
```

Запуск:

```powershell
qemu-system-x86_64 -machine q35 -m 8192 -smp 4 -cpu max -drive file=rassvet.qcow2,if=virtio,format=qcow2 -cdrom .\rassvet-os-0.1.0-alpha-amd64.iso -boot d -device virtio-vga -device virtio-net-pci,netdev=n0 -netdev user,id=n0
```

## Графическая среда

Войдите в live-сессию и выполните:

```bash
start-rassvet
```

Если Weston не запускается, приложите лог `/tmp/rassvet-weston.log`.
