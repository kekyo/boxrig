# 앱이 소유한 Direct3D 11 렌더링 대상으로 출력하기

[English](../en/d3d11-renderer.md) · [العربية](../ar/d3d11-renderer.md) · [Español](../es/d3d11-renderer.md) · [Français](../fr/d3d11-renderer.md) · [हिन्दी](../hi/d3d11-renderer.md) · [日本語](../ja/d3d11-renderer.md) · 한국어 · [Português](../pt/d3d11-renderer.md) · [Русский](../ru/d3d11-renderer.md) · [简体中文](../zh-CN/d3d11-renderer.md)

boxrig UI에서 배치한 문자나 이미지를 애플리케이션이 소유한 Direct3D 11 texture에 렌더링할 수 있습니다. 다른 렌더링과 터미널을 합성할 경우나 화면 밖에서 터미널 이미지를 만들 경우에 사용합니다. [전체 예](../../examples/win32/d3d11_renderer.c)에서는 렌더링한 픽셀을 다시 읽어와 `boxrig-d3d11.ppm`에 저장할 수 있습니다.

디바이스와 텍스처, 화면에 표시할 때의 스왑체인과 Present는 애플리케이션이 관리합니다. 터미널의 내용은 boxrig core가, 문자의 배치와 렌더링은 boxrig UI와 이 렌더러가 담당합니다.

## 컴포넌트와의 사용 구분

부모 창에 배치하여 입력도 받고 싶은 경우에는 [Direct3D 11 컴포넌트](./d3d11-component.md)를 사용하십시오. 렌더러 단독으로는 뷰 생성, 레이아웃, 입력, 모델 동기화를 앱 측에서 연결합니다.

SDK는 `make install-render-d3d11-amd64 PREFIX=...` 또는 i686용 타겟으로 생성합니다. pkg-config 이름은 `boxrig-render-d3d11`입니다. 설치 대상인 `share/boxrig/examples/win32/d3d11_renderer.c`가 전체 예시입니다.

## 디바이스와 렌더링 대상을 전달합니다

