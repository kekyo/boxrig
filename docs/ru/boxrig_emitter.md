# Вывести управляющую последовательность для проверки

[English](../en/boxrig_emitter.md) · [العربية](../ar/boxrig_emitter.md) · [Español](../es/boxrig_emitter.md) · [Français](../fr/boxrig_emitter.md) · [हिन्दी](../hi/boxrig_emitter.md) · [日本語](../ja/boxrig_emitter.md) · [한국어](../ko/boxrig_emitter.md) · [Português](../pt/boxrig_emitter.md) · Русский · [简体中文](../zh-CN/boxrig_emitter.md)

Используя `boxrig_emitter`, можно поочерёдно пробовать цвета, курсор, изображения, ввод клавиш и т. п. и проверять отображение и реакцию терминала. Это CLI-инструмент для вывода тестовых символов, управляющей последовательности и запросов. Его можно запускать и на терминалах, отличных от boxrig. Если вы хотите узнать результаты отображения, начните с короткого примера выполнения на этой странице. Если вам нужно изучить интерпретацию отправленной последовательности байтов и область поддержки, перейдите к руководству по спецификации в конце.

## Сборка и выполнение

Версию для Linux создают с помощью `make native`, а версию для Windows — с помощью `make win32`. Если требуется только инструмент, можно напрямую указать следующий результат.

```sh
make build/boxrig_emitter/posix/boxrig_emitter
./build/boxrig_emitter/posix/boxrig_emitter --help
```

Версия для Windows — это `build\boxrig_emitter\win32\amd64\boxrig_emitter.exe` и `i686\boxrig_emitter.exe`. Она не обязана иметь тот же ABI, что и терминал, в котором будет запускаться, но выберите версию, которую может запустить ОС.

## Первая проверка

