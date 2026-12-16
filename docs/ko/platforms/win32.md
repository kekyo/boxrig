# Win32 애플리케이션에 포함하기

[English](../../en/platforms/win32.md) · [العربية](../../ar/platforms/win32.md) · [Español](../../es/platforms/win32.md) · [Français](../../fr/platforms/win32.md) · [हिन्दी](../../hi/platforms/win32.md) · [日本語](../../ja/platforms/win32.md) · 한국어 · [Português](../../pt/platforms/win32.md) · [Русский](../../ru/platforms/win32.md) · [简体中文](../../zh-CN/platforms/win32.md)

boxrig UI의 Win32 컴포넌트를 사용하면 기존의 `HWND` 내에 터미널의 자식 창을 배치할 수 있습니다. boxrig core에서 해석한 문자나 이미지를 표시하며, 키나 마우스, IME로 조작할 수 있습니다. 표준 렌더링, OpenGL, Direct3D 11에서 공통된 입력·배치·프레임 조작을 사용할 수 있습니다.

상위 창과 메시지 루프는 애플리케이션이 준비합니다. 셸을 실행하는 경우에는 PTY를 연결하지만, 고정 문자열이나 독자적인 통신 채널만으로도 사용할 수 있습니다.

## SDK 및 대상 아키텍처

SDK는 amd64와 i686를 별도로 생성합니다. 표준 버전은 `make install-win32-amd64 PREFIX=...`을, 32비트 버전은 끝에 `i686`을 붙인 타겟을 사용합니다. 링크할 앱과 SDK의 아키텍처를 일치시키십시오.

core, UI, Pty에서는 OS 요구 사항이 다릅니다. UI가 동작한다고 해서 OS에 포함된 ConPTY를 사용할 수 있다는 의미는 아닙니다. SDK 생성 및 링킹은 [빌드 가이드](../building.md), 가상 콘솔 연결은 [세션](../sessions.md)을 참조하십시오.

## 상위 창에 배치

다음은 기존의 상위 창 내에 터미널의 하위 창을 생성하는 함수의 예입니다. 동일한 UI 스레드에서 생성한 상위 창과, 터미널을 참조하는 UI 모델을 전달합니다. 생성 부분의 발췌이므로, 배치와 메시지·프레임 처리는 이후의 설명에 따라 연결해 주세요.

```c
#include <boxrig/win32.h>

boxrig_ui_status create_terminal_child(HINSTANCE instance, HWND parent,
    boxrig_ui_model *model, boxrig_win32_terminal_component **component_out)
{
    boxrig_win32_terminal_component_config config =
        boxrig_win32_terminal_component_config_default();
    return boxrig_win32_terminal_component_create_child(
        instance, parent, model, &config, component_out);
}
```

생성 후 영역을 할당하고 뷰를 활성화합니다. 컴포넌트는 자식 창과 뷰를 소유하며, 부모와 모델은 빌려 사용합니다. 앱이 소유한 렌더링 대상에 연결하는 `create_on_target()`에서는 메시지 전송과 렌더링 대상의 수명도 앱 측의 책임이 됩니다.

## 메시지 처리와 렌더링

메시지 루프에서 `pretranslate_message()`를 호출하여 처리되었는지 확인합니다. 앱이 직접 전달한 입력의 결과가 `BLOCKED`이면, 해당 입력을 보관하고 용량이 회복된 후 재시도하십시오. 보관 시의 입력 세대도 기록하고, `get_input_state()`의 세대가 바뀌면 오래된 입력을 폐기하십시오. 부모 또는 형제 창의 메시지는 평소와 같이 앱에서 처리하십시오.

세션 처리, 모델 동기화, 컴포넌트의 `frame()`를 순차적으로 진행합니다. `additional_dispatch`가 없으면 네이티브 메시지, PTY의 activity, 필요한 렌더링 완료를 한꺼번에 기다립니다.

