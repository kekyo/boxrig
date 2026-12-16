# 커서와 선택 영역의 모양을 변경하기

[English](../en/decorations.md) · [العربية](../ar/decorations.md) · [Español](../es/decorations.md) · [Français](../fr/decorations.md) · [हिन्दी](../hi/decorations.md) · [日本語](../ja/decorations.md) · 한국어 · [Português](../pt/decorations.md) · [Русский](../ru/decorations.md) · [简体中文](../zh-CN/decorations.md)

boxrig UI에서는 커서를 가는 세로 막대로 바꾸거나, 선택 영역을 색으로 칠할 수 있습니다. 형태와 색상은 뷰마다 지정할 수 있으므로, 같은 터미널을 서로 다른 모습으로 표시할 수도 있습니다. boxrig core가 보유하는 문자 속성이나, 복사할 범위 그 자체는 변경하지 않습니다.

## 커서를 설정하는

다음은 커서를 세로 막대로 만들고 깜박임을 멈추는 함수입니다. 생성된 UI 뷰를 전달하고 일반적인 프레임 처리를 진행하면 외관이 변경됩니다. 뷰의 생성과 렌더링은 [UI용 단계별 가이드](./step-by-step/step-by-step-ui.md)를 참조하십시오.

```c
#include <boxrig/ui.h>

boxrig_ui_status use_steady_bar(boxrig_ui_view *view)
{
    boxrig_ui_cursor_style style = boxrig_ui_cursor_style_default();
    style.shape = BOXRIG_UI_CURSOR_SHAPE_BAR;
    style.blink = BOXRIG_UI_CURSOR_BLINK_STEADY;
    style.line_width_dip = 2.0f;
    return boxrig_ui_view_set_cursor_style(view, &style);
}
```

일반적인 렌더링 후, 논리적으로 표시 가능한 커서는 2DIP의 세로 막대가 됩니다. 선 굵기는 DPI와 출력 배율에 따라 픽셀 단위로 반올림하여 셀 범위 내에 수용합니다. 터미널로부터의 커서 비표시, IME에 의한 억제, 포커스에 의한 조건은 계속 유효합니다.

## 포커스에 따라 채우기 방식을 변경합니다

풀박스, 세로박스, 밑줄박스에는 각각 BLOCK, BAR, UNDERLINE를 지정합니다. `presentation`을 FOCUSED로 하면, 입력 포커스가 있는 동안은 박스를 채우고, 포커스가 벗어난 동안은 같은 외형의 윤곽선을 그립니다. 포커스는 `boxrig_ui_view_set_focused()`에 알립니다. boxrig의 표준 위젯에서는 자동으로 알립니다.

```c
boxrig_ui_cursor_style style = boxrig_ui_cursor_style_default();
style.shape = BOXRIG_UI_CURSOR_SHAPE_BAR;
style.presentation = BOXRIG_UI_CURSOR_PRESENTATION_FOCUSED;
style.box_width_dip = 4.0f;
style.line_width_dip = 1.0f;
style.blink = BOXRIG_UI_CURSOR_BLINK_ENABLED;
boxrig_ui_view_set_cursor_style(view, &style);
```

`box_width_dip`는 세로 박스의 너비와 밑줄 박스의 높이이며, `line_width_dip`는 윤곽선의 너비입니다. 기본값은 4 DIP와 1 DIP입니다. 출력 DPI와 배율에 따라 픽셀 단위로 반올림하여 셀 내에 맞춥니다. 박스의 위치는 셀의 왼쪽 끝 또는 아래쪽 끝입니다. 작은 셀에서는 중공 처리할 공간이 사라지고, 윤곽선도 채우기와 동일하게 표시됩니다. 항상 채우려면 FILL을, 항상 윤곽선을 그리려면 OUTLINE을 선택합니다.

