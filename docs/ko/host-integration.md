# 터미널에서 호스트로의 요청을 처리함

[English](../en/host-integration.md) · [العربية](../ar/host-integration.md) · [Español](../es/host-integration.md) · [Français](../fr/host-integration.md) · [हिन्दी](../hi/host-integration.md) · [日本語](../ja/host-integration.md) · 한국어 · [Português](../pt/host-integration.md) · [Русский](../ru/host-integration.md) · [简体中文](../zh-CN/host-integration.md)

터미널 내에서 실행되는 프로그램이 보내는 제어 시퀀스에 따라, 창 제목을 변경하거나 클립보드나 데스크톱 알림을 사용할 수 있습니다. 요청을 파싱하는 것은 boxrig core이며, 실제로 OS를 조작하는 것은 터미널을 포함하는 애플리케이션입니다. 렌더링 및 입력 수신과 마찬가지로, 어떤 조작을 허용하고 어떻게 OS에 연결할지는 애플리케이션에서 선택할 수 있습니다.

## 제목 등의 요청을 받음

`boxrig_terminal_host_item_peek()`를 사용하여 첫 번째 요청을 읽습니다. 종류, flags, 길이가 포함된 payload, 필요한 경우 request ID를 가져올 수 있습니다. 빌린 데이터는 터미널의 다음 변경까지 유효하므로, 비동기로 보유할 경우 필요한 내용을 복사하십시오.

다음은 OS 연동을 제공하지 않는 애플리케이션에서 첫 번째 항목을 처리하는 함수입니다. 수신 데이터를 투입한 후의 터미널을 전달하면 요청을 큐에서 꺼내고, 완료 응답이 필요한 경우 사용 불가라고 반환합니다. 윈도우가 없는 core만의 구성에서도 사용할 수 있습니다.

```c
#include <boxrig/terminal.h>

boxrig_status discard_host_item(boxrig_terminal *terminal)
{
    boxrig_host_item item;
    if (!boxrig_terminal_host_item_peek(terminal, &item))
        return BOXRIG_STATUS_OK;

    /* Copy the ID before consuming the borrowed queue item. */
    uint64_t request_id = item.request_id;
    boxrig_status status = boxrig_terminal_host_item_consume(terminal);
    if (status != BOXRIG_STATUS_OK || request_id == 0) return status;
    return boxrig_terminal_complete_host_request(terminal, request_id,
        BOXRIG_HOST_REQUEST_UNAVAILABLE, NULL, 0);
}
```

제목이나 벨 등 완료 응답이 필요하지 않은 항목의 request ID는 0입니다. 제목에는 창/아이콘의 대상과 저장·복원 flags가 있습니다.

## 행과 열 수 변경 요청을 처리함

`CSI 8 ; rows ; columns t`은 `BOXRIG_HOST_ITEM_GRID_RESIZE`로 통보됩니다. `item.grid_resize`의 타입은 행과 열 각각의 지정을 보유하는 `boxrig_grid_size_request`입니다. 이 값은 직접 복사하여 보유할 수 있습니다.

| 지정 | mode | 호스트에서의 해석 |
| --- | --- | --- |
| 생략 | `BOXRIG_GRID_SIZE_KEEP` | 처리 시 현재 크기 유지 |
| 양의 정수 | `BOXRIG_GRID_SIZE_EXPLICIT` | `cells`로 지정된 행 수·열 수 |
| `0` | `BOXRIG_GRID_SIZE_DISPLAY` | 디스플레이 크기로부터 행 수·열 수 결정 |

