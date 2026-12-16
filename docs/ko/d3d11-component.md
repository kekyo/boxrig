# Direct3D 11 하위 창 사용

[English](../en/d3d11-component.md) · [العربية](../ar/d3d11-component.md) · [Español](../es/d3d11-component.md) · [Français](../fr/d3d11-component.md) · [हिन्दी](../hi/d3d11-component.md) · [日本語](../ja/d3d11-component.md) · 한국어 · [Português](../pt/d3d11-component.md) · [Русский](../ru/d3d11-component.md) · [简体中文](../zh-CN/d3d11-component.md)

boxrig UI의 Direct3D 11 컴포넌트를 사용하면 기존 Win32 창 내에 GPU로 그리는 터미널을 배치할 수 있습니다. 터미널, 모델, 입력, 배치 API는 표준 Win32 컴포넌트와 공통입니다. 애플리케이션이 상위 창을 준비하고, 컴포넌트가 디바이스, 스와프체인, 표시의 완료 대기를 관리합니다.

[실행 예](#실행-예)에서는 고정 문자열 표시, 투명도, 렌더링 방식의 전환을 시험해 볼 수 있습니다. 이미 애플리케이션이 가지고 있는 texture에 그리는 경우에는, [Direct3D 11 렌더러](./d3d11-renderer.md)를 사용하십시오.

## 사용 가능한 환경 및 SDK

Direct3D 11과 Direct2D 1.1이 필요합니다. API 제공 조건에는 Windows 7 SP1의 Platform Update 또는 Windows 8 이후가 포함되지만, 실제로 필요한 인터페이스와 렌더링 대상을 생성할 수 있는 것도 조건입니다. 투명도 합성에는 추가 기능이 필요합니다. [Microsoft의 Platform Update 설명](https://learn.microsoft.com/en-us/windows/win32/direct3darticles/platform-update-for-windows-7)을 참조하십시오.
OS와 GPU에 따라 달라지는 표시 및 투명도 확인 방법은, [실기기 테스트 절차](./development/testing.md#windows-실기기-준비하기)를 참조하십시오.


리포지토리 루트에서 아키텍처별로 별도의 SDK를 만듭니다.

```sh
make install-win32-d3d11-amd64 PREFIX="$PWD/build/sdk-d3d11-amd64"
export PKG_CONFIG_LIBDIR="$PWD/build/sdk-d3d11-amd64/lib/pkgconfig"
x86_64-w64-mingw32-gcc -std=c99 -Wall -Wextra -Wpedantic -Werror \
  build/sdk-d3d11-amd64/share/boxrig/examples/win32/d3d11_component.c \
  $(pkg-config --cflags --libs --static boxrig-win32-d3d11) \
  -o build/d3d11_component.exe
```

i686에서는 대상, 프리픽스, 컴파일러를 i686용으로 변경합니다. 이 모듈은 정적 라이브러리입니다. boxrig의 DLL을 추가로 배치할 필요는 없습니다.

## 상위 창에 배치

다음은 GPU로 렌더링하는 터미널의 하위 창을 만드는 함수입니다. COM, 상위 창, 터미널 및 UI 모델을 준비한 후에 호출하는 생성 부분의 발췌입니다. 배치와 프레임 처리를 연결하면 core로 전달한 문자를 표시할 수 있습니다. 생성 실패의 자세한 이유는 `native_result`로 반환됩니다.

```c
#include <boxrig/win32/d3d11_component.h>

boxrig_ui_status create_d3d11_child(HINSTANCE instance, HWND parent,
    boxrig_ui_model *model, HRESULT *native_result,
    boxrig_win32_terminal_component **component_out)
{
    boxrig_win32_terminal_component_config config =
        boxrig_win32_terminal_component_config_default();
    boxrig_win32_d3d11_config graphics = boxrig_win32_d3d11_config_default();
    graphics.creation_result = native_result;
    return boxrig_win32_d3d11_terminal_component_create_child(
        instance, parent, model, &config, &graphics, component_out);
}
```

기본적으로 하드웨어 장치를 요청합니다. 실패하더라도 WARP나 표준 렌더링을 자동으로 다시 선택하지 않습니다. 생성 시의 출력 포인터는 생성 중에만 사용되며, 컴포넌트에 보유되지 않습니다. 전체의 성공 여부는 `boxrig_ui_status`로 판단합니다.

## 렌더링과 대기를 진행하기

모델 동기화 후에 일반적인 `boxrig_win32_terminal_component_frame()`를 호출합니다. `additional_dispatch`가 거짓이 되면, 네이티브 메시지와 `activity_handle()`를 함께 기다립니다. 해당 핸들의 알림을 실제로 받은 후에 `dispatch_activity()`를 호출하여 다음 프레임으로 진행합니다.

`frame_pending`가 참이라는 이유만으로 루프를 계속 돌리지 마십시오. 생성, 입력, 렌더링, 폐기는 생성 스레드에서 수행합니다. 전체 예제의 [run_component](../../examples/win32/d3d11_component.c)에서 대기와의 연결을 확인할 수 있습니다.

## 투명도와 크기 변경

배경의 알파와 최상위 레벨의 투명도는 구분합니다. 컴포넌트가 제공하는 표시면의 알파만으로는 데스크톱까지 비치는 것은 아닙니다. 부모를 관리하는 애플리케이션이 합성 조건을 준비합니다.

첨부된 `--transparent` 예는 non-layered인 부모에 `WS_EX_NOREDIRECTIONBITMAP`을 사용하는 구성입니다. 부모 스타일의 의미는 [Windows의 확장 창 스타일](https://learn.microsoft.com/en-us/windows/win32/winmsg/extended-window-styles)을 참조하십시오. `--fallback`에서는 컴포넌트와 부모 창을 폐기하고, 표준 렌더링용 부모를 다시 만듭니다. 투명도용 부모 스타일을 그대로 불투명 렌더링으로 이어가지 않는 구성입니다.

일반적인 부모를 유지하면서 배경 투명도와 전체 반투명도를 전환하는 구성은, 포함된 터미널의 [투명도 제어](../../examples/boxrig_term/win32/opacity.c)를 참조하십시오. 부모의 배경 렌더링이나 속성 적용은 부모의 소유자가 수행합니다.

크기 변경은 공통의 `allocate()`에 전달합니다. 새로운 렌더링 대상을 준비하는 동안에도 바로 직전에 완성된 표시를 유지합니다. 네이티브 크기와 터미널의 행과 열 수를 확정한 후, 각각의 완료 처리를 반환하십시오.

## 장애 조사 및 복구

`get_diagnostics()`에는 HRESULT, 합성 실패, 디바이스와 렌더링 대상의 세대, 실제 alpha, 수락된 프레임 수가 남습니다. DirectComposition만 사용할 수 없는 경우에는 불투명 렌더링을 이용할 수 있을 수 있습니다. 필수 투명도 요구 사항을 충족하지 못하면 실패합니다.

관리 대상 장치가 소실되면 컴포넌트가 리소스를 재구성합니다. 복구할 수 없는 경우, 애플리케이션이 컴포넌트와 필요한 상위 요소를 폐기하고, 동일한 터미널과 모델로 다른 방식을 생성합니다. 전환을 선택하는 처리는 앱 측에 명시적으로 배치합니다.

## 실행 예

Windows에서 `d3d11_component.exe`를 실행하면 고정 문자열의 터미널을 표시합니다. `--check`는 첫 번째 프레임을 완료한 후 종료합니다. `--transparent --fallback`은 투명도 표시에서 표준 렌더링으로의 재구성이며, `--warp`는 명시된 WARP에서의 동작 확인입니다.

[완전한 소스](../../examples/win32/d3d11_component.c), [Win32의 내장](./platforms/win32.md), [문서 목차](./index.md)
