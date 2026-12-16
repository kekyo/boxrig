# GTK 3/4에 통합하기

[English](../../en/platforms/gtk.md) · [العربية](../../ar/platforms/gtk.md) · [Español](../../es/platforms/gtk.md) · [Français](../../fr/platforms/gtk.md) · [हिन्दी](../../hi/platforms/gtk.md) · [日本語](../../ja/platforms/gtk.md) · 한국어 · [Português](../../pt/platforms/gtk.md) · [Русский](../../ru/platforms/gtk.md) · [简体中文](../../zh-CN/platforms/gtk.md)

boxrig UI의 GTK 버전을 사용하면 GTK 애플리케이션에 터미널 위젯을 배치할 수 있습니다. 터미널의 문자와 이미지를 렌더링하고, 선택, 복사, IME 입력을 GTK 화면에 통합할 수 있습니다. 터미널의 내용은 boxrig core가 관리하며, GTK가 위젯 배치와 네이티브 입력을 처리합니다. 애플리케이션은 통신, 모델 동기화, 프레임 처리를 연결합니다.

## GTK 버전 및 필요한 라이브러리

GTK 3는 3.24 이후, GTK 4는 4.14 이후를 빌드 조건으로 합니다. 다른 라이브러리이며 다른 타입이므로, 하나의 애플리케이션에서는 사용 중인 GTK와 동일한 버전을 링크하십시오.

| GTK | SDK 설치 | pkg-config | 공개 헤더 |
| --- | --- | --- | --- |
| 3 | `make install-gtk3 PREFIX=...` | `boxrig-gtk3` | [gtk3.h](../../../include/boxrig/gtk3.h) |
| 4 | `make install-gtk4 PREFIX=...` | `boxrig-gtk4` | [gtk4.h](../../../include/boxrig/gtk4.h) |

의존성 준비 및 `PREFIX` 사용법은 [빌드 가이드](../building.md)를 참조하십시오.

## 위젯 배치

다음은 GTK 4에서 기존 컨테이너에 추가할 터미널 위젯을 생성하는 함수입니다. GTK와 터미널, UI 모델을 초기화한 후 호출하는 생성 부분의 발췌입니다. 위젯을 배치하고 이후의 프레임 처리를 연결하면, 터미널에 전달한 문자나 이미지를 표시할 수 있습니다.

```c
#include <boxrig/gtk4.h>

boxrig_ui_status create_terminal_widget(boxrig_ui_model *model,
    BoxrigGtk4TerminalWidget **widget_out)
{
    boxrig_gtk4_terminal_widget_config config =
        boxrig_gtk4_terminal_widget_config_default();
    return boxrig_gtk4_terminal_widget_create(model, &config, widget_out);
}
```

