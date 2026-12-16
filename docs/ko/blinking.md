# 문자와 커서를 깜박임시키기

[English](../en/blinking.md) · [العربية](../ar/blinking.md) · [Español](../es/blinking.md) · [Français](../fr/blinking.md) · [हिन्दी](../hi/blinking.md) · [日本語](../ja/blinking.md) · 한국어 · [Português](../pt/blinking.md) · [Русский](../ru/blinking.md) · [简体中文](../zh-CN/blinking.md)

boxrig UI에서는 문자와 커서의 깜박임을 활성화하거나 각각의 간격을 변경할 수 있습니다. 설정은 뷰별로 가지고 있으므로, 동일한 터미널을 깜박이는 화면과 고정 표시 화면에 동시에 표시할 수 있습니다.

표준 컴포넌트에서는 동일한 UI 루프에서 공유하는 애니메이션 런타임이 시계와 다음 알림을 관리합니다. 사용자 정의 렌더러에는 시계를 수동으로 진행하는 API도 있습니다.

## 깜박임 활성화

다음은 커서의 표시 시간을 600 ms, 비표시 시간을 400 ms로 변경하는 함수입니다. 애니메이션 runtime에 연결된 UI 뷰를 전달하고, 일반적인 이벤트와 프레임 처리를 계속합니다. runtime의 준비는 [표준 컴포넌트 연결](#표준-컴포넌트에-연결하기), 독자적으로 시계를 진행하는 경우는 [대기 처리 연결](#고유-대기-처리로-연결)을 참조하십시오.

```c
#include <boxrig/ui.h>

boxrig_ui_status set_cursor_timing(boxrig_ui_view *view)
{
    boxrig_ui_blink_config blink = boxrig_ui_blink_config_default();
    blink.cursor.visible_milliseconds = 600;
    blink.cursor.hidden_milliseconds = 400;
    return boxrig_ui_view_set_blink_config(view, &blink);
}
```

터미널과 style이 깜박임 커서를 지정하고 있는 경우, 표시와 비표시가 이 간격으로 전환됩니다. 문자는 SGR 5가 slow, SGR 6이 rapid, SGR 25가 해제입니다. 깜박임을 비활성화하면 문자나 커서를 고정 표시하지만, 터미널이 명시한 비표시는 해제하지 않습니다.

## 간격 및 포커스 시 동작

기본적으로 문자와 커서의 깜박임이 활성화되어 있습니다. slow와 커서는 각각 500 ms, rapid는 각각 150 ms입니다. 각 시간은 양수여야 하며, 쌍의 합이 `uint64_t` 범위 내에 있어야 합니다.

커서는 이동, 로컬 입력, 포커스 복귀 시 뷰로 돌아갑니다. 포커스를 잃으면 표시를 고정합니다. 문자의 깜박임은 포커스와 무관하게 계속되며, 뷰를 비표시로 하면 멈춥니다. 다시 표시하면 뷰에서 다시 시작합니다.

문자 비표시 상태에서는 문자, 밑줄, 취소선이 사라집니다. 배경, 이미지, 선택 또는 검색 테두리, 복사할 본문은 변하지 않습니다.

## 표준 컴포넌트에 연결하기

| 환경 | 연결 방법 |
| --- | --- |
| X11 | `boxrig_x11_animation_poll_create()`로 adapter를 생성하고, config의 `animation_runtime`에 전달한다 |
| Wayland | `boxrig_wayland_animation_poll_create()`를 마찬가지로 사용한다 |
| GTK 3/4 | 위젯은 생성 스레드의 main context에 자동으로 연결된다 |
| Win32 | 컴포넌트는 생성한 UI 스레드의 알림에 자동으로 연결된다 |

X11과 Wayland에서는 깜박임을 활성화한 채 runtime을 전달하지 않는 생성은 `UNAVAILABLE`입니다. 첫 번째 고정 문자열 예시와 같이 깜박임을 사용하지 않는 경우에는 생성 설정에서 text와 cursor 모두를 비활성화할 수 있습니다.

poll adapter에서는 `boxrig_ui_animation_poll_runtime()`로 runtime을 가져옵니다. 대기 직전에 `prepare_wait()`로 다음 기한을 timeout에 반영하고, 대기 후에 `dispatch()`로 처리합니다. 여러 컴포넌트에서 공유하며, 모든 컴포넌트를 해제한 후 adapter를 해제합니다.

## 고유 대기 처리로 연결

독자적인 scheduler에서는 시간 획득, 절대 만료 시간을 가진 일회성 예약, 취소를 구현합니다. 예약 중에는 동기 dispatch를 호출하지 않으며, 알림은 소유 UI 스레드로 전달합니다. 예약의 generation을 그대로 반환하고, 취소된 알림은 생존 중인 등록을 확인한 후 처리합니다.

[수동 시계 예제](../../examples/ui/animation_manual.c)는 core와 뷰에 동일한 단조 시각을 전달하여 상태를 확인합니다. 공유 runtime에 연결되어 있지 않은 경우, 뷰의 깜박임과 core의 이미지 애니메이션 및 동기 렌더링 모두의 만료 시간을 취득하고, 가장 작은 만료 시간을 대기 상태에 반영하십시오.

```sh
make build/tests/animation-scheduler-example build/tests/animation-manual-example
build/tests/animation-scheduler-example
build/tests/animation-manual-example
```

[공유 scheduler의 예](../../examples/ui/animation_scheduler.c)에서는 두 개의 뷰, 긴 정지, 비표시화, 오래된 알림 처리를 확인할 수 있습니다.

## 시계의 수명과 실패 시 처리

단조 시계가 제공하는 절대 시각을 밀리초 단위로 사용합니다. 같은 시각을 다시 전달하면 아무 변화가 없고, 이전 시각을 전달하면 오류가 발생합니다. 오랫동안 멈춘 뒤에는 지나간 깜박임을 모두 재생하지 않고 현재 시점의 상태로 바로 넘어갑니다.

공유 런타임에 연결된 터미널이나 뷰를 다른 런타임이나 수동 시계에서도 업데이트하려고 하면 `BUSY`입니다. 설정 변경 시 예약 실패는 이전 설정과 예약을 유지합니다. 실행 중인 예약 실패는 런타임의 status와 컴포넌트 진단에서 확인하십시오.

종료 시에는 알림 대상을 분리하고, 뷰를 제거한 후에 runtime을 해제합니다. 폐기된 포인터로 지연 알림을 전송하지 마십시오.

[애니메이션 API](../../include/boxrig/ui/animation.h), [깜박임 API](../../include/boxrig/ui/blink.h), [문서 목차](./index.md)
