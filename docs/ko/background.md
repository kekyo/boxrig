# 배경의 색상·이미지·투명도를 설정합니다

[English](../en/background.md) · [العربية](../ar/background.md) · [Español](../es/background.md) · [Français](../fr/background.md) · [हिन्दी](../hi/background.md) · [日本語](../ja/background.md) · 한국어 · [Português](../pt/background.md) · [Русский](../ru/background.md) · [简体中文](../zh-CN/background.md)

boxrig UI에서는 터미널 뒤에 색상이나 이미지를 배치하고, 해당 환경에서는 데스크톱의 투명도를 조절할 수 있습니다. 예를 들어, 문자는 불투명한 상태로 남기고 배경만 반투명하게 하는 표시를 만들 수 있습니다. OS에 슬라이드 글래스 효과를 요청하는 설정도 있습니다.

| 표시하고자 하는 내용 | 사용할 설정 |
| --- | --- |
| 터미널 뒤에 배치하는 단색 | 뷰의 배경색 |
| 스크롤 시 이동하지 않는 배경 이미지 | 뷰의 배경 이미지 |
| 표시된 문자 셀의 배경만 불투명하게 함 | 뷰의 셀 배경 모드 |
| 뒤에 있는 창 또는 데스크톱 | 컴포넌트의 투명도 설정 및 상위 창 준비 |
| 흐린 데스크톱 | 지원 OS의 배경 효과 |

## 배경색을 설정합니다