렌더링 방식에 따라서는 `activity_handle()`가 핸들을 반환합니다. 대기 상태에서 해당 핸들의 알림을 받았을 때에만 `dispatch_activity()`를 호출합니다. 알림을 기다리지 않고 호출하여 렌더링을 진행하는 용도는 아닙니다. 전체 연결은 [컴포넌트 예](../../../examples/win32/component.c)를 참조하십시오.

## 입력을 일시적으로 금지합니다

`boxrig_win32_terminal_component_set_input_enabled(component, false)`로 입력을 차단할 수 있습니다. 터미널로 전송되지 않은 키, IME 확정, 클립보드 붙여넣기를 중지합니다. 선택, 복사, 스크롤 기록 이동, 렌더링, 앱의 입력 라우터는 계속 사용할 수 있습니다.

`get_input_state()`에서 `ENABLED`, `STOPPING`, `DISABLED`와 같은 입력 상태를 가져옵니다. 시작된 paste의 종료 부분을 전송 버퍼에 넣을 수 없는 동안에는, 금지 요청이 `BUSY`를 반환하여 `STOPPING`이 됩니다. `frame()`에서 재시도하고, `DISABLED`가 된 후 `true`로 재개하십시오. 입력 callback의 중간부터 요청한 경우에도 `BUSY`를 반환하지만, 이 경우에는 상태를 변경하지 않습니다.
금지 전에 core로 투입된 바이트는 유지되며, 터미널의 요청에도 응답합니다. 전송 대상으로의 배출 완료는 앱 측에서 확인하시기 바랍니다.

