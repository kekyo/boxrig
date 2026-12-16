# boxrig

مكتبة بلغة C99 لإضافة طرفية إلى تطبيقاتك.

![boxrig](./images/boxrig-128.png)

[![Project Status: Active – The project has reached a stable, usable state and is being actively developed.](https://www.repostatus.org/badges/latest/active.svg)](https://www.repostatus.org/#active)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

---

[English](./README.md) · العربية · [Español](./README_es.md) · [Français](./README_fr.md) · [हिन्दी](./README_hi.md) · [日本語](./README_ja.md) · [한국어](./README_ko.md) · [Português](./README_pt.md) · [Русский](./README_ru.md) · [简体中文](./README_zh-CN.md)

> تُرجمت هذه الوثائق آليًا عن [الأصل الياباني](./README_ja.md) وقد تحتوي على أخطاء. نرحّب بطلبات السحب لتصحيحها.

## ما هي boxrig؟

تتيح لك مكتبة boxrig إنشاء تطبيق طرفية يعرض مخرجات الصدفة أو أي أمر على الشاشة، ويستقبل الإدخال من لوحة المفاتيح والفأرة.

تتولى boxrig تنسيق النصوص والتمرير وعرض الصور ودعم أساليب الإدخال (IME) وتحديد النص. يمكنك ربط الطرفية بصدفة محلية أو بخادم بعيد، أو إنشاء محاكي طرفية نصية.

يمكنك تصوّرها كمكتبة تتيح إعادة استخدام وظائف الطرفية في `xterm` ضمن تطبيقات مختلفة. وتضيف boxrig دعمًا لتسلسلات الإفلات الموسّعة الحديثة، وتوفّر عناصر واجهة الطرفية وواجهة برمجة تطبيقات (API) تناسب بيئات متعددة.

تتبع واجهة البرمجة العامة معيار C99. ويمكنك استدعاؤها من C++ أو عبر واجهة استدعاء الدوال الخارجية (FFI).

## الميزات

- عرض النصوص بلغات متعددة مع دعم UTF-8 والمحارف المركّبة والرموز التعبيرية والنصوص ثنائية الاتجاه والخطوط البديلة
- دعم 16 و256 لونًا وألوان RGB، وتنسيق النص، والتحكم في المؤشر والتمرير والتبديل بين الشاشات
- عرض الصور داخل الطرفية باستخدام بروتوكول Kitty graphics
- الإدخال بلوحة المفاتيح والفأرة ولصق النصوص
- تحديد النص ونسخه والبحث فيه ومراقبة ظهور سلاسل نصية وتمييز نتائج التعرّف
- إدخال النص وعرضه قبل تأكيده باستخدام IBus وfcitx 5/4 وWin32 IME
- ضبط الخطوط والألوان والخلفية والشفافية وأشرطة التمرير
- دعم X11 وWayland وGTK 3/4 وWindows (Win32)
- دعم Arduino وESP-IDF باستخدام [LovyanGFX](https://github.com/lovyan03/LovyanGFX) للرسم
- تسريع الرسم باستخدام OpenGL (GL3 وEGL) وDirect2D وDirect3D

تُظهر لقطات الشاشة التالية الطرفية المرفقة كمثال `boxrig_term`. راجع [نطاق الدعم](./docs/ar/compatibility.md) لمعرفة الميزات المتاحة في كل بيئة.

عرض الصدفة في boxrig

![مثال لعرض الصدفة](./images/shell.png)

عرض صورة في الطرفية باستخدام Kitty graphics

![صورة معروضة باستخدام Kitty graphics](./images/kitty-image-static.png)

خلفية شفافة

يوضح هذا المثال من [elder-terms](https://github.com/kekyo/elder-terms/) كيفية وضع صورة فوق خلفية الطرفية وإضافة الشفافية إليها.

![مثال لخلفية شفافة](./images/transparent-background.png)

غلاف ألبوم يعرضه [scheme-cd-ripper cover-art](https://github.com/kekyo/scheme-cd-ripper/) باستخدام Kitty graphics

![scheme-cd-ripper cover-art](./images/scheme-cd-ripper.png)

يطوّر فريق boxrig أيضًا طرفية [elder-terms](https://github.com/kekyo/elder-terms/). جرّبها لترى كيف تعمل ميزات boxrig المتنوعة في تطبيق فعلي.

لتجربة boxrig على جهاز مضمّن، يمكنك تشغيل العرض التجريبي الخاص بلوحة [ESP-WROVER-KIT](https://documentation.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp-wrover-kit/user_guide.html).

![ESP-WROVER-KIT](./images/boxrig-wifi-with-kitty-graphics-compact.webp)

## أمثلة برمجية

تتألف boxrig من مكتبتين هما boxrig core وboxrig UI.

- تحلّل مكتبة boxrig core تسلسلات البايتات وتفسّرها، وتدير المحارف وسماتها وحالة الشاشة وسجل التمرير. وهي مستقلة عن نظام النوافذ وأجهزة الإدخال والإخراج، لذا يمكنك استخدامها مع نظام الرسم الخاص بك. كما تتيح استخراج النصوص والبحث فيها وتحويل الإدخال إلى سلسلة بايتات جاهزة للإرسال. ويتولى تطبيقك ربطها بوظائف الرسم واستقبال الإدخال من الأجهزة والاتصال.
- تستخدم مكتبة boxrig UI مكتبة boxrig core للرسم واستقبال الإدخال عبر أجهزة محددة. وتتيح لك واجهة البرمجة دمج عناصر X11 أو عناصر تحكم Win32 في تطبيقك والتحكم فيها ببضعة أسطر من الشيفرة.

المقتطفات التالية مأخوذة من تطبيقات تستخدم boxrig UI وboxrig core.

### إضافة طرفية إلى تطبيق

في X11، أنشئ الطرفية أولًا، ثم نموذج واجهة المستخدم، ثم المكوّن الذي يضم نافذة فرعية.

يستخدم المثال التالي مكتبة boxrig UI ويفترض أنك أعددت اتصال X11 المسمّى `display` والنافذة الأم `window`.

```c
    // الحصول على إعدادات boxrig UI
    boxrig_terminal_config config = boxrig_terminal_config_default();
    boxrig_x11_terminal_component_config ui_config =
        boxrig_x11_terminal_component_config_default();

    boxrig_terminal *terminal = NULL;
    boxrig_ui_model *model = NULL;
    boxrig_x11_terminal_component *component = NULL;
    ui_config.view.blink.text_enabled = false;
    ui_config.view.blink.cursor_enabled = false;

    // تهيئة boxrig UI
    if (boxrig_terminal_create(&config, &terminal) != BOXRIG_STATUS_OK ||
        boxrig_ui_model_create(terminal, &model) != BOXRIG_UI_OK ||
        boxrig_x11_terminal_component_create_child(
            display, window, model, &ui_config, &component) != BOXRIG_UI_OK) {
        goto cleanup;
    }
```

ضع المكوّن داخل النافذة الأم واربطه بحلقة معالجة الأحداث. لعرض النص، مرّر البيانات الواردة إلى الطرفية ثم زامِن التغييرات وارسم المحتوى.

يعرض المقتطف التالي عبارة «Hello boxrig UI!» باللون الأحمر.

```c
    // سلسلة نصية تحتوي على تسلسل إفلات يضبط لون النص على الأحمر
    const uint8_t text[] = "\033[31mHello boxrig UI!\033[0m";

    size_t consumed = 0;
    boxrig_ui_component_frame_result frame;

    // تمرير السلسلة إلى boxrig وطلب رسمها من boxrig UI
    if (boxrig_terminal_feed(terminal, text, sizeof(text) - 1, &consumed)
            != BOXRIG_STATUS_OK || consumed != sizeof(text) - 1 ||
        boxrig_ui_model_synchronize(model) != BOXRIG_UI_OK ||
        boxrig_x11_terminal_component_frame(component, &frame) != BOXRIG_UI_OK) {
        goto cleanup;
    }
```

عند الإنهاء، حرّر أولًا الكائنات التي تشير إلى كائنات أخرى، ثم حرّر الكائنات المشار إليها. بعد ذلك أغلق النافذة الأم واتصال X11.

```c
cleanup:
    // تحرير الموارد
    boxrig_x11_terminal_component_destroy(component);
    boxrig_ui_model_destroy(model);
    boxrig_terminal_destroy(terminal);
```

تجد المثال كاملًا في [دليل boxrig UI خطوة بخطوة](./docs/ar/step-by-step/step-by-step-ui.md#تنفيذ-الإصدار-الأول).

### تفسير مخرجات الطرفية دون شاشة

يمكنك باستخدام boxrig core وحدها قراءة المحارف وسماتها بعد تفسير تسلسلات التحكم. يمرّر المثال التالي سلسلة تحدّد اللون الأحمر للنص، ثم يقرأ المحرف `H` ورقم اللون `1` من الخلية الأولى.

```c
    // الحصول على إعدادات boxrig
    boxrig_terminal_config config = boxrig_terminal_config_default();

    // سلسلة نصية تحتوي على تسلسل إفلات يضبط لون النص على الأحمر
    const uint8_t text[] = "\033[31mHello\033[0m";

    boxrig_terminal *terminal = NULL;
    size_t consumed = 0;
    boxrig_cell_view cell;
    int result = 1;

    // تهيئة boxrig core
    if (boxrig_terminal_create(&config, &terminal) != BOXRIG_STATUS_OK)
        return 1;

    // تمرير السلسلة إلى boxrig والحصول على البيانات اللازمة للرسم
    if (boxrig_terminal_feed(terminal, text, sizeof(text) - 1, &consumed)
            != BOXRIG_STATUS_OK || consumed != sizeof(text) - 1 ||
        boxrig_terminal_get_cell(terminal, 0, 0, &cell) != BOXRIG_STATUS_OK)
        goto cleanup;

    // عرض البيانات المقروءة والتحقق من اللون
    if (cell.foreground.kind != BOXRIG_COLOR_INDEXED)
        goto cleanup;
    printf("%.*s color=%u\n", (int)cell.text_length, cell.text,
        (unsigned int)cell.foreground.index);
    result = cell.text_length == 1 && cell.text[0] == 'H' &&
        cell.foreground.index == 1 ? 0 : 1;
cleanup:
    // تحرير الموارد
    boxrig_terminal_destroy(terminal);
    return result;
```

يكتفي هذا المثال بطباعة البيانات التي قرأها. عند استخدام boxrig core يتولى تطبيقك رسم محتوى الطرفية. فإذا عرفت من البيانات أن لون النص المطلوب هو الأحمر، استخدم إمكانات بيئة التشغيل لرسمه بهذا اللون.

تجد المثال كاملًا في [دليل إنشاء طرفية باستخدام boxrig core](./docs/ar/step-by-step/step-by-step-core.md).

## اختيار المكتبات

| الهدف | ما تحتاج إليه |
| --- | --- |
| دمج طرفية في نافذة موجودة | مكتبة boxrig UI ومكوّن X11 أو GTK 3/4 أو Wayland الأصلي أو Win32 |
| عرض طرفية على شاشة متحكّم دقيق | مكتبة [boxrig UI المخصّصة لـ LovyanGFX](./docs/ar/platforms/lovyangfx.md). يمكنك استخدام المكتبة نفسها مع Arduino IDE وPlatformIO وESP-IDF واختيار الميزات أثناء البناء. |
| تنفيذ الرسم بنفسك | مكتبة boxrig core مع إضافة واجهة المستخدم المشتركة أو واجهة برمجة الرسم عند الحاجة |
| الاتصال بصدفة أو عملية أخرى | جلسة اتصال وطرفية وهمية (PTY) بنظام POSIX أو Win32 |
| استخدام OpenGL أو Direct3D 11 | مكتبة رسم تدعم التقنية المطلوبة |

يوفّر التطبيق النافذة وحلقة الأحداث والطرف الآخر للاتصال. يشرح قسم [المفاهيم الأساسية](./docs/ar/architecture.md) دور كل مكوّن. تختلف متطلبات نظام التشغيل بحسب الطبقة المستخدمة. على سبيل المثال، يتطلب استخدام PTY في Windows الإصدار 1809 من Windows 10 أو أحدث. راجع [نطاق الدعم](./docs/ar/compatibility.md) للاطلاع على التفاصيل.

تعتمد الملفات التي ترفقها بتطبيق Windows على اختيار الربط الساكن أو مكتبات DLL، وعلى إصدار ConPTY الذي تستخدمه. راجع [شروط التوزيع](./docs/ar/reference/distribution.md).

---

## البدء

اختر بيئتك وطريقة الاستخدام في [دليل البدء](./docs/ar/getting-started.md). إذا كنت تريد بناء المكتبة من الشيفرة المصدرية، فانتقل إلى [البناء والتثبيت](./docs/ar/building.md).

إذا كنت تفضّل التعلّم بإنشاء تطبيق، فاختر الدليل المناسب لهدفك.

- [دمج طرفية باستخدام boxrig UI](./docs/ar/step-by-step/step-by-step-ui.md)
- [إنشاء طرفية باستخدام boxrig core](./docs/ar/step-by-step/step-by-step-core.md)
- [تشغيل مثال الطرفية المرفق](./docs/ar/boxrig_term.md)
- [اختبار الطرفية بإرسال تسلسلات التحكم](./docs/ar/boxrig_emitter.md)

## أدلة الاستخدام التفصيلية

يضم [فهرس الوثائق](./docs/ar/index.md) تعليمات الدمج وأدلة الميزات والمواصفات المدعومة. إذا كنت تستخدم المكتبة للمرة الأولى، فابدأ بدليل البدء، ثم انتقل إلى صفحات الميزات التي تحتاج إليها.

يمكنك ضبط حجم شيفرة النواة واستهلاك الذاكرة لكل طرفية باختيار الميزات اللازمة لتطبيقك. وإذا كان الاتصال يستخدم ترميزًا غير UTF-8، فيمكنك تسجيل محوّل لكل طرفية على حدة. راجع [اختيار ميزات النواة وحجمها](./docs/ar/core-features.md) و[استخدام محوّلات ترميز المحارف](./docs/ar/encoding-hooks.md).

---

## الترخيص

تتوفر boxrig بموجب [ترخيص MIT](./LICENSE). تخضع المكتبات المدمجة والملفات المرفقة بحزمة التوزيع لتراخيصها الخاصة. راجع [تراخيص المكوّنات الخارجية](./packaging/licenses/README_ar.md).
