# 네이티브 Wayland에 통합하기

[English](../../en/platforms/wayland.md) · [العربية](../../ar/platforms/wayland.md) · [Español](../../es/platforms/wayland.md) · [Français](../../fr/platforms/wayland.md) · [हिन्दी](../../hi/platforms/wayland.md) · [日本語](../../ja/platforms/wayland.md) · 한국어 · [Português](../../pt/platforms/wayland.md) · [Русский](../../ru/platforms/wayland.md) · [简体中文](../../zh-CN/platforms/wayland.md)

boxrig UI의 네이티브 Wayland 버전을 사용하면, 애플리케이션이 소유하는 서피스의 자식으로 터미널을 표시할 수 있습니다. 터미널의 내용을 관리하는 boxrig core에 Wayland에서의 렌더링과 입력 수신을 결합한 구성입니다. GTK를 거치지 않고 Wayland의 이벤트 루프를 구성하고자 할 때 사용합니다. display, 전용 이벤트 큐, 부모 서피스, 최상위 레벨 구성은 애플리케이션이 관리합니다.

## 필요한 프로토콜 및 라이브러리

빌드에는 Wayland, xkbcommon, Pango/Cairo 및 리포지토리에서 고정된 wayland-protocols를 사용합니다. `make install-wayland PREFIX=...`로 SDK를 준비하고, `boxrig-wayland`의 pkg-config 정보로 링크할 수 있습니다. 자세한 내용은 [빌드 가이드](../building.md)를 참조하십시오.

실행 시 얻어지는 프로토콜은 컴포지터에 따라 다릅니다. 필수 기능이 갖춰질 때까지 context는 초기화 중이 되며, 지원되지 않는 입력 및 배율 기능은 진단을 통해 판별합니다. 프로토콜 정의는 [고정된 wayland-protocols](../../../deps/wayland-protocols)도 참조할 수 있습니다.

## 서피스와 컴포넌트를 준비합니다

다음은 준비된 부모 surface 내에 터미널을 배치하기 위해 자식 surface를 생성하는 함수의 예입니다. 부모 surface와 터미널, UI 모델에 더해, Wayland 연결 정보를 가진 context를 준비합니다.

`boxrig_wayland_context_create()`에 연결과 전용 큐를 전달하면 비동기로 registry를 조회하기 시작합니다. 생성 함수 자체는 roundtrip도 이벤트 읽기도 수행하지 않습니다. 이벤트를 처리하여 context가 READY가 된 후에 다음 생성 부분을 호출합니다. `animations`에는 같은 루프에서 사용하는 [애니메이션 runtime](../blinking.md)을 전달합니다.

```c
#include <boxrig/wayland.h>

boxrig_ui_status create_terminal_surface(boxrig_wayland_context *context,
    struct wl_surface *parent, boxrig_ui_model *model,
    boxrig_ui_animation_runtime *animations,
    boxrig_wayland_terminal_component **component_out)
{
    boxrig_wayland_terminal_component_config config =
        boxrig_wayland_terminal_component_config_default();
    config.animation_runtime = animations;
    return boxrig_wayland_terminal_component_create(
        context, parent, model, &config, component_out);
}
```

컴포넌트는 자식 surface와 subsurface를 소유합니다. 부모 surface, context, 모델은 차용합니다. 현재 API는 자식 surface 방식이며, 임의의 기존 surface에 대한 렌더링을 동일한 생성 API로 처리하는 것은 아닙니다.

## 이벤트 대기 및 렌더링

전용 큐의 dispatch 후에 `boxrig_wayland_context_dispatch()`를 호출하여 받은 알림을 처리합니다. 통신을 통한 변경을 모델에 동기화한 후, 컴포넌트의 `frame()`를 호출합니다.

display로의 전송은 애플리케이션이 flush하며, 성공 여부를 `boxrig_wayland_context_note_flushed()`에 전달합니다. 읽기 준비와 취소를 포함한 Wayland 대기 절차는 [실제 이벤트 루프](../../../examples/boxrig_term/wayland/event_loop.c)를 참고하십시오. display,PTY, 클립보드, IME, 키 리피트, 깜박임의 만료 시점을 하나의 대기로 통합하고 있습니다.

`frame_pending`가 참이더라도 `additional_dispatch`가 거짓이면, 버퍼의 release나 frame callback을 기다리고 있는 경우가 있습니다. 이 기간 동안 렌더링을 반복해도 진행되지 않습니다.

## 크기·확대율·장식

`allocate()`에 전달하는 위치와 크기는 surface의 논리 좌표입니다. 컴포넌트는 출력 배율에 맞춘 물리 픽셀의 렌더링 대상을 준비합니다. 정수 배율과, 사용 가능한 경우 fractional scale을 처리합니다.

자식의 배치 변경 시에는 부모의 커밋이 필요해질 수 있습니다. `take_host_action()`에서 가져온 요청에 따라, 앱이 부모를 커밋한 후 `complete_parent_commit()`에 동일한 리비전을 반환합니다. boxrig은 대여 중인 부모를 함부로 커밋하지 않습니다.

최상위 레벨의 장식은 앱 측의 작업입니다. 포함된 데모는 사용 가능한 환경에서 libdecor을 사용하지만, boxrig의 컴포넌트를 사용하기 위한 필수 조건은 아닙니다.

## 다른 상위 surface로 이동

`boxrig_wayland_terminal_component_request_reparent(component, parent, &revision)`을 통해 동일한 연결의 상위 surface로 이전을 요청할 수 있습니다. 처음 배치를 마친 컴포넌트가 대상입니다. 공유 메모리 렌더링과 OpenGL 모두에서 자식 surface, view, 선택, 표시 설정, 터미널 및 통신 세션을 유지합니다.
유효한 서피스를 부모로 지정하세요. 자기 자신이나 자신의 하위 서피스를 부모로 지정할 수 없습니다.