깜박임은 포커스가 있는 동안에만 수행되며, 포커스가 돌아오면 표시 위상에서 시작합니다. 깜박임을 STEADY로 해도 채우기는 유효합니다. 터미널로부터의 비표시 지정이나 IME 변환 중의 억제는 어떤 형상에서도 우선합니다. 풀박스 채우기는 문자를 읽을 수 있는 색으로 겹쳐 표시하며, 은폐 속성이나 문자 깜박임으로 지운 문자는 표시하지 않습니다.

블록 형태의 너비는 해당 위치의 문자가 차지하는 열 수에 맞춥니다. 전각 문자는 2셀을 덮으며, 후반 셀로 커서를 이동한 경우에도 동일한 문자 전체를 덮습니다. 결합 문자나 복합 이모지도 터미널이 유지하는 하나의 묶인 문자로 취급합니다. 반각 문자와 빈 셀은 1셀 너비입니다. 윤곽과 채우기로 인한 외형은 공통입니다.

## 터미널로부터의 형상 지정

기본 style은 형태, 색상, 깜박임을 터미널의 지정에 따르게 합니다. 터미널의 DECSCUSR에 의한 block, underline, bar를 사용하는 경우 shape을 TERMINAL로 설정합니다.

블록의 기본 표시는 윤곽입니다. `block_presentation`을 FILL로 하면 셀을 채우고, 문자를 읽을 수 있는 색으로 겹쳐 표시합니다. 명시된 BLOCK에서도 이 항목을 사용할 수 있습니다. OUTLINE, UNDERLINE, BAR에서는 사용하지 않습니다. `presentation`의 기본값 DEFAULT는 이 기존의 지정 방법을 사용합니다. 그 외의 값에서는 형상별 `block_presentation`보다 `presentation`을 우선시합니다.
색상은 터미널의 커서 색상을 따르도록 하거나, 고정 RGB로 변경할 수 있습니다.

`reset_cursor_style()`를 사용하면 뷰의 기본 설정으로 되돌릴 수 있습니다. 이는 터미널의 DECSCUSR 또는 OSC 12 상태를 리셋하는 작업이 아닙니다.

## 선택 영역의 모양을 변경하기

`boxrig_ui_selection_style`에서 윤곽선, 채우기, 둘 다 중에서 선택하고, 배경색, 텍스트색, 테두리 색 및 불투명도를 지정합니다. 기본값은 파란색 윤곽선입니다. `set_selection_style()`로 복사할 수 있으며, `reset_selection_style()`로 기본값으로 되돌릴 수 있습니다.

색칠 알파와 테두리 알파는 독립적입니다. 문자 색상을 원래대로 유지할지, 고정 색상으로 할지도 선택할 수 있습니다. 이러한 것들은 표시 변경이므로, 선택의 논리 범위와 스냅샷의 본문은 유지합니다.

## 색 보정이나 깜박임과 조합하기

장식의 색을 정한 후에 [색 보정](./color-filters.md)을 적용합니다. 커서의 FILL에서는 보정 후의 색과 바탕을 사용하여 문자를 그립니다. 선택 영역의 채우기와 테두리도 각각 해당하는 보정 대상이 됩니다.

깜박임의 활성화/비활성화와 간격은 [깜박임 설정](./blinking.md)에서 관리합니다. style이 깜박임을 요구하더라도, 뷰의 커서 깜박임이 비활성화되어 있으면 고정 표시입니다. concealed나 문자 깜박임으로 비표시된 문자를 선택이나 커서 채우기로 노출시키지는 않습니다.

## 뷰별로 변경

동일한 터미널과 모델을 공유하고 있더라도, style은 각 뷰가 유지합니다. 예를 들어, 조작하는 뷰만 세로 막대로 하고, 다른 뷰는 터미널의 지정을 사용할 수 있습니다. 변경 후에는 일반적인 프레임 요청에 따라 렌더링하십시오.

데모 전환 조작은 [boxrig_term](./boxrig_term.md)에 정리되어 있습니다. style의 모든 항목과 값의 조건은 [공개 헤더](../../include/boxrig/ui/decoration.h)를 참조하십시오.

[문서 목차](./index.md)
