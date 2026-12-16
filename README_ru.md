# boxrig

Библиотека на C99 для встраивания терминала в приложения.

![boxrig](./images/boxrig-128.png)

[![Project Status: Active – The project has reached a stable, usable state and is being actively developed.](https://www.repostatus.org/badges/latest/active.svg)](https://www.repostatus.org/#active)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

---

[English](./README.md) · [العربية](./README_ar.md) · [Español](./README_es.md) · [Français](./README_fr.md) · [हिन्दी](./README_hi.md) · [日本語](./README_ja.md) · [한국어](./README_ko.md) · [Português](./README_pt.md) · Русский · [简体中文](./README_zh-CN.md)

> Это машинный перевод [японского оригинала](./README_ja.md). В тексте возможны ошибки. Будем рады исправлениям через pull request.

## Что такое boxrig?

С помощью boxrig можно создать терминал, который отображает вывод командной оболочки или отдельной команды и принимает ввод с клавиатуры и мыши.

boxrig отвечает за оформление текста, прокрутку, показ изображений, работу с методами ввода (IME) и выделение текста. С библиотекой можно подключиться к локальной оболочке или удалённому серверу, а также создать эмулятор текстового терминала.

Представьте себе терминальную часть `xterm` в виде библиотеки, которую можно использовать в разных приложениях. boxrig поддерживает современные расширенные escape-последовательности, предоставляет элементы интерфейса терминала и предлагает API для разных платформ.

Публичный API соответствует стандарту C99. Его можно вызывать из C++ или через интерфейс вызова внешних функций (FFI).

## Возможности

- Поддержка разных языков, UTF-8, комбинируемых символов, эмодзи, двунаправленного текста и резервных шрифтов
- 16 и 256 цветов, RGB, оформление текста, курсор, прокрутка и переключение экранов
- Вывод изображений в терминале по протоколу Kitty graphics
- Ввод с клавиатуры и мыши, вставка текста
- Выделение и копирование текста, поиск, отслеживание появления строк и подсветка результатов распознавания
- Ввод текста и показ ещё не подтверждённых символов через IBus, fcitx 5/4 и Win32 IME
- Настройка шрифтов, цветов, фона, прозрачности и полос прокрутки
- Поддержка X11, Wayland, GTK 3/4 и Windows (Win32)
- Поддержка Arduino и ESP-IDF на базе [LovyanGFX](https://github.com/lovyan03/LovyanGFX)
- Аппаратное ускорение с помощью OpenGL (GL3, EGL), Direct2D и Direct3D

На снимках экрана показан пример терминала `boxrig_term`. Сведения о доступности отдельных функций приведены в [обзоре поддержки](./docs/ru/compatibility.md).

Командная оболочка в boxrig

![Пример работы с оболочкой](./images/shell.png)

Изображение в терминале с помощью Kitty graphics

![Вывод изображения по протоколу Kitty graphics](./images/kitty-image-static.png)

Прозрачный фон

В этом примере [elder-terms](https://github.com/kekyo/elder-terms/) накладывает изображение на фон терминала и делает фон полупрозрачным.

![Пример прозрачного фона](./images/transparent-background.png)

Обложка альбома, которую [scheme-cd-ripper cover-art](https://github.com/kekyo/scheme-cd-ripper/) выводит через Kitty graphics

![scheme-cd-ripper cover-art](./images/scheme-cd-ripper.png)

Команда boxrig также разрабатывает терминал [elder-terms](https://github.com/kekyo/elder-terms/). Попробуйте его, чтобы увидеть, как разные возможности boxrig работают в реальном приложении.

Чтобы опробовать boxrig на встраиваемом устройстве, запустите демонстрацию для [ESP-WROVER-KIT](https://documentation.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp-wrover-kit/user_guide.html).

![ESP-WROVER-KIT](./images/boxrig-wifi-with-kitty-graphics-compact.webp)

## Примеры кода

В состав boxrig входят две библиотеки, boxrig core и boxrig UI.

- boxrig core разбирает и интерпретирует последовательности байтов, хранит символы и их атрибуты, следит за состоянием экрана и историей прокрутки. Библиотека не зависит от оконной системы и устройств ввода-вывода, поэтому её можно использовать со своим механизмом отрисовки. Она позволяет извлекать и искать текст, а также преобразовывать ввод в последовательности байтов для отправки. Отрисовку, приём ввода с устройств и обмен данными подключает приложение.
- boxrig UI использует boxrig core для вывода на экран и приёма ввода с конкретных устройств. С помощью API библиотеки можно встроить в приложение виджет X11 или элемент управления Win32 и управлять им с помощью нескольких строк кода.

Ниже приведены фрагменты приложений, в которых используются boxrig UI и boxrig core.

### Как добавить терминал в приложение

В X11 последовательно создайте терминал, модель интерфейса и компонент с дочерним окном.

В этом примере используется boxrig UI. Предполагается, что вы уже подготовили соединение с X11 `display` и родительское окно `window`.

```c
    // Получить настройки boxrig UI
    boxrig_terminal_config config = boxrig_terminal_config_default();
    boxrig_x11_terminal_component_config ui_config =
        boxrig_x11_terminal_component_config_default();

    boxrig_terminal *terminal = NULL;
    boxrig_ui_model *model = NULL;
    boxrig_x11_terminal_component *component = NULL;
    ui_config.view.blink.text_enabled = false;
    ui_config.view.blink.cursor_enabled = false;

    // Инициализировать boxrig UI
    if (boxrig_terminal_create(&config, &terminal) != BOXRIG_STATUS_OK ||
        boxrig_ui_model_create(terminal, &model) != BOXRIG_UI_OK ||
        boxrig_x11_terminal_component_create_child(
            display, window, model, &ui_config, &component) != BOXRIG_UI_OK) {
        goto cleanup;
    }
```

Разместите компонент в родительском окне и подключите его к циклу обработки событий. Чтобы вывести текст, передайте полученные данные терминалу, синхронизируйте изменения и запустите отрисовку.

Следующий фрагмент выводит «Hello boxrig UI!» красным цветом.

```c
    // Строка с escape-последовательностью, которая задаёт красный цвет текста
    const uint8_t text[] = "\033[31mHello boxrig UI!\033[0m";

    size_t consumed = 0;
    boxrig_ui_component_frame_result frame;

    // Передать строку в boxrig и отобразить её с помощью boxrig UI
    if (boxrig_terminal_feed(terminal, text, sizeof(text) - 1, &consumed)
            != BOXRIG_STATUS_OK || consumed != sizeof(text) - 1 ||
        boxrig_ui_model_synchronize(model) != BOXRIG_UI_OK ||
        boxrig_x11_terminal_component_frame(component, &frame) != BOXRIG_UI_OK) {
        goto cleanup;
    }
```

При завершении работы сначала освободите объекты, которые ссылаются на другие объекты. Затем закройте родительское окно и соединение с X11.

```c
cleanup:
    // Освободить ресурсы
    boxrig_x11_terminal_component_destroy(component);
    boxrig_ui_model_destroy(model);
    boxrig_terminal_destroy(terminal);
```

Полный пример приведён в [пошаговом руководстве по boxrig UI](./docs/ru/step-by-step/step-by-step-ui.md#реализация-первой-версии).

### Как разобрать вывод терминала без экрана

С помощью одной лишь boxrig core можно получить символы и их атрибуты после обработки управляющих последовательностей. В примере ниже терминал получает строку с указанием красного цвета текста. Затем программа считывает из первой ячейки символ `H` и номер цвета `1`.

```c
    // Получить настройки boxrig
    boxrig_terminal_config config = boxrig_terminal_config_default();

    // Строка с escape-последовательностью, которая задаёт красный цвет текста
    const uint8_t text[] = "\033[31mHello\033[0m";

    boxrig_terminal *terminal = NULL;
    size_t consumed = 0;
    boxrig_cell_view cell;
    int result = 1;

    // Инициализировать boxrig core
    if (boxrig_terminal_create(&config, &terminal) != BOXRIG_STATUS_OK)
        return 1;

    // Передать строку в boxrig и получить данные для отрисовки
    if (boxrig_terminal_feed(terminal, text, sizeof(text) - 1, &consumed)
            != BOXRIG_STATUS_OK || consumed != sizeof(text) - 1 ||
        boxrig_terminal_get_cell(terminal, 0, 0, &cell) != BOXRIG_STATUS_OK)
        goto cleanup;

    // Вывести полученные данные и проверить цвет
    if (cell.foreground.kind != BOXRIG_COLOR_INDEXED)
        goto cleanup;
    printf("%.*s color=%u\n", (int)cell.text_length, cell.text,
        (unsigned int)cell.foreground.index);
    result = cell.text_length == 1 && cell.text[0] == 'H' &&
        cell.foreground.index == 1 ? 0 : 1;
cleanup:
    // Освободить ресурсы
    boxrig_terminal_destroy(terminal);
    return result;
```

В этом примере программа просто выводит полученные данные. При работе с boxrig core приложение само рисует содержимое терминала. Например, узнав, что текст должен быть красным, используйте средства своей платформы, чтобы вывести его этим цветом.

Полный пример приведён в [руководстве по созданию терминала на основе boxrig core](./docs/ru/step-by-step/step-by-step-core.md).

## Выбор библиотек

| Задача | Что использовать |
| --- | --- |
| Встроить терминал в существующее окно | boxrig UI и компонент для X11, GTK 3/4, Wayland без дополнительных оболочек или Win32 |
| Вывести терминал на экран микроконтроллера | [boxrig UI для LovyanGFX](./docs/ru/platforms/lovyangfx.md). В Arduino IDE, PlatformIO и ESP-IDF используется одна и та же библиотека. Набор функций можно выбрать при сборке. |
| Реализовать собственную отрисовку | boxrig core и при необходимости общий интерфейс или API отрисовки |
| Обмениваться данными с оболочкой или другим процессом | Сеанс и псевдотерминал (PTY) для POSIX или Win32 |
| Использовать OpenGL или Direct3D 11 | Библиотека отрисовки с поддержкой выбранной технологии |

Окно, цикл событий и подключение к другой стороне обеспечивает приложение. Роли компонентов описаны в разделе [«Основные понятия»](./docs/ru/architecture.md). Требования к ОС зависят от выбранного уровня. Например, для PTY в Windows требуется Windows 10 версии 1809 или новее. Подробнее см. в [обзоре поддержки](./docs/ru/compatibility.md).

Набор файлов для распространения с приложением Windows зависит от выбора между статической компоновкой и DLL, а также от варианта ConPTY. См. [условия распространения](./docs/ru/reference/distribution.md).

---

## Начало работы

Выберите среду и способ использования в [руководстве для начинающих](./docs/ru/getting-started.md). Если вы собираете библиотеку из исходного кода, перейдите к разделу [«Сборка и установка»](./docs/ru/building.md).

Чтобы освоить библиотеку на практике, выберите руководство по своей задаче.

- [Встроить терминал с помощью boxrig UI](./docs/ru/step-by-step/step-by-step-ui.md)
- [Создать терминал на основе boxrig core](./docs/ru/step-by-step/step-by-step-core.md)
- [Запустить пример терминала из комплекта поставки](./docs/ru/boxrig_term.md)
- [Опробовать вывод управляющих последовательностей](./docs/ru/boxrig_emitter.md)

## Подробные руководства

В [оглавлении документации](./docs/ru/index.md) вы найдёте инструкции по встраиванию терминала, описания отдельных функций и поддерживаемых спецификаций. Если вы только знакомитесь с библиотекой, начните с вводного руководства и затем переходите к нужным функциям.

Выбирая функции для своего приложения, вы можете влиять на размер кода ядра и расход памяти каждого терминала. Для соединений с кодировкой, отличной от UTF-8, можно зарегистрировать отдельный преобразователь для каждого терминала. См. разделы [«Выбор функций и размер ядра»](./docs/ru/core-features.md) и [«Преобразователи кодировок»](./docs/ru/encoding-hooks.md).

---

## Лицензия

boxrig распространяется по [лицензии MIT](./LICENSE). Для сторонних библиотек и файлов, включённых в дистрибутив, действуют соответствующие лицензии. См. [сведения о лицензиях сторонних компонентов](./packaging/licenses/README_ru.md).