`OK`는 요청의 수락을 나타냅니다. 수락 시 이전 부모와의 관계를 해제하므로, 이전 부모는 이 시점에서 폐기할 수 있습니다. 새로운 부모는 이동 완료 후에도 다음 이동 요청의 수락 또는 컴포넌트의 폐기까지 살려두십시오. 자식 surface는 이동 중에 일시적으로 비표시됩니다. 부모-자식 관계와 커밋 조건은 [Wayland의 subsurface 사양](https://wayland.freedesktop.org/docs/html/apa.html#protocol-spec-wl_subsurface)을 따릅니다.

일반적인 `frame()`를 진행하고, `take_host_action()`가 반환한 `action.parent`를 커밋하십시오. 해당 요청의 revision을 `complete_parent_commit()`로 반환하고, 큐와 context의 디스패치를 계속하십시오. 진단의 `effective_reparent_revision`이 요청 시의 revision과 일치하면, 서버가 부모 변경을 처리한 것입니다.
화면에 표시 완료와는 구별하십시오. 이전 revision의 완료 알림에서는 새로운 이전이 완료되지 않습니다.

입력·렌더링·배치 처리 중이거나 다른 이동 중일 때는 `BUSY`를 반환하고 이전 상태를 유지합니다. 키나 마우스 입력, 미확정 입력, 붙여넣기가 끝난 후 다시 시도하십시오. 수락 전에 실패한 경우 이전 부모를 유지합니다. 수락 후 새로운 관계를 준비하는 중에 리소스 부족으로 실패한 경우, 요청을 유지한 채 `frame()`로 다시 시도합니다. 연결이 끊어질 때는 일반 종료 처리로 진행하십시오.

이동 중인 입력은 폐기하며, 앱이 보류한 구세대 입력도 재전송하지 않습니다. 완료를 기다리는 동안 지정한 상위 요소로 키보드 포커스가 이동한 경우, 완료 후 입력을 재개합니다. 그 외의 경우에는 앱 측에서 이동 대상의 포커스를 설정해 주십시오. 이동 후에는 상위 요소로의 입력 전송도 명시적으로 지정한 상위 요소만 대상으로 합니다. 이동 대상의 배치가 결정되면 `allocate()`에 전달하고, 행과 열 수의 변경을 통신 대상에 반영합니다.

[왕복 이전 예제](../../../examples/wayland/transfer.c)는 F6로 이동합니다. `make build/examples/wayland_transfer`로 공유 메모리 버전을, `make build/examples/wayland_transfer_opengl`로 OpenGL 버전을 생성할 수 있습니다.

## 입력 및 클립보드

기본 AUTO는 후보 정책이 CLIENT가 아니고 text-input-v3 version 2를 사용할 수 있는 경우, 컴포지터를 통한 입력을 우선시합니다. 그 외의 경우에는 IBus와 fcitx 5/4를 자동으로 감지합니다. 애플리케이션에서 입력 경로를 명시적으로 지정하는 것도 가능합니다. 주변 문자열, 후보 표시, 입력 경로의 결과는 context와 컴포넌트의 진단을 통해 확인합니다.

클립보드 전송용 FD는 `prepare_wait_sources()`에서 가져와 준비 상태를 `dispatch_wait_sources()`로 전달합니다. FD는 차용한 것이므로 닫지 마십시오. Wayland 또는 전송의 dispatch 후에는 대기 대상을 다시 취합니다. 직접 IME 연결에는 `prepare_ime_poll()`와 `dispatch_ime_poll()`도 사용합니다.

컴포넌트에서 터미널로 보내는 입력을 금지하는 API는 `boxrig_wayland_terminal_component_set_input_enabled(component, false)`입니다. 금지 및 재개할 때마다 입력 세대가 바뀌며, 대기 키, IME 확정, 수신 중인 클립보드, 시작되지 않은 붙여넣기를 비활성화합니다. 금지 상태에서 계속 눌려 있는 키는 놓을 때까지 전송하지 않습니다.
선택, 복사, 스크롤 기록 이동, 로컬 키 및 마우스 조작, 렌더링, 터미널로의 문의에 대한 응답은 계속됩니다.

이미 시작된 paste의 종단을 투입할 수 없는 경우, 금지 요청은 `BUSY`를 반환하고 상태는 `STOPPING`이 됩니다. core 출력을 평소와 같이 처리하면서 context의 dispatch를 계속하십시오. `get_input_state()`가 반환하는 상태가 `DISABLED`가 되면, 재개를 요청할 수 있습니다. 정지 완료는 필요한 종단을 core로 투입한 시점입니다. 통신 채널로의 배출 완료는 호스트가 관리합니다.
입력 처리 중인 콜백에서 호출한 경우에도 `BUSY`를 반환하지만, 이 경우에는 상태를 변경하지 않습니다. 금지로 인해 전송 FD가 무효화될 수 있으므로, 대기 대상을 다시 설정하십시오.

## OpenGL 선택 및 종료

OpenGL 버전은 `boxrig-wayland-ogl`과 [전용 생성 API](../../../include/boxrig/wayland/opengl_component.h)를 사용합니다. 공통의 입력, 배치, 부모 커밋에 대한 책임은 변경되지 않습니다.

종료 시에는 대기 등록과 콜백을 중지하고, 컴포넌트를 해제하며, context를 해제합니다. 그 후 앱이 소유한 surface, 큐, display를 해제하십시오. 라이브러리는 대여한 display를 끊지 않습니다.

[Wayland 공개 API](../../../include/boxrig/wayland.h), [데모 실행](../boxrig_term.md), [문서 목차](../index.md)