설정의 `device`와 `target`을 채워 `boxrig_d3d11_renderer_create()`에 전달합니다. device는 BGRA 상호 운용이 가능해야 하며, 렌더링 대상은 동일한 device의 resource여야 합니다. [Direct2D의 surface 조건](https://learn.microsoft.com/en-us/windows/win32/api/d2d1_1/nf-d2d1_1-id2d1devicecontext-createbitmapfromdxgisurface%28idxgisurface_constd2d1_bitmap_properties1_id2d1bitmap1%29)도 참조하십시오.

| 항목 | 허용되는 지정 |
| --- | --- |
| 리소스 | `texture` 또는 `surface` 중 하나 |
| 구성 | 단일 mip, 단일 array, 샘플 수 1, 렌더링 대상으로 사용할 수 있는 일반 리소스 |
| 색 형식 | `B8G8R8A8_UNORM` 또는 `B8G8R8A8_UNORM_SRGB` |
| alpha | `PREMULTIPLIED` 또는 `IGNORE` |
| 크기 및 DPI | 리소스와 일치하는 물리 픽셀 크기, 양수 DPI |
| 세대 | device와 target 각각에 대해 비영인 세대 |

CPU 리드백용 리소스나 다른 디바이스의 서피스를 그대로 렌더링 대상으로 할 수는 없습니다. 리드백은 앱이 다른 리소스를 사용하여 수행합니다.

## 프레임을 렌더링하여 확정하기

다음은 설정된 texture에 터미널을 그리고, 애플리케이션이 해당 픽셀을 채택하도록 하는 함수입니다. 생성된 렌더러와 배치 및 동기화가 완료된 UI 뷰를 전달합니다. device와 texture의 생성, 그리고 창에의 표시를 포함하지 않는 발췌입니다.

```c
#include <boxrig/render/d3d11.h>

boxrig_renderer_status render_terminal(boxrig_d3d11_renderer *renderer,
    boxrig_ui_view *view, uint64_t device_generation,
    uint64_t target_generation)
{
    boxrig_renderer_frame_token token;
    boxrig_renderer_status status = boxrig_d3d11_renderer_prepare_frame(
        renderer, view, NULL, device_generation, target_generation, &token);
    if (status != BOXRIG_RENDERER_OK) return status;

    /* Keep this target's pixels as the completed frame. */
    return boxrig_d3d11_renderer_accept_frame(renderer, &token);
}
```

prepare가 성공한 시점에서는, 재렌더링이 필요한 범위는 아직 유지되어 있습니다. 결과를 채택하지 않을 경우 accept 대신 abort를 호출합니다. 중복된 accept나 이전 세대의 토큰은 받아들이지 않습니다. 렌더링부터 완료까지, 앱은 동일한 렌더링 대상에 대한 다른 접근을 배제하십시오.

기본적으로는 생성 스레드에서만 호출합니다. 여러 스레드용 설정에서도 동시 호출은 할 수 없습니다. COM 참조는 렌더러가 보유하지만, 앱의 device 및 렌더링 대상에 대한 최종 참조를 해제하기 전에 렌더러를 파기합니다.

## 폰트와 이미지 처리

폰트 선택과 문자 배치에는 공통의 DirectWrite 구현을 사용합니다. 파일이나 메모리의 폰트를 등록한 후, resource ID를 폰트 지정에 전달할 수 있습니다. 파일은 렌더러의 수명 동안 사용 가능한 상태를 유지하며, 메모리 등록에서는 입력 데이터가 복사됩니다.

DPI는 렌더링 대상과 문자 렌더링 설정을 일치시킵니다. 투명도 영역에서는 ClearType이 아니라 grayscale 등 실제로 사용 가능한 방식을 선택합니다. COLR/CPAL 레이어를 사용하는 컬러 문자는 DirectWrite 2의 가능 여부와 방침에 따라 달라지며, `color_layers`에서 확인할 수 있습니다. SVG나 bitmap 형식의 컬러 문자도 동일한 기능을 갖는다고 처리하지는 않습니다.

이미지의 개수 및 바이트 수, 셀 수에는 상한이 있습니다. 단일 이미지가 상한을 초과하는 경우 프레임이 실패하고, 재렌더링 요청이 남습니다. `get_statistics()`와 `get_diagnostic()`에서 사용량, 재렌더링량, 유효한 용량을 확인할 수 있습니다.

## 렌더링 대상 변경 및 디바이스 손실

크기 변경 시에는 새로운 resource와 증가한 target 세대를 `set_target()`에 전달합니다. 일반 변경이 실패한 경우에는 이전의 렌더링 대상을 유지합니다. 처리 중인 프레임이 있는 동안에는 변경할 수 없습니다. 동일한 렌더러의 렌더링 대상 변경 시에는 DPI를 유지하며, DPI가 변경되는 경우에는 다시 설정하여 생성합니다.

진단의 loss가 TARGET이면, 새로운 렌더링 대상을 준비합니다. DEVICE이면, 앱이 device와 렌더러를 다시 생성합니다. 렌더러 자체가 앱의 device를 리셋하는 일은 없습니다. 원래의 HRESULT와 `device_reason`을 진단으로 보존할 수 있습니다.

## 실행 예시 및 조건

[전체 예](../../examples/win32/d3d11_renderer.c)는 렌더링 대상의 픽셀을 다시 읽어와 `boxrig-d3d11.ppm`에 저장합니다. `--check`에서는 파일 저장을 생략하고, 픽셀과 프레임의 수신을 검증합니다. 이 예는 직접 device를 만들기 때문에, SDK의 링크 지정에 `-ld3d11`을 추가합니다.

OS와 검증 환경의 구분은 [컴포넌트의 환경 조건](./d3d11-component.md#사용-가능한-환경-및-sdk)과 동일합니다. 필요한 Direct2D 인터페이스를 생성할 수 없는 경우, 생성은 HRESULT를 반환하여 실패하며, 출력은 NULL이 됩니다.

[공개 헤더](../../include/boxrig/render/d3d11.h), [렌더링 방식](./renderers.md), [문서 목차](./index.md)
