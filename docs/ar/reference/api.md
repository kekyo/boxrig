# فهرس واجهة برمجة التطبيقات العامة

[English](../../en/reference/api.md) · العربية · [Español](../../es/reference/api.md) · [Français](../../fr/reference/api.md) · [हिन्दी](../../hi/reference/api.md) · [日本語](../../ja/reference/api.md) · [한국어](../../ko/reference/api.md) · [Português](../../pt/reference/api.md) · [Русский](../../ru/reference/api.md) · [简体中文](../../zh-CN/reference/api.md)

يمكنك البحث عن الرؤوس المعلنة بناءً على العمليات التي ترغب في تنفيذها، مثل تفسير مخرجات الطرفية، والبحث في سلاسل نصية، ودمجها في نوافذ. للمعالجات التي لا تستخدم الشاشة أو للتصيير الخاص، استخدم boxrig core، وللتصيير واستقبال المدخلات حسب البيئة، استخدم boxrig UI. واجهة برمجة التطبيقات المعلنة مكتوبة بلغة C99، ويمكن استدعاؤها أيضًا من C++.

يرجى الرجوع إلى [مثال التنفيذ في README](../../../README_ar.md#أمثلة-برمجية) لأصغر كود ونتيجة، وإلى [المفاهيم الأساسية](../architecture.md) للعلاقات بين الكائنات. فيما يلي فهرس حسب الاستخدام. يمكن التحقق من شروط كل واجهة برمجة تطبيقات على حدة من خلال تعليق الرأس في الصفحة المرتبطة.

## التواصل مع core

| الاستخدام | الرأس العام | الدليل |
| --- | --- | --- |
| اختيار وظائف core، قيم إعدادات SDK الموزع | [config.h](../../../include/boxrig/config.h) | [تعريف الوظائف والقيم الافتراضية](../core-features.md#تعريف-الوظائف-والقيم-الافتراضية) |
| إنشاء الطرفية، التحليل، الخلية، سجل التمرير، الإرسال، طلب المضيف | [terminal.h](../../../include/boxrig/terminal.h) | [core خطوة بخطوة](../step-by-step/step-by-step-core.md) |
| تحويل ترميز الأحرف، حجز الإخراج، إشعار استلام ما بعد التحويل | [terminal.h](../../../include/boxrig/terminal.h) | [تسجيل المحولات وتبديلها](../encoding-hooks.md) |
| سلسلة نصية، اختيار، بحث، مراقبة، التعرف، صورة، ساعة | [terminal.h](../../../include/boxrig/terminal.h) | [سلسلة نصية](../text.md)، [مواصفات الصورة](./graphics.md) |
| تعبير نمطي لأي سلسلة نصية، الالتقاط، التحقق من الاسم قبل المطابقة | [regex.h](../../../include/boxrig/regex.h) | [تعبير نمطي](../regex.md) |
| جلسة اتصال غير مسددة | [session.h](../../../include/boxrig/session.h) | [جلسة](../sessions.md) |
| fd وPTY في POSIX | [posix.h](../../../include/boxrig/posix.h) | [جلسة](../sessions.md) |
| الاتصال وPTY في Win32 | [session.h](../../../include/boxrig/win32/session.h)، [pty.h](../../../include/boxrig/win32/pty.h) | [Win32](../platforms/win32.md) |

عند عرض نص الطرفية، يمكن الحصول على نهاية نص السطر المنطقي من خلال `boxrig_text_fragment_view.projected_end_column` الذي تُرجعه دالة `boxrig_terminal_get_text_fragment()`. القيمة هي رقم عمود السطر المنطقي، وتشمل المسافة البادئة في النهاية التي تم إخراجها كحرف، ولا تشمل الخلايا التي تم مسحها. بالنسبة لكل سطر مادي منفصل بسبب الانكسار التلقائي، تُرجع نفس نهاية نص السطر المنطقي.

في السطر المنطقي الذي يوجد بعده مساحة فارغة، عند اختيار خلية واحدة مباشرة بعد النص باستخدام الاختيار العادي، يمكنك اختيار سطر جديد بينه وبين السطر المنطقي التالي. إذا اخترت حتى سطر جديد، فسيتم إدراج LF (`\n`) في النسخ، أما إذا اخترت سطر جديد فقط، فسيتم إدراج LF فقط. لا يمتد تلوين الاختيار ومحيطه إلى الخلايا غير المستخدمة الواقعة بعد النص. يتم التعامل مع نطاق الاختيار المستطيل بشكل منفصل عن قاعدة الاختيار العادي هذه.

## واجهة المستخدم والإدخال

| الاستخدام | الرأس العام | الدليل |
| --- | --- | --- |
| نموذج، مزامنة التغييرات | [ui.h](../../../include/boxrig/ui.h) | [المفاهيم الأساسية](../architecture.md) |
| واجهة العرض، التخطيط، الإطار، component مشترك | [view.h](../../../include/boxrig/ui/view.h)، [component.h](../../../include/boxrig/ui/component.h) | [UI خطوة بخطوة](../step-by-step/step-by-step-ui.md) |
| المفتاح، اختصارات الكيبورد، اللصق | [input.h](../../../include/boxrig/ui/input.h)، [shortcut.h](../../../include/boxrig/ui/shortcut.h)، [input_text.h](../../../include/boxrig/ui/input_text.h) | [إعدادات الإرسال والاستقبال](../terminal-io.md) |
| النص قيد التحرير لـ IME، المرشحات، مستند التحرير | [composition.h](../../../include/boxrig/ui/composition.h)، [candidates.h](../../../include/boxrig/ui/candidates.h)، [editable.h](../../../include/boxrig/ui/editable.h) | [الإدخال وIME](../input-ime.md) |
| تشخيص طريقة IME المباشرة، حالة الاتصال، سبب الاختيار | [ime.h](../../../include/boxrig/ime.h) | [اختيار مسار الإدخال](../input-ime.md#اختيار-مسار-الإدخال) |
| الخطوط وتخطيط الأحرف | [text_layout.h](../../../include/boxrig/ui/text_layout.h) | [الخطوط والتخطيط](../fonts-and-layout.md) |
| الساعة، وميض، الانتظار | [animation.h](../../../include/boxrig/ui/animation.h)، [blink.h](../../../include/boxrig/ui/blink.h)، [animation_poll.h](../../../include/boxrig/ui/animation_poll.h) | [وميض](../blinking.md) |
| اللون، صورة الخلفية، المؤشر، التحديد، الشريط | [color.h](../../../include/boxrig/ui/color.h)، [image.h](../../../include/boxrig/ui/image.h)، [decoration.h](../../../include/boxrig/ui/decoration.h)، [scrollbar.h](../../../include/boxrig/ui/scrollbar.h) | [خلفية](../background.md)، [زخرفة](../decorations.md)، [شريط](../scrollbars.md) |

## مكونات حسب البيئة

| البيئة | الرأس العام والوصف |
| --- | --- |
| X11 | [x11.h](../../../include/boxrig/x11.h)، [component.h](../../../include/boxrig/x11/component.h)، [دليل الإدماج](../platforms/x11.md) |
| GTK 3 | [gtk3.h](../../../include/boxrig/gtk3.h)، [terminal_widget.h](../../../include/boxrig/gtk3/terminal_widget.h)، [دليل الإدماج](../platforms/gtk.md) |
| GTK 4 | [gtk4.h](../../../include/boxrig/gtk4.h)، [terminal_widget.h](../../../include/boxrig/gtk4/terminal_widget.h)، [دليل الإدماج](../platforms/gtk.md) |
| Wayland الأصلي | [wayland.h](../../../include/boxrig/wayland.h)، [دليل الإدماج](../platforms/wayland.md) |
| Win32 | [win32.h](../../../include/boxrig/win32.h)، [component.h](../../../include/boxrig/win32/component.h)، [دليل المكونات المدمجة](../platforms/win32.md) |

محولات الإدخال الخاصة بكل بيئة، وطلبات المضيف، وتفاصيل الشفافية موجودة أيضًا في نفس المجلد. حتى لو كانت واجهة مشتركة تحتوي على دوال إعداد، فلا يلزم أن تُنفّذ جميع البيئات نفس الوظيفة. يُرجى التحقق من [الدعم حسب البيئة](./platform-support.md).

## وحدة إضافية للتصيير والإشعارات والخلفية

يستخدم OpenGL ملف [opengl.h](../../../include/boxrig/render/opengl.h) و[runtime.h](../../../include/boxrig/render/runtime.h)، بينما يستخدم Direct3D 11 ملف [d3d11.h](../../../include/boxrig/render/d3d11.h). للاختلاف بين نوافذ الأطفال حسب البيئة ومحركات التصيير التي تُخرج إلى هدف التصيير المستعار، يُرجى الرجوع إلى [طريقة التصيير](../renderers.md).

يتم ربط الإشعارات في [notification.h](../../../include/boxrig/ui/notification.h) و[notification_dispatch.h](../../../include/boxrig/ui/notification_dispatch.h) و[freedesktop.h](../../../include/boxrig/notification/freedesktop.h). تستخدم تأثيرات الخلفية [background_effect.h](../../../include/boxrig/ui/background_effect.h) ومزودات كل بيئة. طريقة الاستخدام موضحة في [التكامل مع المضيف](../host-integration.md) و[الخلفية](../background.md).

## طريقة قراءة واجهة برمجة التطبيقات وأكواد النتائج

التعريفات العامة موجودة في `include/boxrig/`. تتضمن تعليقات كل رأس معلمات الدالة، وقيم الإرجاع، ومدة الاستعارة، والحالة بعد حدوث الفشل. لا حاجة للاستشهاد بالرؤوس الداخلية من التطبيق.

يتم التعامل مع `boxrig_status` في core على النحو التالي. نظرًا لأن واجهات برمجة التطبيقات الخاصة بكل بيئة تحتوي أيضًا على أنواع نتائج مخصصة وتشخيصات، فلا تقم بالتحويل على افتراض أن القيم العددية متطابقة.

| الحالة | طريقة التعامل من جانب الجهة المستدعية |
| --- | --- |
| OK | اكتملت المعالجة |
| INVALID_ARGUMENT | تحقق من مجموعة المعاملات أو الإعدادات |
| OUT_OF_MEMORY،LIMIT_EXCEEDED | نقص الذاكرة، تحقق من الحد الأقصى للإعدادات |
| WOULD_BLOCK | قم بتقدم الطابور وما شابه، ثم أعد محاولة العناصر غير المعالجة وفقًا للعقد |
| INCOMPLETE | نتيجة الاستشعار الحالية غير مكتملة. قم بتقدم المسح أو إعادة المسح ثم احصل عليها |
| STALE | الموضع أو النطاق المحفوظ قديم. أعد الحصول عليه |
| BUSY | هناك مالك آخر أو عملية غير مكتملة |

في `feed()`، يتم التحقق من الحالة وعدد البايتات المستهلكة معًا. عندما تكون أحداث الإرسال هي `WOULD_BLOCK`، يتم إعادة محاولة الحدث بأكمله. توجد أمثلة على هذا الاختلاف في [إعدادات الإرسال والاستقبال](../terminal-io.md) و[الجلسة](../sessions.md).

## حقوق الملكية والأدلة ذات الصلة

يتم التخلص أولاً من الطرفية والنموذج وواجهة العرض المُنشأة من قبل الطرف الذي يستعيرها. وعادةً ما يكون الترتيب واجهة العرض، ثم النموذج، ثم الطرفية. أما display الخارجي والنافذة الأصل وسياق GL أو جهاز D3D، فيتم الاحتفاظ بها حتى انتهاء عقد الاستعارة الخاص بكل منها.

قد لا تظل المؤشرات العائدة من الخلايا أو طلبات المضيف صالحة حتى بعد التغييرات التالية. استخدم لقطات للسلاسل النصية التي تُحتفظ بها لفترة طويلة، وللطلبات غير المتزامنة، التزم بترتيب الإتمام والإلغاء ثم التدمير. يتم شرح العمر الافتراضي المحدد في [المفاهيم الأساسية](../architecture.md)، [السلسلة النصية](../text.md)، [التكامل مع المضيف](../host-integration.md).

[فهرس المستندات](../index.md)