다음은 생성된 UI 뷰에 반투명한 빨강을 설정하는 함수입니다. 터미널 측 배경을 투명도로 처리하는 구성에서 호출하고 일반적인 프레임 처리를 진행하면, 문자 뒤에 빨강이 겹쳐집니다. 뷰 생성은 [UI용 단계별 가이드](./step-by-step/step-by-step-ui.md), 투명도 조건은 [터미널 배경의 투명도](#터미널-배경의-투명도)를 참조하십시오.

```c
#include <boxrig/ui.h>

boxrig_ui_status set_red_background(boxrig_ui_view *view)
{
    return boxrig_ui_view_set_background_color(
        view, (boxrig_ui_rgba){255, 0, 0, 128});
}
```

이 색상은 터미널 아래에 배치됩니다. 터미널 측 배경도 투명도로 처리되는 구성이므로, 렌더링 후의 차이를 확인하십시오. alpha를 0으로 하면 추가한 단색을 보이지 않게 할 수 있습니다. 문자 색상이나 터미널 팔레트 변경이 아니므로, [색 보정](./color-filters.md)과는 별도로 설정합니다.

## 배경의 겹침 방식

앞쪽부터 터미널의 문자와 이미지, 추가한 단색, 배경 이미지, 뒤쪽의 창 및 데스크톱 순으로 겹칩니다. 각 레이어는 source-over로 합성합니다. 터미널 배경이 불투명한 위치에서는 그 뒤쪽의 색이나 이미지는 보이지 않습니다.

색상은 알파를 곱하지 않은 8비트 sRGB로 지정합니다. 터미널 팔레트, 추가한 단색, 배경 이미지, OS 효과는 서로의 설정을 대체하지 않습니다.

## 배경 이미지 전달

`boxrig_ui_background_image`에 RGBA8 픽셀, 너비, 높이, 스트라이드, 사용 가능한 바이트 수, 전체 불투명도, 배치 방법을 설정한 후 `set_background_image()`에 전달합니다. 성공하면 픽셀이 복사되므로 이후에는 원본 버퍼를 해제할 수 있습니다. 실패하면 이전 이미지를 유지합니다.

| fit | 결과 |
| --- | --- |
| `COVER` | 약간의 비율을 유지하면서 영역 전체를 채우고, 여분의 부분을 중앙에서 잘라냄 |
| `CONTAIN` | 약간의 비율을 유지하면서 전체를 중앙에 맞추고, 여백을 투명하게 함 |
| `STRETCH` | 너비와 높이를 각각 표시 영역에 맞춤 |

상수의 접두사는 `BOXRIG_UI_BACKGROUND_`입니다. 전체 불투명도와 픽셀의 알파는 한 번만 곱해집니다. `NULL`을 전달하면 해제할 수 있습니다. 이미지는 뷰에 고정되며, 터미널의 스크롤이나 Kitty 이미지의 지우기로 인해 이동하거나 지워지지 않습니다.

유지량의 기본 상한은 64 MiB이며, 설정 가능한 최대값은 256 MiB, 각 변은 최대 16384픽셀입니다. 렌더러의 용량 조건도 충족해야 합니다. 파일 디코딩은 앱 측에서 수행하며, 타일 배치나 가산·곱셈 합성은 현재 API에는 없습니다.

## 터미널 배경의 투명도

각 컴포넌트의 transparency 설정에서 배경의 투명도와 요구되는 범위를 지정합니다. 표시면의 alpha와 최상위 레벨에서 데스크톱으로의 투명도는 별개의 기능입니다. 필수로 지정할지, 사용 가능한 경우에만 사용할지도 선택할 수 있습니다.

요청된 값만으로 성공으로 판단하지 말고, `get_transparency()` 등을 통해 유효한 범위와 불투명도를 확인하십시오. 상위 창의 준비는 상위 창의 소유자가 수행합니다. 특히 Win32 상위 창의 구성은 [Win32 가이드](./platforms/win32.md#투명도와-상위-창의-조건)를 참조하십시오.

## 명시된 셀 배경만 불투명하게 만든다

기본적으로 모든 문자 셀의 배경에는 터미널 배경의 불투명도가 사용됩니다. 이스케이프 시퀀스로 지정된 배경색만 불투명하게 하려면, 뷰에 다음 모드를 설정하십시오. `view`는 생성된 UI 뷰입니다.

```c
boxrig_ui_status status = boxrig_ui_view_set_cell_background_mode(
    view, BOXRIG_UI_CELL_BACKGROUND_OPAQUE_EXPLICIT);
```

이 모드에서는 16색·256색·RGB로 지정된 셀 배경을 alpha 255로 렌더링합니다. 기본 배경과 RGB가 같은 경우에도 구별하기 위해, 빈 공간이나 문자를 지운 후의 셀도 대상입니다. 일반 기본 배경, SGR 49 또는 리셋으로 되돌린 배경, OSC 11로 색상을 변경한 기본 배경은 기존의 투명도 설정을 따릅니다.

반전 표시에서는 반전 후 배경으로 옮겨간 색의 출처에 따라 판단합니다. 기본 전경색도 반전으로 배경이 되면 불투명하게 합니다. 주석으로 배경을 덮어쓴 경우에는 해당 지정 색의 출처를 사용합니다. RGB 보정만으로는 출처가 바뀌지 않습니다. 선택, 커서, IME, 이미지는 각각의 불투명도를 유지합니다.

설정 범위는 개별 뷰입니다. 실행 중에 전환하면 기존 셀이나 스크롤 기록을 재렌더링하며, alternate screen에서도 동일한 규칙을 사용합니다. 원래의 투명 동작으로 되돌리려면 `BOXRIG_UI_CELL_BACKGROUND_TRANSPARENT`을 설정합니다. 현재 모드는 `boxrig_ui_view_get_cell_background_mode()`로 가져올 수 있습니다. 터미널의 논리 색상이나 문자는 변경하지 않으므로, 전환 시 터미널로 다시 출력할 필요는 없습니다.


## OS의 슬라이드 글래스 효과를 요구함

최상위 소유자가 환경별 background effect provider를 만듭니다. 여러 터미널이 동일한 최상위를 사용하는 경우, 호스트가 영역을 통합합니다. 이는 터미널의 문자나 Kitty 이미지 자체에 흐림 처리를 적용하는 설정이 아닙니다.

| 요구사항 | 결과 |
| --- | --- |
| `NONE` | 호스트의 요청을 해제합니다 |
| `PREFER` | 지원되면 요청하고, 지원되지 않아도 일반적인 투명도를 계속합니다 |
| `REQUIRE` | 지원되지 않으면 `UNAVAILABLE`. Wayland 탐색 중에는 `BUSY`. 실패 시 이전 요청을 유지합니다 |

`get_state()`의 `accepted`는 OS나 프로토콜이 요청을 수락했음을 나타냅니다. 실제 픽셀이 흐려졌다는 증명은 아닙니다. Wayland에서는 설정 후에 소유자의 surface commit도 필요합니다.

## 미지원 시 동작 및 배포 조건

| 환경 | 연결 조건 |
| --- | --- |
| Win32 | Windows 11 빌드 22621 이후의 [system backdrop](https://learn.microsoft.com/en-us/windows/win32/api/dwmapi/ne-dwmapi-dwm_systembackdrop_type) |
| X11 | 컴포지터가 작동하고, 루트 창에서 KDE 방식의 흐림 기능을 노출하고 있어야 함. [KDE의 구현](https://github.com/KDE/kwindowsystem/blob/master/src/platforms/xcb/kwindoweffects.cpp)과 동일한 `_KDE_NET_WM_BLUR_BEHIND_REGION` 속성을 사용 |
| Wayland | [ext-background-effect-v1](https://gitlab.freedesktop.org/wayland/wayland-protocols/-/blob/1.50/staging/ext-background-effect/ext-background-effect-v1.xml)의 흐림 기능 |
| GTK 3 | 임의의 adapter에서 X11 또는 Wayland의 provider로 연결 |
| GTK 4/Wayland | 유효한 경로에는 4.18 이후의 [커밋 요청 API](https://docs.gtk.org/gdk4-wayland/method.WaylandSurface.force_next_commit.html)가 필요 |
| GTK 4/X11 | 현재는 제공되지 않음. [XID 획득 API의 비권장화](https://docs.gtk.org/gdk4-x11/method.X11Surface.get_xid.html)를 이유로 표준 연결을 채택하지 않고 있음 |

임의 SDK의 대상은 `install-background-wayland`, `install-background-gtk3`, `install-background-gtk4`입니다. GTK의 일반 위젯에 대해서는 이 종속성을 필수로 하고 있지 않습니다. GTK 4.14–4.16에서 빌드한 adapter는 이용 불가를 보고하는 구성입니다.

네이티브 X11 영역은 device pixel이며, Wayland와 GTK adapter에서는 논리 좌표입니다. 영역 수 0의 의미도 네이티브 X11에서는 전체, GTK와 Wayland에서는 빈 영역이라는 점에서 다릅니다. provider는 UI 스레드에서 사용하며, 빌린 네이티브 리소스를 해제하기 전에 provider를 해제하십시오.

[배경 API](../../include/boxrig/ui/view.h), [배경 효과의 상태](../../include/boxrig/ui/background_effect.h), [데모 설정](./boxrig_term.md), [문서 목차](./index.md)