반환되는 것은 floating reference입니다. 사용 중인 GTK 컨테이너에 배치하여 참조를 관리합니다. GTK 3에서는 헤더, 타입명, 함수명의 `gtk4`/`Gtk4`를 해당하는 GTK 3의 것으로 바꿉니다. 터미널과 모델은 위젯보다 더 오래 보유하십시오. GTK 자체의 배치 및 수명 규칙은 [GtkWidget의 설명](https://docs.gtk.org/gtk4/class.Widget.html)을 따릅니다.

실제 배치는 [GTK 3 앱](../../../examples/boxrig_term/gtk3/application.c)과 [GTK 4 앱](../../../examples/boxrig_term/gtk4/application.c)에서 확인할 수 있습니다.

작성 시부터 글꼴을 지정하려면 설정의 `initial_font`에 `boxrig_font_specification`을 전달하십시오. `NULL`이면 기본 글꼴을 사용합니다. 글꼴 이름 등의 데이터는 작성 시에 복사됩니다. 기존 뷰와 모델을 공유하는 경우, 동일한 셀 크기가 되는 글꼴을 지정하십시오. 예를 들어, 중지된 위젯을 교체할 때는 이전 위젯의 `get_font_specification()`에서 가져온 지정값을 전달할 수 있습니다.
기존 위젯을 그대로 유지한 채 생성할 수 있으며, 초기 글꼴 크기가 일치하지 않아 생성에 실패하는 상황을 피할 수 있습니다. 파일이나 메모리에서 등록한 글꼴의 리소스 ID는 위젯 고유이므로 새 위젯으로 재사용할 수 없습니다.

## 프레임 요청과 통신을 연결하기

설정의 `frame_request_callback`는 애플리케이션의 메인 루프로 처리를 예약하기 위한 알림입니다. 콜백 내부에서 재귀적으로 렌더링하지 않고, 동일한 요청을 모아 나중에 처리합니다.

그 처리에서는 세션을 진행하고, `boxrig_ui_model_synchronize()`와 `boxrig_gtk4_terminal_widget_frame()`를 순서대로 호출합니다. GTK가 draw나 snapshot을 호출하는 것만으로는 core의 변경이 모델로 동기화되지 않습니다. `frame()`는 대기하지 않고, 남은 작업과 애니메이션 일정을 반환합니다.

PTY의 준비 상태를 GTK 메인 루프에 연결하는 구체적인 예는 [GTK 4의 이벤트 소스](../../../examples/boxrig_term/gtk4/event_source.c)를 참조하십시오.

## 크기 및 스크롤 처리

GTK에서 할당된 영역에 따라 레이아웃이 결정됩니다. 원하는 행과 열 수는 `set_preferred_grid()`로 지정하고, 실제 배치 결과는 `get_layout()`로 가져옵니다. 행과 열 수의 변경은 통신 상대방에게 반영한 후 `complete_grid_resize()`로 완료를 반환해 주세요.

스크롤 위치는 위젯이 제공하는 adjustment와 공통인 스크롤바 모델에서 처리할 수 있습니다. 앱 고유의 바를 사용하는 경우 [GTK 3 예제](../../../examples/gtk3/external_scrollbar.h) 또는 [GTK 4 예제](../../../examples/gtk4/external_scrollbar.h)를 참조하십시오. 이들은 앱에 포함하는 헤더 예제이며, 단독으로 실행되는 프로그램이 아닙니다.

## Cairo와 OpenGL 선택

기본 `render_policy`는 Cairo입니다. OpenGL을 원하는 설정과 OpenGL을 필수로 하는 설정이 있습니다. 후자는 필요한 렌더링 환경을 확보하지 못하면 실패합니다. 임의의 OpenGL 지원은 `GTK_OPENGL=0`으로 빌드에서 제외할 수 있습니다.

생성이 성공했다고 해서 렌더링 방식의 초기화가 완료되었다는 의미는 아닙니다. 위젯이 realize되고 첫 번째 프레임이 완성된 후에 `get_render_state()`로 실제 방식을 확인하십시오. 전환 중인 `pending`가 해소될 때까지 프레임과 GTK 이벤트를 처리하십시오. 실패한 전환에서는 사용 가능한 이전 렌더링 방식을 유지할 수 있습니다.

## 다른 창으로 이동

동일한 터미널 위젯을 다른 컨테이너로 옮기면, view, 선택, 표시 설정, 터미널과의 통신 세션을 유지할 수 있습니다. Cairo와 OpenGL 모두에서 GTK의 표준적인 제거 및 추가 작업을 사용합니다. 이동은 입력 및 렌더링 콜백이 반환된 후, GTK의 메인 루프에서 실행하십시오.

제거하기 전에 `g_object_ref_sink()` 등으로 위젯의 참조를 보유합니다. GTK3의 직접 상위 객체가 GtkWindow라면, `gtk_container_remove()`와 `gtk_container_add()`로 이동시킵니다. GTK4의 GtkWindow라면, 이전 상위 객체의 `gtk_window_set_child(window, NULL)`로 제거하고, 새 상위 객체의 동일한 함수로 추가합니다.
GtkBox나 GtkScrolledWindow 등을 사용하는 경우, 각 컨테이너의 제거·추가 API를 사용하십시오. 부착한 후에는 애플리케이션이 보유한 참조를 해제하고, 필요하면 위젯에 포커스를 설정하십시오. 참조 처리에 대해서는 [GObject의 floating reference](https://docs.gtk.org/gobject/floating-refs.html), 부모-자식 관계 변경에 대해서는 [GTK3의 remove](https://docs.gtk.org/gtk3/method.Container.remove.html)와 [GTK4의 set_child](https://docs.gtk.org/gtk4/method.Window.set_child.html)를 참조하십시오.

제거할 때 입력 연결과 미확정 입력을 종료하고, 재배치 후 새 창에 연결합니다. 앱이 보류한 입력은 `get_input_state()`의 세대와 대조하며, 이전 세대의 입력은 다시 전송하지 마십시오. 시작되지 않은 붙여넣기와 오래된 클립보드 응답은 폐기합니다. 터미널로 전송을 시작한 붙여넣기는 이동 후에도 남은 본문과 종료 알림을 전송합니다. 이동을 위해 `quiesce()`를 호출하면 종료 상태가 되어 재개할 수 없습니다.
새로운 배치는 GTK에서 받아 행과 열 수의 변경을 통신 상대에게 반영합니다.

OpenGL 렌더링 리소스는 제거할 때 해제될 수 있습니다. 새로운 부모에서 realize된 후에도 프레임 처리를 계속하고, `get_render_state()`로 렌더링 방식과 준비 완료 여부를 확인하십시오. 동일한 위젯을 유지하는 것과 동일한 GL 컨텍스트를 유지하는 것은 별개의 조건입니다.

[왕복 이전 예제](../../../examples/gtk/transfer.c)는 F6로 이동합니다. `make build/examples/gtk3_transfer` 또는 `make build/examples/gtk4_transfer`로 생성하고, OpenGL 버전은 시작 시 `--gl`을 지정합니다. 이 예제에서는 동일한PTY로의 입력과 응답, 선택 및 설정의 유지, 이전 창의 해제를 확인할 수 있습니다.

## 지원 기술에서 본문을 가져오기

GTK 3 위젯은 `AtkText`를, GTK 4 위젯은 `GtkAccessibleText`를 구현하고 있습니다. 본문 공개는 기본적으로 비활성화되어 있습니다. 음성 낭독 소프트웨어나 본문 가져오기를 사용하는 자동 테스트에서는 생성 시 설정에서 `accessibility_enabled = true`을 지정하십시오. 실행 중에는 `set_accessibility_enabled()`로 전환하고, `get_accessibility_enabled()`로 설정을 가져올 수 있습니다.
비활성화하면 공개된 본문을 철회하고, 본문 데이터의 생성 및 변경 알림을 중지합니다. 다시 활성화하면 다음 `frame()`에서 현재 표시 영역을 공개합니다. 동기 출력 중에는 해당 출력이 완료될 때까지 공개를 대기합니다. 메뉴나 버튼 등 GTK 표준 지원 기능에는 영향을 주지 않습니다. 활성화된 경우에도 본문, 문자 속성, 배치, 선택 영역, 커서 위치에 변경이 없으면 공개된 본문 데이터를 재사용합니다. 깜박임이나 IME의 조합 중인 텍스트 표시만으로는 본문을 재생성하지 않습니다.

AT-SPI를 통해 표시 중인 본문, 터미널 커서에 해당하는 캐럿, 표시별 선택 영역 및 문자 속성을 가져올 수 있습니다. 본문의 위치는 Unicode 스칼라 단위입니다. 전각 문자의 연속 셀은 문자 수에 더하지 않으며, 결합 문자는 각각의 스칼라를 세습니다. GTK 3에서 가져올 수 있는 문자의 표시 영역은 기록소가 차지하는 셀에 해당합니다.

본문에는 표시 영역 내의 줄을 포함하지만, 스크롤 기록 전체는 포함하지 않습니다. 스크롤 기록 이동, 대체 화면으로의 전환, 너비 변경에 따른 줄바꿈 재수행에 따라 동작합니다. 자동 줄바꿈에서는 줄바꿈을 추가하지 않으며, 실제 줄바꿈과 빈 줄에는 LF를 반환합니다. 사용되지 않는 줄 끝 셀은 생략하지만, 명시적으로 출력된 공백과 줄 시작 부분의 공백은 유지합니다. IME의 조합 중인 텍스트는 본문에 포함하지 않습니다.

애플리케이션이 `frame()`를 처리하면 본문, 카렛, 선택 변경을 알립니다. 동기 출력 중에는 직전의 본문을 유지하며, 깜박임만으로는 본문을 재알리지 않습니다. 삭제 알림 중에는 기존 본문을, 삽입 알림 중에는 새 본문을 참조할 수 있습니다. 카렛이 표시 범위 밖에 있는 경우에는 본문 끝 위치를 반환합니다. 지원 기술로부터의 카렛 이동과 선택 변경은 받아들이지 않으며, 자식 프로세스로 입력을 생성하지 않습니다.

한 번에 공개하는 본문과 위치 정보의 저장량은 16MiB가 상한입니다. 상한을 초과하는 경우, `frame()`는 `BOXRIG_UI_LIMIT_EXCEEDED`을 반환하고 직전의 본문을 유지합니다. 가져오기 API의 계약은 [AtkText](https://docs.gtk.org/atk/iface.Text.html)와 [GtkAccessibleText](https://docs.gtk.org/gtk4/iface.AccessibleText.html)를 참조하십시오.

GTK 4는 최소 버전 4.14의 텍스트·카렛·선택·문자 속성 및 변경 알림을 지원합니다. 4.16 이후의 좌표 가져오기와 4.22 이후의 카렛·선택 변경은 제공하지 않습니다. GTK 4.14에서도 AT-SPI를 통한 텍스트 가져오기와 Orca의 음성 낭독 문자열 생성을 확인했습니다. 문자 속성만 변경된 경우에는 새로운 속성을 가져올 수 있지만, GTK 4.14에는 속성 전용의 공개 알림 API가 없습니다.
사용 가능한 조작 및 알림은 [GtkAccessibleText의 버전별 API](https://docs.gtk.org/gtk4/iface.AccessibleText.html)를 따릅니다.

## 입력 및 폐기 시 주의사항

IME 선택은 렌더링 방식과는 독립적입니다. `ime_policy`와 `candidate_policy`로 원하는 설정을 지정하고, `get_ime_state()`로 실제 입력 경로와 후보 표시를 확인합니다. 일반 터미널의 입력과 애플리케이션이 소유한 편집 문서로의 입력은 별도의 연결입니다.

일시적으로 사용자 입력을 금지할 경우 `set_input_enabled(widget, false)`을 사용합니다. 대상 위젯의 키 입력, IME 확정, 붙여넣기, 터미널용 마우스 보고를 중지하지만, 선택, 복사, 스크롤 기록 이동, 렌더링 및 터미널의 응답은 계속됩니다. 재개 지정은 동일한 함수의 `true`입니다. 금지 전의 IME 및 클립보드 응답은 재개 후에 폐기되며, 금지 상태를 넘어 눌려 있는 키는 놓을 때까지 전송되지 않습니다.

이미 시작된 paste의 터미널을 전송 버퍼에 추가할 수 없는 경우, 금지 요청을 수락한 뒤 `BUSY`를 반환합니다. `get_input_state()`가 반환하는 `STOPPING` 동안에는 일반 프레임 처리를 계속하고, `DISABLED`가 된 후에 다시 시작하십시오. 입력 처리 중인 콜백에서 요청한 경우에도 `BUSY`이지만, 이 경우에는 상태를 변경하지 않습니다. `DISABLED`는 터미널을 core에 투입한 상태이며, 통신 상대방으로의 전송 완료는 아닙니다.
이미 core에 전달된 데이터나, 동일한 터미널을 사용하는 다른 위젯의 입력은 이 API의 대상이 아닙니다.

폐기할 때는 프레임 예약이나 통신 측의 참조를 해제하고, `quiesce()`로 새로운 처리를 중지한 후 위젯을 폐기합니다. 모델과 터미널을 먼저 해제하지 마십시오. `quiesce()`는 취소할 수 없습니다.

[GTK 3 API](../../../include/boxrig/gtk3/terminal_widget.h), [GTK 4 API](../../../include/boxrig/gtk4/terminal_widget.h), [문서 목차](../index.md)