Ниже приведён пример проверки символа Backspace в X11-терминале boxrig. Можно увидеть, что буква C в конце `ABC` исчезает, и остаётся `AB`. Сначала создайте также `boxrig_term` в [руководстве по сборке](./building.md#сборка-для-linux).

```sh
./build/boxrig_term/x11/boxrig_term -- \
    ./build/boxrig_emitter/posix/boxrig_emitter -t backspace
```

Кейс после вывода `ABC` удаляет последнюю букву C с помощью BS и пробела. Сравните описание `EXPECT` с отображением от `BEGIN` до `END` и убедитесь, что остаётся `AB`. Чтобы опустить ожидание Enter при завершении, добавьте `--no-hold`.

```sh
./build/boxrig_emitter/posix/boxrig_emitter -t backspace --no-hold
```

## Выбрать случай

Ниже приведена команда для проверки списка доступных случаев, прочтения описания Kitty graphics, а затем выполнения этого случая. При выполнении её на соответствующем терминале можно увидеть отображение с использованием передачи и размещения изображений.

```sh
./build/boxrig_emitter/posix/boxrig_emitter --list
./build/boxrig_emitter/posix/boxrig_emitter --describe kitty-image-static
./build/boxrig_emitter/posix/boxrig_emitter -t kitty-image-static
```

`--list` перечисляет имя, категорию и тип ввода-вывода, а `--describe` отображает ожидаемый результат и операцию. Для `-t` указывается одно имя. Ниже приведён пример отображения `kitty-image-static` с помощью `boxrig_term`.

![Пример отображения Kitty graphics](../../images/kitty-image-static.png)

## Проверка вывода и ответа

Пожалуйста, отдельно проверьте факт вывода и результат о том, что представление было правильно интерпретировано.

`output` — случай наблюдения за отображением, `round-trip` — случай считывания ответа от терминала, `interactive` — случай, когда пользователь вводит клавиши и т. п. `frontend` пытается выполнить операции, которые невозможно вызвать только управляющей последовательностью, например изменение размера или текст в процессе ввода от IME.

`--no-hold` опускает ожидание в конце. Это не спецификация для автоматизации самих запросов или интерактивных операций. Даже если сохранять только вывод в файл, ответы терминала и отрисовку проверить невозможно. Существующая автоматическая проверка в [tests/test_emitter.c](../../tests/test_emitter.c) сопоставляет фактический вывод с результатами core.

Случаи с `host-effect` также затрагивают состояния вне экрана, такие как заголовок, буфер обмена, уведомления и т. п. `clipboard-write` изменяет содержимое на `boxrig clipboard fixture`, а `clipboard-read` возвращает содержимое дочернему процессу, если это разрешено. Чтение из привязанного терминала по умолчанию отклоняется. Для уведомлений и внешних изображений требуются `BOXRIG_ALLOW_NOTIFICATIONS=1` и `BOXRIG_ALLOW_GRAPHICS_EXTERNAL=1` соответственно.

Даже при настройке разрешений операция не увенчается успехом, если у целевого устройства отсутствует соответствующая функция. Например, встроенный терминал native Wayland не подключён к OSC 52 provider. В Windows также влияет повторная выдача управляющей последовательности с помощью ConPTY. Пожалуйста, также ознакомьтесь с [поддержкой по окружениям](./reference/platform-support.md).

## Список случаев

`--list` исполняемого файла — это текущий список. Ниже приведены все случаи, сгруппированные по назначению.

| Назначение | Имя кейса |
| --- | --- |
| Сообщение | `transport-bytes` |
| Символ | `text-ascii`, `text-cjk`, `text-combining`, `text-long-grapheme`, `text-ligatures`, `text-complex-scripts`, `text-bidi`, `text-emoji`, `text-ambiguous-width`, `text-invalid-utf8` |
| C0・ESC | `backspace`、`c0-controls`、`cancel-recovery`、`esc-indexing`、`character-sets`、`terminal-reset` |
| Курсор и редактирование | `cursor-movement`, `character-editing`, `line-scrolling`, `tab-stops`, `erase-display`, `erase-line`, `selective-erase`, `margins`, `save-restore-soft-reset`, `cursor-style-protection` |
| Режим | `standard-modes`, `private-modes`, `alternate-screen-modes`, `title-stack` |
| Оформление и цвета | `sgr-attributes`, `sgr-ansi-colors`, `sgr-extended-colors`, `sgr-underline-styles` |
| OSC | `osc-titles`、`osc-working-directory`、`osc-hyperlink`、`osc-palette`、`osc-dynamic-colors`、`clipboard-write`、`desktop-notification`、`desktop-notification-options` |
| Изображение | `kitty-image-static`, `kitty-image-external`, `kitty-animation-direct`, `kitty-animation-client`, `kitty-animation-loop`, `kitty-animation-compose` |
| Запрос | `query-cursor-position`, `query-device-status`, `query-device-attributes`, `query-modes`, `query-decrqss`, `query-colors`, `clipboard-read`, `notification-query`, `query-kitty-graphics`, `query-kitty-keyboard` |
| Диалоговый ввод | `input-key`, `input-application-cursor`, `input-application-keypad`, `input-kitty-keyboard`, `input-paste`, `input-focus`, `input-mouse`, `input-ime-commit` |
| Операции с окнами | `frontend-resize`, `frontend-scrollback`, `frontend-font-zoom`, `frontend-ime-preedit` |
| Восстановление из состояния несовместимости | `safe-no-op`, `unsupported-recovery` |

## Руководство по соответствующим спецификациям

Значения управляющей последовательности и ответа см. в [последовательностях терминала](./reference/terminal-sequences.md), формат изображения и верхний предел — в [спецификации изображения](./reference/graphics.md), условия для ОС, IME и отрисовки — в [совместимости по среде](./reference/platform-support.md). Настройки boxrig_term находятся в [прилагаемом терминале](./boxrig_term.md).

[Содержание документации](./index.md)
