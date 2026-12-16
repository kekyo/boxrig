# إخراج تسلسل التحكم والتحقق منه

[English](../en/boxrig_emitter.md) · العربية · [Español](../es/boxrig_emitter.md) · [Français](../fr/boxrig_emitter.md) · [हिन्दी](../hi/boxrig_emitter.md) · [日本語](../ja/boxrig_emitter.md) · [한국어](../ko/boxrig_emitter.md) · [Português](../pt/boxrig_emitter.md) · [Русский](../ru/boxrig_emitter.md) · [简体中文](../zh-CN/boxrig_emitter.md)

عند استخدام `boxrig_emitter`، يمكنك اختبار الألوان والمؤشر والصور وإدخال المفاتيح وغيرها واحدًا تلو الآخر، والتحقق من عرض الطرفية واستجابتها. إنه أداة سطر أوامر تُخرج أحرفًا للتحقق وتسلسل تحكم واستعلامات، ويمكن تشغيلها على طرفيات غير boxrig أيضًا. إذا كنت ترغب في معرفة نتائج العرض، فابدأ بأمثلة التشغيل القصيرة في هذه الصفحة. أما إذا كنت تريد فحص تفسير تسلسل البايتات المرسلة أو نطاق التغطية، فانتقل إلى دليل المواصفات في النهاية.

## البناء والتنفيذ

استخدم `make native` لبناء إصدار Linux و`make win32` لبناء إصدار Windows. إذا كنت تحتاج إلى الأدوات وحدها، فيمكنك تحديد أهداف البناء التالية مباشرةً.

```sh
make build/boxrig_emitter/posix/boxrig_emitter
./build/boxrig_emitter/posix/boxrig_emitter --help
```

إصدار Windows هو `build\boxrig_emitter\win32\amd64\boxrig_emitter.exe` و`i686\boxrig_emitter.exe`. لا يلزم أن يكون بنفس ABI الطرفية التي سيُشغَّل عليها، لكن يُرجى اختيار الإصدار الذي يمكن تشغيله على نظام التشغيل.

## التحقق الأولي