금지 및 재개를 넘나드는 키는 놓을 때까지 터미널로 보내지 않습니다. 이전 `WM_CHAR`는 재개 후 새로운 입력이 있을 때까지 폐기하며, IME 확정은 새로운 변환 및 재변환 시작까지 받아들이지 않습니다. 앱이 보류한 네이티브 메시지나 직접 호출하는 컴포지션 콜백에도, 보유 중인 입력 세대를 적용하십시오. 금지 중에는 창에서 IMM 컨텍스트를 일시적으로 제거하고, 재개 및 해제 시에 다시 적용합니다.
이 기간 동안 애플리케이션은 차용원 컨텍스트를 유지하고, 연관 관계를 변경해서는 안 됩니다. 이 차용 조건은 [ImmAssociateContext의 수명 계약](https://learn.microsoft.com/en-us/windows/win32/api/imm/nf-imm-immassociatecontext)을 따릅니다.

## 다른 상위 창으로 이동

`boxrig_win32_terminal_component_reparent(component, parent)`을 통해 소유한 하위 창을 다른 상위 객체로 이동할 수 있습니다. 표준 렌더링, OpenGL, Direct3D 11에서 동일한 API를 사용합니다. 하위 HWND, 뷰, 선택, 표시 설정, 터미널과의 통신 세션을 유지합니다.

부모는 동일한 프로세스·UI 스레드에서 생성하고, 자식과 동일한 DPI awareness로 설정하십시오. 자신이나 후손, 참조 대상을 사용하는 `create_on_target()`는 적용 대상이 아닙니다. OS에 의한 부모 변경 및 DPI awareness의 제약 사항은 [SetParent의 사양](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-setparent)을 참조하십시오.

키나 마우스가 눌려 있는 동안, 입력이 포착되는 동안, IME의 미확정 입력 중인 동안, 붙여넣는 동안, 렌더링 및 입력 콜백 중인 동안 등은 `BUSY`를 반환합니다. 해당 처리를 마친 후 이벤트 루프에서 다시 시도하십시오. 앱이 보류한 입력은 `get_input_state()`의 세대가 바뀐 시점에서 폐기합니다.

`OK`이면 부모 교환은 완료되었으므로 기존 부모를 폐기할 수 있습니다. 실패할 경우 기존 부모는 유지합니다. 새 부모는 다음 이전 또는 컴포넌트 폐기까지 살려두십시오. 배치와 행과 열 수는 변하지 않으므로, 이동 대상 영역을 `allocate()`에 전달하십시오. 포커스는 `request_focus()`로 별도로 지정하십시오. 이동 대상의 DPI가 변경되는 경우에는 다음 절의 글꼴 크기 업데이트도 필요합니다.

[왕복 이전 예제](../../../examples/win32/transfer.c)는 F6로 동일한 ConPTY 세션을 두 창 사이에서 이동합니다. `make build/win32/amd64/examples/win32_transfer.exe`로 생성할 수 있습니다. 32비트 버전은 경로의 `amd64`를 `i686`으로 바꾸십시오.

## DPI와 리사이즈

실제 클라이언트 영역을 `allocate()`에 전달하고, 확정된 행과 열 수를 터미널과 PTY에 반영합니다. DPI나 글꼴 변경으로 인해 셀 크기도 달라지므로, 이전 크기로부터 열 수를 계속 계산하지 마십시오. 출력 DPI가 변경되면, `get_font_rendering_policy()`로 가져온 설정의 `dpi_x`와 `dpi_y`를 업데이트하여 `set_font_rendering_policy()`에 전달하십시오.
다음으로 새 영역을 `allocate()`에 전달하고, 레이아웃 요청을 평소와 같이 완료하십시오. 이동 API 자체는 DPI를 가져오지 않으며, 글꼴 설정을 유지합니다. 모델에 대한 행과 열 수를 결정하는 요소는 하나입니다.

부모가 화면 위를 이동한 경우, 후보 창의 위치에도 반영됩니다. `resynchronize_ime_placement()`는 이동 후의 IME 위치를 다시 알리는 API입니다. 이 자체는 렌더링이나 모델 동기화를 수행하지 않습니다.

## 렌더링 방식 선택

| 용도 | API·가이드 |
| --- | --- |
| 표준 Win32 표시 | 이 페이지의 `create_child()` |
| OpenGL 자식 창 | [OpenGL 컴포넌트](../../../include/boxrig/win32/opengl_component.h) 및 [렌더링 방식](../renderers.md) |
| Direct3D 11 자식 창 | [Direct3D 11 컴포넌트](../d3d11-component.md) |
| 애플리케이션 소유의 Direct3D 렌더링 대상 | [Direct3D 11 렌더러](../d3d11-renderer.md) |

방식을 전환하더라도 터미널과 모델은 유지할 수 있습니다. 기존 컴포넌트가 가진 레이아웃 결정 권한과 렌더링 리소스를 해제한 후, 새로운 컴포넌트를 연결합니다.

## 투명도와 상위 창의 조건

터미널 배경에 알파를 적용하는 설정과 최상위 레벨을 데스크톱에 투명도로 표시하는 설정은 별개입니다. 렌더링 방식에 맞는 상위 창 구성이 필요하며, 컴포넌트가 상위 창의 스타일을 변경하는 것은 아닙니다.

표준 렌더링의 예는 [host_opacity.c](../../../examples/win32/host_opacity.c)에, Direct3D 11의 예는 [전용 가이드](../d3d11-component.md#투명도와-크기-변경)에 있습니다. 설정한 값만으로 성공으로 판단하지 말고, 실제 투명도 상태를 가져오십시오.

## 해제 및 배포처 확인

생성된 UI 스레드에서 대기 등록과 입력을 중단한 후 컴포넌트를 폐기합니다. 그 후 모델, 터미널, 부모의 리소스를 해제합니다. 통신 세션이 있는 경우에는 그것도 터미널과PTY보다 먼저 중단하십시오.

배포 지점에서는 렌더링 API, GPU, ConPTY의 가능 여부를 구분하여 확인합니다. 설치되는 예와 공개 API의 세부 사항은 [Win32 헤더](../../../include/boxrig/win32.h)와 [SDK의 빌드](../building.md)에서 확인할 수 있습니다.

[문서 목차](../index.md)