예를 들어 `CSI 8 ; ; 132 t`은 행과 열 수를 유지하면서 132열을 요구합니다. 생략과 `0`의 구분은 [XTerm의 사양](https://invisible-island.net/xterm/ctlseqs/ctlseqs.html)을 따릅니다. 명시값은 `1`부터 `UINT32_MAX`까지이며, core는 수신 시 화면이나 스크롤 기록을 리사이즈하지 않습니다. 앱이 허용 여부와 리소스 상한을 확인한 후 실제 행과 열 수를 결정하십시오.

공통 UI에서는 layout authority를 가진 view의 `boxrig_ui_view_set_preferred_grid()`에 허용된 행과 열 수를 전달할 수 있습니다. 기존의 layout action과 revision으로 창 크기를 조정하고, 확정된 grid를 core와 통신 채널에 반영합니다. 거부할 경우에는 host item을 consume하기만 하면 됩니다. request ID는 `0`이며, 완료 API 호출이나 터미널로의 응답은 필요하지 않습니다.
표준 X11·Win32 호스트 어댑터와 동봉된 터미널은 통신 상대방으로부터의 크기 변경을 적용하지 않고 소비합니다. 고유한 정책을 사용하는 애플리케이션은 호스트 큐를 처리할 때 이 항목을 다루십시오.

호스트 큐가 가득 찬 경우, 일반 요청과 마찬가지로 `feed()`가 `WOULD_BLOCK`를 반환합니다. 큐를 처리한 후, `consumed_out` 이후의 미소비 데이터를 다시 큐에 넣으십시오.

## 응답과 완료를 반환합니다

완료가 필요한 요청은 consume한 후 동일한 ID에 한 번만 결과를 반환합니다. 성공, 앱 정책에 따른 거부, 환경상 이용 불가를 구별할 수 있습니다.

읽기 요청은 응답 순서를 유지하기 위해 후속 전송을 대기하게 할 수 있습니다. 실행하지 않는 요청에도 완료를 반환하십시오. 큐에 남아 있는 ID, 알 수 없는 ID, 완료된 ID에는 완료를 반환할 수 없습니다. 성공 시의 읽기 데이터에는 요청이 지정한 용량 상한이 있습니다.

## 클립보드 처리

OSC 52에서는 읽기 및 쓰기 요청을 받습니다. 수신할 수 있는 용량을 설정하는 것과 OS 상의 클립보드에 접근하는 것을 별개로 고려합니다. 앱은 사용 목적에 따라 허용하고, 읽기 결과 또는 거부를 반환합니다.

UI에서의 일반적인 붙여넣기도 비동기가 될 수 있습니다. 종료 시에는 해당 완료 알림이 이미 폐기된 터미널이나 창을 참조하지 않도록 처리를 중단하십시오. 표준 컴포넌트의 중지 및 폐기를 사용하는 경우에는 각 환경의 계약을 따르십시오.

## 링크와 작업 디렉터리 처리

OSC 7의 URI는 통신 상대가 보고한 작업 디렉터리입니다. OSC 8의 링크는 셀에 부수되는 정보입니다. 둘 다 수신했을 뿐으로, 호스트의 디렉터리 변경이나 브라우저 실행이 이루어지는 것은 아닙니다.

링크를 열기 위한 작업에는 사용자의 클릭 등 앱이 선택한 작업을 연결합니다. 허용할 URI의 종류와 실행 방법도 앱에서 결정합니다. 부속 터미널의 구체적인 작업은 [boxrig_term](./boxrig_term.md)을 참조하십시오.

## 데스크톱 알림 연결

OSC 99 알림에는 제목, 본문, 식별자, 긴급도, 포커스 등의 표시 조건이 있습니다. core의 정규화된 요청은 공통의 [알림 디스패치 API](../../include/boxrig/ui/notification_dispatch.h) 및 환경별 provider에 연결할 수 있습니다.

Linux 알림 프로바이더는 GLib/GIO를 사용하는 임의 모듈입니다. `make install-notification PREFIX=...`에 배치하고 `boxrig-notification`를 링크합니다. GTK 위젯만 사용한다고 해서 알림 프로바이더까지 필수가 되는 것은 아닙니다. 알림 서비스가 없는 경우의 결과도 처리하십시오.

## 외부 이미지 데이터 허용

Kitty 이미지의 파일이나 공유 메모리 전송은 core가 임의의 파일을 직접 여는 기능이 아닙니다. `GRAPHICS_DATA` 요청에는 이름, 오프셋, 크기, 용량, 읽기 후 삭제 요청 등이 포함됩니다. 호스트는 읽기 및 삭제 허용 여부를 판단한 후 결과를 반환합니다.

[POSIX 보조 API](../../include/boxrig/posix.h)를 사용하는 경우에도, 허용 정책은 호출 측의 책임입니다. 데이터를 읽을 수 있었는지, 삭제를 허용했는지, 터미널에 완료를 반환했는지를 혼동하지 마십시오.

## 애플리케이션의 권한 부여 정책을 결정하기

사용자 환경에 영향을 미치는 기능은 앱의 용도에 맞춰 개별적으로 허용합니다. 예를 들어, 로그 표시 전용이라면 제목만 반영하고, 클립보드 읽기와 외부 이미지 데이터 사용을 불가능하게 하는 구성도 취할 수 있습니다.

core의 용량 제한은 호스트의 허가를 대체하는 것이 아닙니다. 또한, 부속 터미널이 선택하는 초기 설정은 라이브러리 전체의 방침이 아닙니다. 보유 중인 요청, 미송신 응답, 종료의 순서는 [통신 세션](./sessions.md)과 함께 구현하십시오.

[호스트 요청 API](../../include/boxrig/terminal.h), [문서 목차](./index.md)
