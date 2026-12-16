# 폰트와 화면 배치를 설정합니다

[English](../en/fonts-and-layout.md) · [العربية](../ar/fonts-and-layout.md) · [Español](../es/fonts-and-layout.md) · [Français](../fr/fonts-and-layout.md) · [हिन्दी](../hi/fonts-and-layout.md) · [日本語](../ja/fonts-and-layout.md) · 한국어 · [Português](../pt/fonts-and-layout.md) · [Русский](../ru/fonts-and-layout.md) · [简体中文](../zh-CN/fonts-and-layout.md)

boxrig UI에서는 터미널에 사용할 글꼴과 문자 크기를 변경할 수 있으며, 대체 글꼴이나 컬러 글꼴도 지정할 수 있습니다. 문자를 키우면 같은 창에 들어맞는 행과 열 수도 달라지므로, 실제 셀 크기를 가져와 레이아웃에 반영합니다. 문자 내용과 열 너비는 boxrig core가 유지하고, 글꼴 선택과 화면상 배치는 UI가 담당합니다.

## 폰트와 문자 크기 지정

다음은 생성된 X11 컴포넌트의 글꼴을 16 DIP 모노스페이스로 변경하는 함수입니다. 컴포넌트 배치와 프레임 처리를 계속하면 새로운 크기로 문자를 표시할 수 있습니다. 공통의 `boxrig_font_specification`에서 family, 문자 크기, 굵기, 글리프, 줄 간격, 대체 글꼴 등을 지정합니다.

```c
#include <boxrig/x11.h>

boxrig_ui_status set_terminal_font(boxrig_x11_terminal_component *component)
{
    const boxrig_font_family family = {
        .name = "monospace", .name_length = 9,
        .resource_id = BOXRIG_FONT_RESOURCE_NONE
    };
    boxrig_font_specification font = boxrig_font_specification_default();
    font.families = &family;
    font.family_count = 1;
    font.size_dip = 16.0f;
    return boxrig_x11_terminal_component_set_font_specification(component, &font);
}
```

DIP는 1/96인치를 기준으로 하는 단위입니다. 설정은 성공 시 복사되며, 실패 시 이전 설정과 유효한 크기를 유지합니다. GTK, Wayland, Win32에도 대응하는 setter가 있습니다. 화면상의 문자가 바뀌는 것은 일반적인 배치와 프레임 처리가 완료된 후입니다.

## 유니코드 및 대체 글꼴

기본 Unicode 셀에서는 core가 Unicode 18.0.0을 기반으로 문자의 묶음과 열 너비를 유지하고, UI가 사용 가능한 글꼴 중에서 글리프를 선택합니다. UTF-8를 사용하는 연결에서는 다국어 본문을 표준 디코더로 처리할 수 있습니다. 통신 상대가 다른 문자 인코딩을 사용할 때는 연결에 맞춰 변환기를 등록하십시오.[문자 인코딩 변환기 사용법](./encoding-hooks.md)