فيما يلي مثال على التحقق من مفتاح المسافة العكسية في طرفية X11 الخاصة بـ boxrig. يمكنك ملاحظة أن حرف C في نهاية `ABC` يختفي، ويتبقى `AB`. يُرجى أولاً إنشاء `boxrig_term` أيضًا في [دليل البناء](./building.md#البناء-لنظام-linux).

```sh
./build/boxrig_term/x11/boxrig_term -- \
    ./build/boxrig_emitter/posix/boxrig_emitter -t backspace
```

تقوم الحالة، بعد إخراج `ABC`، بحذف الحرف C الأخير باستخدام BS ومسافة فارغة. قارن شرح `EXPECT` مع العرض من `BEGIN` إلى `END`، وتأكد من بقاء `AB`. لتجاوز انتظار Enter عند الانتهاء، أضف `--no-hold`.

```sh
./build/boxrig_emitter/posix/boxrig_emitter -t backspace --no-hold
```

## اختيار الحالة

فيما يلي الأمر الذي يتيح لك مراجعة حالات الاستخدام المتاحة في قائمة، ثم قراءة شرح Kitty graphics، وبعد ذلك تنفيذ تلك الحالة. عند تنفيذه على الطرفية المناسبة، يمكنك التحقق من العرض باستخدام نقل الصور وترتيبها.

```sh
./build/boxrig_emitter/posix/boxrig_emitter --list
./build/boxrig_emitter/posix/boxrig_emitter --describe kitty-image-static
./build/boxrig_emitter/posix/boxrig_emitter -t kitty-image-static
```

يسرد `--list` الاسم والتصنيف ونوع المدخلات والمخرجات، بينما يعرض `--describe` النتيجة المتوقعة والعملية. يتم تحديد اسم واحد باستخدام `-t`. فيما يلي مثال على عرض `kitty-image-static` باستخدام `boxrig_term`.

![مثال لعرض الصور باستخدام Kitty graphics](../../images/kitty-image-static.png)

## التحقق من الإخراج والاستجابة

يرجى التحقق بشكل منفصل من حقيقة الإخراج، ومن نتيجة أن واجهة العرض قد فسرت بشكل صحيح.

`output` هو الحالة التي تُراقب فيها العرض، و`round-trip` هو الحالة التي تقرأ فيها رد الطرفية، و`interactive` هو الحالة التي يدخل فيها المستخدم مفاتيح وما شابه. `frontend` يحاول إجراء عمليات لا يمكن تنفيذها بتسلسل التحكم وحده، مثل إعادة التحجيم والنص قيد التحرير في IME.

`--no-hold` يحذف فترة الانتظار في النهاية. هذا ليس تحديدًا لأتمتة عمليات الاستعلام أو العمليات التفاعلية نفسها. حتى لو تم حفظ المخرجات فقط في ملف، فلا يمكن التحقق من ردود الطرفية أو التصيير. عمليات التحقق الآلي القائمة تتحقق من المخرجات الفعلية ونتائج core في [tests/test_emitter.c](../../tests/test_emitter.c).

تتعلق الحالات التي تحتوي على `host-effect` أيضًا بحالات خارج الشاشة مثل العنوان والحافظة والإشعارات. تقوم `clipboard-write` بتغيير المحتوى إلى `boxrig clipboard fixture`، بينما تُرجع `clipboard-read` المحتوى إلى العملية الفرعية عند السماح بذلك. يتم رفض قراءة الطرفية المرفقة افتراضيًا. تتطلب الإشعارات والصور الخارجية كلٌّ من `BOXRIG_ALLOW_NOTIFICATIONS=1` و`BOXRIG_ALLOW_GRAPHICS_EXTERNAL=1` على التوالي.

حتى مع تعيين الإذن، لن ينجح الأمر إذا لم تكن الوظيفة متوفرة لدى الجهة المتصل بها. على سبيل المثال، الطرفية المرفقة مع Wayland الأصلي لا توصل مزود OSC 52. وفي Windows، فإن إعادة إخراج تسلسل التحكم عبر ConPTY تؤثر أيضًا. يُرجى التحقق أيضًا من [الدعم حسب البيئة](./reference/platform-support.md).

## قائمة الحالات

`--list` في ملف التنفيذ هو القائمة الحالية. فيما يلي جميع الحالات المجمعة حسب الاستخدام.

| الاستخدام | اسم الحالة |
| --- | --- |
| الاتصال | `transport-bytes` |
| النص | `text-ascii`، `text-cjk`، `text-combining`، `text-long-grapheme`، `text-ligatures`، `text-complex-scripts`، `text-bidi`، `text-emoji`، `text-ambiguous-width`، `text-invalid-utf8` |
| C0・ESC | `backspace`、`c0-controls`、`cancel-recovery`、`esc-indexing`、`character-sets`、`terminal-reset` |
| المؤشر - التحرير | `cursor-movement`، `character-editing`، `line-scrolling`، `tab-stops`، `erase-display`، `erase-line`، `selective-erase`، `margins`، `save-restore-soft-reset`، `cursor-style-protection` |
| الوضع | `standard-modes`، `private-modes`، `alternate-screen-modes`، `title-stack` |
| الزخرفة والألوان | `sgr-attributes`، `sgr-ansi-colors`، `sgr-extended-colors`، `sgr-underline-styles` |
| OSC | `osc-titles`、`osc-working-directory`、`osc-hyperlink`、`osc-palette`、`osc-dynamic-colors`、`clipboard-write`、`desktop-notification`、`desktop-notification-options` |
| صورة | `kitty-image-static`، `kitty-image-external`، `kitty-animation-direct`، `kitty-animation-client`، `kitty-animation-loop`، `kitty-animation-compose` |
| استعلام | `query-cursor-position`، `query-device-status`، `query-device-attributes`، `query-modes`، `query-decrqss`، `query-colors`، `clipboard-read`، `notification-query`، `query-kitty-graphics`، `query-kitty-keyboard` |
| إدخال تفاعلي | `input-key`، `input-application-cursor`، `input-application-keypad`، `input-kitty-keyboard`، `input-paste`، `input-focus`، `input-mouse`، `input-ime-commit` |
| عمليات النافذة | `frontend-resize`، `frontend-scrollback`، `frontend-font-zoom`، `frontend-ime-preedit` |
| استعادة من حالة عدم الدعم | `safe-no-op`، `unsupported-recovery` |

## دليل المواصفات المدعومة

يرجى الرجوع إلى [تسلسل الطرفية](./reference/terminal-sequences.md) لقيم تسلسل التحكم والرد، وإلى [مواصفات الصورة](./reference/graphics.md) لصيغ الصور والحد الأقصى، وإلى [الدعم حسب البيئة](./reference/platform-support.md) لشروط نظام التشغيل وIME والتصيير. إعدادات boxrig_term موجودة في [الطرفية المرفقة](./boxrig_term.md).

[فهرس المستندات](./index.md)
