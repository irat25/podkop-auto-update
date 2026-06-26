# Podkop Auto Update

Автообновление Podkop для OpenWrt: проверяет последний release `itdoginfo/podkop` на GitHub и при появлении новой версии запускает официальный установщик Podkop.

Официальный установщик Podkop:

```sh
sh <(wget -O - https://raw.githubusercontent.com/itdoginfo/podkop/refs/heads/main/install.sh)
```

На OpenWrt стандартный `/bin/sh` обычно не поддерживает конструкцию `<(...)`, поэтому этот проект скачивает тот же `install.sh` во временный файл и запускает его через `sh`. Источник обновления остается тем же.

## Установка в одну строку

```sh
wget -O - https://raw.githubusercontent.com/irat25/podkop-auto-update/main/install.sh | sh
```

По умолчанию проверка идет каждые 30 минут.

## Управление

Проверить статус:

```sh
/usr/libexec/podkop-auto-update-luci status
```

Проверить наличие обновления без установки:

```sh
/root/podkop-auto-update.sh check
```

Принудительно запустить обновление:

```sh
/root/podkop-auto-update.sh force
```

Включить cron:

```sh
/usr/libexec/podkop-auto-update-luci enable
```

Выключить cron:

```sh
/usr/libexec/podkop-auto-update-luci disable
```

Посмотреть лог:

```sh
tail -120 /root/podkop-auto-update.log
```

Файл состояния:

```sh
cat /root/podkop-auto-update.state
```

## Что устанавливается

- `/root/podkop-auto-update.sh` - основной скрипт проверки и обновления.
- `/usr/libexec/podkop-auto-update-luci` - helper для статуса, включения/выключения cron и ручного запуска.
- Запись в `/etc/crontabs/root`:

```sh
*/30 * * * * /root/podkop-auto-update.sh
```

## Логика работы

1. Получает latest release из `https://api.github.com/repos/itdoginfo/podkop/releases/latest`.
2. Сравнивает его с текущей версией из `/usr/bin/podkop show_version`.
3. Если версия отличается, делает backup конфигурации Podkop.
4. Скачивает официальный `install.sh` из `https://raw.githubusercontent.com/itdoginfo/podkop/refs/heads/main/install.sh`.
5. Запускает установщик через `sh`.
6. Записывает результат в `/root/podkop-auto-update.log` и `/root/podkop-auto-update.state`.

## Важно

Если официальный установщик Podkop остановится с ошибкой `Insufficient space in flash`, нужно освободить место в overlay или обновлять только IPK-пакеты вручную. Этот проект намеренно использует официальный installer Podkop, как в команде выше.