「①」와 같이, Unicode로 1열과 2열 어느 쪽으로도 처리할 수 있는 문자를 모호 폭 문자라고 합니다. 터미널 생성 시 `boxrig_terminal_config.ambiguous_width`로 폭을 선택하며, 기본값은 `BOXRIG_AMBIGUOUS_WIDTH_NARROW`인 1열입니다. 2열로 고정할 경우에는 `BOXRIG_AMBIGUOUS_WIDTH_WIDE`, 폰트에 의존하는 경우에는 `BOXRIG_AMBIGUOUS_WIDTH_FONT`를 지정하십시오.
폰트 의존 방식에서는 실제로 사용하는 폰트의 행간 폭으로 열 수를 결정합니다. 행간 폭은 다음 문자로 이동하는 거리이며, 대체 폰트와 굵은 글씨·기울임꼴도 측정에 반영합니다. 이 폭은 렌더링, 커서, 줄 바꿈, 선택에 공통적으로 사용됩니다. 연결 대상 앱이 예상하는 폭과 맞춰 지정합니다. 분류 근거는 [Unicode의 East Asian Width](https://www.unicode.org/reports/tr11/tr11-46.html)와 [문자 데이터](https://www.unicode.org/Public/18.0.0/ucd/EastAsianWidth.txt)를 참조하십시오.

1열/2열 지정 시에는 글리프를 할당된 열 폭에 맞춰 표시합니다. 글꼴을 변경해도 본문을 저장하는 열 수는 변경되지 않습니다.

폰트 의존 방식에서는 행간 간격을 셀 너비로 나눈 뒤, 정수로 올림한 열 수를 사용합니다. 예를 들어 2.1셀 분이라면 3열을 확보하고, 원래 너비의 글리프를 중앙에 배치합니다. 좌우 여백은 각각 0.45셀 분이며, 복사할 본문에는 공백을 추가하지 않습니다. 일반 영숫자, 전각 문자, 이모지의 열 수는 이 설정에서 변경되지 않습니다.

GTK, X11, Wayland, Win32 터미널 컴포넌트는 입력을 받기 전에 글꼴 측정을 연결합니다. 글꼴에 의존하는 터미널에서 글꼴이나 배율을 변경하면, 스크롤 기록을 포함한 본문을 다시 측정하여 재배치합니다. 터미널의 연결은 유지합니다. X11, Win32, OpenGL 렌더러를 단독으로 사용하는 경우, `boxrig_*_renderer_bind_view()`를 입력 전과 글꼴 변경 후에 호출합니다. 렌더러의 공통 라이프사이클에서 프레임을 준비하는 경우에도 측정이 연결됩니다. 코어만 사용하는 경우 `boxrig_terminal_set_font_width_resolver()`에 동기 콜백을 등록하십시오. 콜백은 보내기 너비와 셀 너비의 비율을 반환합니다.

계측기가 없거나 유효한 계측값을 얻을 수 없는 경우에는 1열이 됩니다. 계측기를 제거해도 기존 본문과 열 수는 유지합니다. 1자는 최대 255열이며, 초과하는 계측값은 `LIMIT_EXCEEDED`이 됩니다. 화면 폭보다 넓은 문자는 일시적으로 1열로 유지하고, 다시 충분한 폭으로 넓혔을 때 다시 계측합니다. 폰트로부터 연결 대상 앱의 예상 열 수를 알 수 없으므로, 필요에 따라 1열/2열 지정을 사용하십시오.

대체 후보는 시스템 전체, 등록된 리소스만, 지정된 family만으로 제한할 수 있습니다. 글꼴 파일 및 메모리 등록 API를 사용하면 앱이 포함하는 글꼴을 지정할 수 있습니다. 파일의 수명과 메모리 복사 조건은 각 등록 API에서 확인하십시오. 글꼴 자체의 재배포 조건도 해당 글꼴의 라이선스를 따릅니다.

## TUI의 문자 폭 및 셀 순서에 맞추기

TUI는 터미널의 행과 열을 지정하여 테두리나 문자를 배치하는 애플리케이션입니다. 렌더링 위치를 일치시키려면 TUI와 터미널에서 문자 폭과 정렬 순서를 맞춥니다. 라이브러리와 부속 터미널 `boxrig_term`은 다음 두 가지 설정을 기본으로 사용합니다.

이모지 표시를 지정하는 VS16(U+FE0F)를 수신하더라도 원래 문자 폭을 늘리지 않습니다. 터미널 생성 시의 `boxrig_terminal_config.emoji_variation_width` 기본값은 `BOXRIG_EMOJI_VARIATION_WIDTH_PRESERVE`입니다. 예를 들어 하트와 VS16의 조합은 1열 그대로 유지되어, 표시용으로 할당된 영역의 오른쪽을 덮어쓰는 것을 방지합니다. 원래 폭이 넓은 이모지, 국기, 키캡의 열 폭은 변하지 않습니다. 폭 측정, 분할 수신, 줄바꿈, 리사이즈에도 동일한 방침을 사용합니다.

화면상의 문자는 터미널이 보유한 셀의 배열 순서대로 표시합니다. 컴포넌트 및 GTK 위젯의 기본값은 `BOXRIG_TEXT_DIRECTION_LOGICAL`입니다. 아랍 문자 등의 글리프를 정렬하는 처리는 계속 사용하며, 클릭 위치 및 선택 영역도 셀 순서에 맞춰 대응합니다.

기존 동작도 API로 선택할 수 있습니다. VS16에서 2열로 확장하는 설정은 `BOXRIG_EMOJI_VARIATION_WIDTH_WIDE`이며, 양방향 문자 정렬을 수행하는 설정은 `BOXRIG_TEXT_DIRECTION_AUTO`입니다. `FORCE_LTR`와 `FORCE_RTL`은 단락의 기준 방향을 지정하며, 단락 내 정렬은 수행합니다.

## 복잡한 문자와 컬러 폰트

Linux에서는 Pango 계열, Windows에서는 DirectWrite 계열로 문자를 배치합니다. 결합 문자, 양방향 문자, 합자는 저장하는 논리 위치와 화면상의 위치가 일치한다고는 할 수 없습니다. 복사나 선택에는 문자 배치의 대응 관계를 사용합니다.

OpenType 기능이나 가변 글꼴의 축을 지정할 수 있지만, 사용 가능한 기능은 렌더링 계열과 글꼴에 따라 달라집니다. 컬러 문자 허용은 `boxrig_font_rendering_policy.color_glyphs`로 지정합니다. 허용했다고 해서 모든 컬러 글꼴 형식을 표시할 수 있는 것은 아닙니다. 실제 능력과 부족 문자에 대한 진단을 확인하십시오.

Cairo의 선 렌더링은 `boxrig_font_rendering_policy.box_drawing`으로 선택할 수 있습니다. 기본값인 `BOXRIG_BOX_DRAWING_CONSERVATIVE`은 작업용 이미지를 재사용하여 기존 방식과 동일한 픽셀을 그립니다. 개별 임시 이미지를 사용하려면 `BOXRIG_BOX_DRAWING_LEGACY`를 지정합니다. `BOXRIG_BOX_DRAWING_BULK`은 윤곽이 겹치지 않는 불투명 선을 한꺼번에 그리기 위한 것이므로, 윤곽 픽셀이 변경될 수 있습니다.
GTK3, GTK4, Wayland에서는 대상 출력의 `get_font_rendering_policy()`에서 설정을 가져와 `box_drawing`을 변경한 뒤 `set_font_rendering_policy()`에 전달합니다. 표시 중인 선에도 반영됩니다.

## 행과 열 수 및 표시 크기

터미널의 행과 열 수와 창의 픽셀 크기를 각각 결정합니다. 컴포넌트의 `get_effective_metrics()`에서 셀 크기를 가져오고, 실제로 할당된 영역을 `allocate()`에 전달합니다. 반환된 레이아웃과 변경 요청에 따라 core와PTY를 크기 조정합니다.

폰트 변경에 실패한 경우, 이전 유효 크기로 표시를 계속합니다. 요청 시의 폰트 크기로부터 독자적으로 추측한 크기를 성공한 값으로 터미널에 반영하지 마십시오.

## DPI·배율·줌

DPI는 출력 해상도이며, 배율은 UI나 컴포지터에 의한 추가 확대율입니다. 공통의 렌더링 설정은 둘을 구분하여 유지합니다. Wayland에서는 배치가 surface의 논리 좌표가 되고, 렌더링 대상은 물리 픽셀이 됩니다.

컴포넌트의 visual zoom은 입력 위치, IME, 레이아웃과 함께 변경을 진행합니다. 원하는 변경이 수락된 후에도 부모의 크기 요청이나 새로운 프레임이 미완료일 수 있습니다. 일반적인 프레임 처리를 계속하고, 크기 요청에 완료를 반환하십시오.

## 여러 뷰 및 크기 변경

동일한 모델에 여러 뷰를 연결할 수 있습니다. 다만 터미널의 행과 열 수와 공통된 문자 크기는 일치해야 하며, 레이아웃을 결정하는 요소는 하나뿐입니다. 표시 전용 연결에서는 충돌하는 크기를 확정할 수 없습니다.

설정이 충돌하는 경우 `UNAVAILABLE`와 같은 결과를 확인하고, 모델을 분리하거나 동일한 유효 크기를 사용하는 구성을 선택하십시오. 부모, 모델, 뷰의 책임에 대해서는 [기본 개념](./architecture.md)과 [환경별 가이드](./index.md#애플리케이션과-통합하기)를 참조하십시오.

[폰트 및 문자 배치 API](../../include/boxrig/ui/text_layout.h), [문서 목차](./index.md)

GTK3에서는 네 변의 패딩을 `boxrig_gtk3_terminal_widget_set_grid_padding`로 지정할 수 있습니다. 단위는 논리 픽셀이며 기본값은 0입니다. 포함된 GTK3 터미널에서는 환경 변수 `BOXRIG_GRID_PADDING`로 지정할 수 있습니다. 여백에는 터미널의 배경이 표시됩니다. 셀의 클릭 위치는 여백을 제외한 첫 번째 셀을 기준으로 합니다.

기본 `BOXRIG_UI_GRID_AUTO`에서는 줄바꿈을 포함한 모든 행이 들어갈 동안은 위쪽으로 정렬됩니다. 출력이 더 이상 들어가지 않게 되면 마지막 행을 하단에 맞추고, 상단에 남은 높이에 맞춰 바로 앞의 스크롤 기록 행의 하부를 표시합니다. 터미널 내 애플리케이션에 알리는 행 수에는 행 전체가 들어가는 것만 집계합니다. 네 변의 패딩은 두 배치 모두 유지됩니다.

GTK3에서 항상 위쪽으로 정렬하려면 `boxrig_gtk3_terminal_widget_set_grid_alignment`에 `BOXRIG_UI_GRID_TOP`을 전달하십시오. 1행을 채우지 못하는 높이는 하단 여백이 됩니다. 가로 방향은 항상 왼쪽 끝에 정렬되며, 오른쪽 끝까지는 열 전체가 들어갈 수 있는 위치까지 렌더링합니다.

일반 창에서 테두리를 셀 단위로 드래그할 수 있도록 하려면, `boxrig_gtk3_terminal_widget_set_geometry_hints`에 창과 활성 터미널을 전달합니다. 최대화나 타일 배치에서는 창 관리자가 할당한 크기를 사용합니다.
