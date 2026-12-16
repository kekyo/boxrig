# 렌더링 방식 선택

[English](../en/renderers.md) · [العربية](../ar/renderers.md) · [Español](../es/renderers.md) · [Français](../fr/renderers.md) · [हिन्दी](../hi/renderers.md) · [日本語](../ja/renderers.md) · 한국어 · [Português](../pt/renderers.md) · [Русский](../ru/renderers.md) · [简体中文](../zh-CN/renderers.md)

boxrig UI는 기존 창 내에 터미널을 표시하는 구성과 애플리케이션의 GPU 렌더링 대상에 터미널을 그리는 구성 모두에서 사용할 수 있습니다. 창에 배치할 경우에는 환경별 컴포넌트를, 애플리케이션의 FBO나 texture로 출력할 경우에는 렌더러를 선택합니다. 터미널의 문자와 속성을 유지하는 boxrig core는 두 구성 모두에서 공통입니다.

렌더링을 모두 직접 구현하는 경우, core에서 셀을 가져오는 방법도 있습니다. 그 최소 예제는 [README](../../README_ko.md#화면-없이-터미널-출력-해석하기)이며, 구현 절차는 [core용 step-by-step](./step-by-step/step-by-step-core.md)을 참조하십시오.

## 표준 컴포넌트와 렌더링 API

컴포넌트를 사용하면 입력, 배치, 글꼴, 렌더링 대상, 표시 완료를 한꺼번에 처리할 수 있습니다. 먼저 [X11](./platforms/x11.md), [GTK](./platforms/gtk.md), [Wayland](./platforms/wayland.md), [Win32](./platforms/win32.md) 중에서 환경을 선택하십시오.

렌더러만 사용하는 경우, 뷰의 생성, 할당, 프레임 수신, 네이티브 표시, 리소스 수명은 애플리케이션이 관리합니다. 수신 데이터와 모델의 동기화는 양쪽 모두에서 공통입니다.

## 렌더링 방식 선택

| 방식 | 주요 용도 | 애플리케이션이 준비하는 것 |
| --- | --- | --- |
| Pango/Cairo | Linux의 표준 컴포넌트 | 상위 창, GTK 컨테이너, 상위 surface 등 |
| DirectWrite/GDI | Win32의 표준 컴포넌트 | 상위 창 |
| OpenGL 컴포넌트 | X11, Wayland, Win32의 GPU 표시 | 해당 상위 요소 및 이벤트 루프 |
| GTK의 OpenGL 설정 | GTK 위젯 내의 GPU 표시 | GTK의 배치 및 프레임 연결 |
| OpenGL 렌더러 | 앱의 FBO 등으로 렌더링 | 컨텍스트, 함수 해결, 렌더링 대상 및 그 세대 |
| Direct3D 11 컴포넌트 | Win32의 GPU 표시 및 투명도 | 조건에 맞는 상위 창 |
| Direct3D 11 렌더러 | 앱의 텍스처로 렌더링 | 디바이스 및 렌더링 대상 |

어떤 방식이든 터미널의 문자와 속성은 core에 보유됩니다. 렌더링 방식의 선택은 터미널 프로토콜을 변경하는 작업이 아닙니다. 임의의 렌더링 라이브러리를 링크하지 않은 구성에서도 표준 컴포넌트를 사용할 수 있습니다.

## 블록 문자 렌더링 방식

표준 렌더러에서는 `█`나 `▀`와 같은 채워진 블록 문자가 셀 크기에 맞춘 직사각형입니다. 인접한 블록의 경계를 맞춰서, 글꼴 문자 가장자리로 인한 틈이나 색이 칠해진 줄무늬를 방지합니다. 이 설정은 뷰마다 유지되므로, 동일한 모델을 서로 다른 방식으로 표시할 수 있습니다.

폰트의 글리프를 사용할 경우, 뷰의 생성 설정을 변경하십시오.

```c
boxrig_ui_view_config config = boxrig_ui_view_config_default();
config.block_glyph_mode = BOXRIG_UI_BLOCK_GLYPH_FONT;
```

이미 생성된 `view`에서는 다음 API를 사용하여 직사각형 렌더링으로 전환할 수 있습니다. 설정이 변경되면 터미널로부터 추가 입력이 없더라도 재렌더링을 요청합니다.

```c
boxrig_ui_status status = boxrig_ui_view_set_block_glyph_mode(
    view, BOXRIG_UI_BLOCK_GLYPH_RECTANGLES);
```

`status`가 `BOXRIG_UI_OK`이면 설정은 성공입니다. 현재 설정은 `boxrig_ui_view_get_block_glyph_mode(view)`로 가져올 수 있습니다. 기본값은 `BOXRIG_UI_BLOCK_GLYPH_RECTANGLES`입니다.

직사각형 렌더링의 대상은 [Unicode Block Elements](https://www.unicode.org/charts/PDF/U2580.pdf)의 U+2580부터 U+2590과 U+2594부터 U+259F까지의 29개 문자입니다. 그리드 처리된 `░`·`▒`·`▓`, 결합 문자 등을 포함하는 블록, 선 문자, IME 입력 중인 문자에는 글꼴을 사용합니다. 렌더링 방식을 바꿔도 터미널에 유지된 문자나 문자 폭, 복사할 내용은 변하지 않습니다. 2열 폭의 블록은 2열 분의 직사각형이 되며, 색상, 선택, 커서, 깜박임은 일반 문자와 동일한 설정을 따릅니다.
API의 자세한 내용은 [view.h](../../include/boxrig/ui/view.h)를 참조하십시오.

## OpenGL의 렌더링 대상을 준비하기

[OpenGL의 공개 API](../../include/boxrig/render/opengl.h)는 OpenGL 3.3 core 또는 OpenGL ES 3.0을 대상으로 합니다. 앱은 current인 context, 함수 해결 콜백, context와 스레드의 식별 정보를 전달합니다. 라이브러리는 context를 생성하거나, 멋대로 current로 전환하지 않습니다.

렌더링 대상으로는 RGBA8, sRGB8 alpha8, 불투명한 RGB8을 사용할 수 있습니다. alpha 해석, 물리 픽셀 크기, 단조 증가하는 세대를 명시합니다. RGB8에는 alpha 채널이 없으므로 `BOXRIG_GL_ALPHA_OPAQUE`을 지정하십시오. RGB8은 alpha가 없음을 검증할 수 있는, 이름이 0이 아닌 프레임 버퍼에서 사용할 수 있습니다. 현재 렌더링 대상의 계약은 멀티 샘플을 받아들이지 않습니다.
자세한 조건은 [runtime.h](../../include/boxrig/render/runtime.h)에 있습니다.

먼저 [실행 가능한 FBO의 예](../../examples/opengl_renderer/main.c)를 사용하면, context 생성부터 픽셀 확인까지 추적할 수 있습니다. SDK는 `make install-render-ogl PREFIX=...`이며, pkg-config 이름은 `boxrig-render-ogl`입니다.

## 렌더링 완료 및 재렌더링

다음은 터미널을 애플리케이션의 FBO에 렌더링하고, 그 렌더링 결과를 수신하는 함수입니다. 렌더러와 이에 대응하는 lifecycle, 배치 및 동기화가 완료된 UI 뷰를 준비한 후에 호출합니다. 창에의 표시는 포함하지 않으며, FBO의 픽셀을 채택한 시점에서 완료로 간주하는 발췌입니다.

```c
#include <boxrig/ui/renderer_lifecycle.h>

boxrig_renderer_status draw_frame(boxrig_renderer_lifecycle *lifecycle,
    boxrig_ui_view *view, uint64_t target_generation)
{
    boxrig_renderer_frame_token token;
    boxrig_renderer_status status = boxrig_renderer_lifecycle_prepare_frame(
        lifecycle, view, NULL, target_generation, &token);
    if (status != BOXRIG_RENDERER_OK) return status;

    /* Accept the off-screen result without presenting a window. */
    return boxrig_renderer_lifecycle_accept_frame(lifecycle, &token);
}
```

윈도우에 표시하는 애플리케이션에서는 prepare 이후에 표시 처리의 성공 여부를 판단하고, 성공 시 accept를, 취소할 경우 abort를 호출합니다. accept할 때까지 재렌더링이 필요한 범위는 유지됩니다. prepare부터 accept 또는 abort까지 뷰와 렌더링 리소스를 유지하십시오.

렌더러 단독으로는 swap, 픽셀 읽어오기, 완료까지의 블로킹 대기를 수행하지 않습니다. 표시와 대기를 컴포넌트에 맡기는 구성에서는 해당 컴포넌트의 activity나 이벤트 계약을 따릅니다.

## 렌더링 대상의 재생성

크기가 변경된 경우에는 새로운 렌더링 대상을 준비하여 새로운 세대와 함께 전달하십시오. 이전 세대의 프레임을 새로운 렌더링 대상으로 수락하지 마십시오. 변경에 실패했을 때의 상태는 반환값과 진단을 통해 확인하십시오.

컨텍스트 자체가 손실된 경우에는 오래된 식별 정보를 사용해 렌더링을 계속하지 않고, 리소스와 라이프사이클을 재구성합니다. 모델과 터미널은 렌더링 대상과는 별도로 보유할 수 있으므로, 통신 내용을 잃지 않고 표시 부분을 다시 만들 수 있습니다.

## Direct3D 11 및 독자 구현 안내

[Direct3D 11 컴포넌트](./d3d11-component.md)는 윈도우 표시까지를, [Direct3D 11 렌더러](./d3d11-renderer.md)는 애플리케이션이 소유한 렌더링 대상으로의 출력을 처리합니다.

독자적인 렌더링 방식을 구현하는 경우, [뷰](../../include/boxrig/ui/view.h)와 [lifecycle](../../include/boxrig/ui/renderer_lifecycle.h)의 공개 계약을 확인하십시오. 터미널 상태를 읽는 것뿐만 아니라, 재렌더링 범위, 문자 배치, 선택 및 IME의 중첩 렌더링, 프레임 수신을 처리해야 합니다.

[문서 목차](./index.md)
