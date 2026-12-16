# 스크롤 위치와 바 처리

[English](../en/scrollbars.md) · [العربية](../ar/scrollbars.md) · [Español](../es/scrollbars.md) · [Français](../fr/scrollbars.md) · [हिन्दी](../hi/scrollbars.md) · [日本語](../ja/scrollbars.md) · 한국어 · [Português](../pt/scrollbars.md) · [Русский](../ru/scrollbars.md) · [简体中文](../zh-CN/scrollbars.md)

boxrig UI에서는 과거의 출력을 스크롤하여 읽고, 현재의 출력 위치로 돌아갈 수 있습니다. 컴포넌트에 부속된 표준 바를 사용하는 방법과, 애플리케이션의 바를 연결하는 방법이 있습니다. 스크롤 기록의 범위와 현재 위치는 boxrig core가 관리하며, UI에서 가져오거나 변경할 수 있습니다.

## 스크롤 위치 처리

다음은 애플리케이션이 독자적으로 관리하는 UI 뷰를 현재 출력 위치로 되돌리는 함수입니다. 생성 및 동기화가 완료된 뷰와, 이동 여부를 받는 `bool` 변수로의 포인터를 전달합니다. 표준 컴포넌트의 바를 사용하는 경우, [표준 바 설정](#표준-바-설정)으로 진행하십시오.

```c
#include <boxrig/ui.h>

boxrig_ui_status scroll_to_output(boxrig_ui_view *view, bool *changed_out)
{
    return boxrig_ui_view_apply_scrollbar_action(
        view, BOXRIG_SCROLLBAR_BOTTOM, 0, changed_out);
}
```

스크롤 기록의 중간 부분을 보고 있던 경우 최신 위치로 이동합니다. 이미 같은 위치인 경우, 스크롤 기록이 없는 경우, alternate 화면에서는 아무것도 변경되지 않습니다. 결과는 반환값과 `changed_out` 모두에서 확인합니다.

`apply_scrollbar_action()`은 위치를 변경하면 모델의 동기화도 수행합니다. 애플리케이션은 요청된 프레임 처리를 진행하여 새로운 위치를 렌더링합니다. `get_scrollbar_state()`에서 다음 상태를 가져올 수 있습니다.

| 상태 | 의미 |
| --- | --- |
| `history_rows` | 접기 후 스크롤 기록의 행 수 |
| `viewport_rows` | 표시 영역의 행 수 |
| `viewport_offset` | 현재 출력 위치에서 스크롤 기록 쪽으로 되감긴 행 수 |
| `position` | 가장 오래된 것을 0으로 하고 현재 출력 위치를 `history_rows`로 하는 위치 |
| `enabled` | 현재 화면에서 스크롤 기록을 이동할 수 있는지 |
| `revision` | 상태가 변경될 때 업데이트되는 번호 |

처음 5개 항목은 `state.model` 내에 있습니다. 동일한 모델의 뷰는 스크롤 위치와 revision을 공유합니다. revision 비교는 동일한 모델이 존재하는 동안에만 유효합니다.

## 스크롤 기록 용량 변경

프라이머리 화면에 저장하는 스크롤 기록의 상한은 물리적 행 단위입니다. `boxrig_terminal_set_scrollback_capacity()`로 실행 중에 변경할 수 있으며, 현재 값은 `boxrig_terminal_scrollback_capacity()`로 가져옵니다. 늘리는 경우 기존 스크롤 기록을 유지하고, 줄이는 경우 가장 오래된 행부터 즉시 폐기합니다. 0을 지정하면 스크롤 기록을 삭제합니다. 지정할 수 있는 최대값은 `BOXRIG_SCROLLBACK_CAPACITY_MAX`입니다. 상한 초과나 메모리 부족으로 실패한 경우, 용량, 스크롤 기록, 표시 위치 등은 변경되지 않습니다.
core를 직접 변경한 경우, 사용 중인 UI 모델을 동기화한 후 프레임 처리를 진행하십시오.

## 스크롤 기록의 압축 방식을 선택합니다

생성 직후의 터미널은 스크롤 기록을 비압축 상태로 유지합니다. 화면 밖의 스크롤 기록에 사용하는 메모리를 줄이려면, 터미널별로 `boxrig_terminal_set_scrollback_compression()`를 사용하여 압축 방식을 선택합니다.

| 지정값 | 저장 방식 |
| --- | --- |
| `BOXRIG_SCROLLBACK_COMPRESSION_NONE` | 비압축(기본) |
| `BOXRIG_SCROLLBACK_COMPRESSION_PACKED` | 셀의 문자와 속성을 행별로 묶는 독자적인 형식 |
| `BOXRIG_SCROLLBACK_COMPRESSION_DEFLATE_LEVEL_1` | 독자적인 형식의 행을 묶어 DEFLATE 레벨 1로 압축 |

이미 보유하고 있는 스크롤 기록도 전환 대상입니다. 전환에 필요한 메모리를 확보할 수 없는 경우 `BOXRIG_STATUS_OUT_OF_MEMORY`이 반환되며, 기존 방식으로 스크롤 기록을 참조할 수 있습니다. 현재 설정은 `boxrig_terminal_scrollback_compression()`로 가져옵니다.

표시 중인 행과 쓰기 대상 화면은 모든 방식에서 비압축입니다. 스크롤, 선택 영역 복사, 검색에는 기존 API를 사용합니다.

## 표준 바 설정

표시 방침은 ALWAYS, AUTO, NEVER입니다. 상수의 접두사는 `BOXRIG_UI_SCROLLBAR_`입니다. 기본값인 ALWAYS는 영역을 항상 확보하며, 이동할 수 없을 때는 비활성 표시로 합니다. AUTO는 스크롤 기록 이동이 가능한 경우에만 표시하고, NEVER는 너비를 본문에 반환합니다.

각 컴포넌트의 `set_scrollbar_visibility()`로 설정하고, `get_scrollbar_visibility()`로 요청 및 실제 배치를 가져옵니다. `pending`가 참이면 배치나 행과 열 수의 변경이 완료되지 않았습니다. 바를 숨겨도 스크롤 기록은 사라지지 않지만, 본문의 열 수가 바뀔 수 있습니다.

X11과 Win32에서는 생성 설정의 `scrollbar_presentation`으로 네이티브 하위 스크롤바 또는 렌더링 영역 내 스크롤바를 선택할 수 있습니다. NONE으로 생성한 경우, 표시 방침을 변경하는 것만으로는 표준 스크롤바가 추가되지 않습니다. Wayland의 기본값은 렌더링 영역 내 스크롤바입니다.

GTK에서는 터미널 위젯을 부모에 추가하기 전에 `create_scroll_container()`로 표준 컨테이너를 생성합니다. 반환되는 floating reference를 앱에서 인수하여 컨테이너를 배치합니다. 생성 후의 GTK 측 표시 방침을 독자적으로 덮어쓰지 말고, boxrig의 설정을 사용하십시오.

## 앱 측 바 연결

프레임 처리에서 상태를 읽고, revision이 변경된 경우에만 바의 범위와 위치를 업데이트합니다. core를 직접 변경한 경우에는 먼저 모델을 동기화합니다. 상태를 가져오는 것만으로는 위치 변경이나 재렌더링 정보의 소비를 수행하지 않습니다.

바 조작은 LINE_UP/DOWN, PAGE_UP/DOWN, TOP, BOTTOM, POSITION으로 변환합니다. POSITION 값은 가장 오래된 것을 0으로 하는 절대 위치입니다. 다른 조작에서는 위치 인수를 사용하지 않습니다.

바에 상태가 반영된 알림이 다시 터미널에 대한 조작이 되지 않도록 하십시오. [X11](../../examples/x11/external_scrollbar.h), [Win32](../../examples/win32/external_scrollbar.h), [GTK 3](../../examples/gtk3/external_scrollbar.h), [GTK 4](../../examples/gtk4/external_scrollbar.h), [Wayland](../../examples/wayland/external_scrollbar.h) 연결 예제에는 이 처리가 포함됩니다.

## 구성 및 배율 변경

표준 바가 확보하는 너비는 X11과 Win32에서는 픽셀이며, GTK와 Wayland에서는 논리 픽셀입니다. 네이티브 Wayland의 기본값은 14 논리 픽셀입니다. 외부 바에서는 배치와 확대율을 앱 측에서 관리합니다.

변경이 충돌하는 경우 `BUSY`를 반환하며 새로운 정책을 받아들이지 않습니다. 받아들인 후에는 일반적인 이벤트, 프레임, 행과 열 수 변경을 완료합니다. 드래그 중에 바를 숨기면 해당 드래그는 종료되며, 남은 해제 이벤트를 터미널 입력으로 전송하지 않습니다.

## 데모로 확인하기

`BOXRIG_SCROLLBAR=auto` 등을 지정하여 [부속 터미널](./boxrig_term.md)을 실행할 수 있습니다. 명시한 경우 Ctrl＋Shift＋F9로 ALWAYS, AUTO, NEVER를 전환합니다. 설정되지 않은 경우 ALWAYS이며, 이 단축키는 적용되지 않습니다.

직접 그리는 슬라이더에는 `boxrig_scrollbar_calculate_thumb()`와 `position_from_thumb()`를 사용할 수 있습니다. 정의와 각 상태의 의미는 [공개 헤더](../../include/boxrig/ui/scrollbar.h)를 참조하십시오.

[문서 목차](./index.md)
