# 뷰별로 색상을 보정합니다

[English](../en/color-filters.md) · [العربية](../ar/color-filters.md) · [Español](../es/color-filters.md) · [Français](../fr/color-filters.md) · [हिन्दी](../hi/color-filters.md) · [日本語](../ja/color-filters.md) · 한국어 · [Português](../pt/color-filters.md) · [Русский](../ru/color-filters.md) · [简体中文](../zh-CN/color-filters.md)

boxrig UI의 색 보정을 사용하면 동일한 터미널을 일반 색상과 높은 대비로 동시에 표시할 수 있습니다. boxrig core가 유지하는 문자나 색상을 변경하지 않고, 뷰별 렌더링 색상을 변경하는 기능입니다.

## 색 보정으로 할 수 있는 일

셀, 배경, 커서, 선택 및 검색 테두리, 링크의 호버, IME 등 렌더링 대상에 따라 색상을 변경할 수 있습니다. 문자나 속성, 복사할 본문은 변경되지 않습니다. 배경의 알파, Kitty 이미지, 컬러 문자 그 자체의 픽셀은 이 보정의 대상이 아닙니다.

## 보정 함수 등록

다음은 셀과 IME의 문자 색상을 흰색으로 변경하는 예입니다. `white_text()`는 색상을 선택하는 콜백이며, `use_white_text()`는 생성된 UI 뷰에 등록하는 함수입니다. 등록 후에도 애플리케이션에서 일반적인 프레임 처리를 계속 진행하십시오.

```c
#include <boxrig/ui.h>

static boxrig_ui_color_filter_result white_text(
    const boxrig_ui_color_filter_input *input, void *context)
{
    (void)context;
    /* Keep the original colors for targets that are not changed below. */
    boxrig_ui_color_filter_result colors =
        boxrig_ui_color_filter_result_default(input);

    if (input->target == BOXRIG_UI_COLOR_CELL ||
        input->target == BOXRIG_UI_COLOR_IME)
        colors.foreground = (boxrig_rgb){255, 255, 255};
    return colors;
}

boxrig_ui_status use_white_text(boxrig_ui_view *view)
{
    return boxrig_ui_view_set_color_filter(view, white_text, NULL);
}
```

일반적인 프레임 처리를 진행하면 대상의 전경색이 흰색이 됩니다. 먼저 default 함수에서 원래 색을 받아, 변경하고자 하는 항목만 덮어씁니다. 숨기기 속성의 문자는 보정에 의해 표시되지 않습니다.

## 문자·배경·커서의 색

입력에는 해결된 원래 색상, 색상의 출처, 속성, 선택 또는 포커스 상태가 포함됩니다. RGB는 알파를 곱하지 않은 sRGB입니다. 셀의 `background_opacity`에는 뷰의 [셀 배경 모드](./background.md#명시된-셀-배경만-불투명하게-만든다)를 적용한 값이 전달됩니다. 보정 함수로는 알파나 색상의 출처를 변경할 수 없습니다. 반전 등이 이미 적용되어 있으므로, 동일한 반전을 보정 측에서 반복하지 마십시오.

특정 문자 범위만 감광시키는 경우 등에는 text annotation의 `COLOR_TAG`와 `color_tag`를 지정할 수 있습니다. 셀의 보정 입력의 `annotation_color_tag`에 동일한 값이 전달되므로, 원래의 전경색이나 반전을 유지한 채 조정할 수 있습니다. 태그는 색 캐시의 입력에도 포함되며, 셀 이외의 렌더링 대상에서는 0이 됩니다. 밑줄만 추가하고 터미널이 지정한 이중선 등을 유지하려면 `UNDERLINE_STYLE`과 `UNDERLINE_FALLBACK`를 함께 사용합니다. 원래 밑줄이 없는 문자에만 annotation의 밑줄을 적용합니다. 독자 렌더러에서는 `boxrig_ui_annotation_underline_style()`로 동일한 결과를 얻을 수 있습니다.

밑줄이 전경색을 따르도록 설정된 경우에는, 반환된 전경색에 맞춰 해결합니다. 커서나 테두리 보정에서는 바탕의 보정된 셀 색상도 참조할 수 있습니다. 깜박임 위상은 보정 함수로 전달하지 않으며, 위상만 변하는 경우에는 보정된 색상을 재사용합니다.

## 설정 업데이트 및 해제

동일한 입력과 동일한 설정이라면, 동일한 결과를 반환하는 함수로 만드십시오. 호출 횟수나 순서는 보장하지 않습니다. 알리지 않은 외부 상태나 현재 시각에 따라 결과를 바꾸는 용도에는 적합하지 않습니다.

context는 앱이 소유합니다. 내용을 변경한 경우 `boxrig_ui_view_invalidate_colors()`로 재계산을 요청하십시오. 해제는 `set_color_filter(view, NULL, NULL)`입니다. 해제 또는 뷰의 소멸이 완료될 때까지 context를 보유하십시오. 콜백 중에 동일한 뷰나 모델을 업데이트, 렌더링, 소멸하지 마십시오.

## 독자 렌더링에서의 사용 및 제한

독자 렌더러에서는 `boxrig_ui_color_resolve_cell()`로 원래 표시 색상을 해결하고, 선택 등의 상태를 맞춘 후 `boxrig_ui_view_resolve_colors()`로 전달합니다. 결과는 해당 렌더링 처리와 함께 보유하며, 다음 보정 입력으로 다시 투입하지 않습니다.

[실행 가능한 예](../../examples/ui/color_filter.c)에서는 배경의 밝기에 따라 흑백을 선택하고, 설정 업데이트와 해제를 확인할 수 있습니다. core의 셀에 저장된 색이 변하지 않는 것도 검증합니다. 보유량이 설정 상한을 초과하는 경우나, 보정 중의 재입력은 실패로 처리하십시오.

[색 보정 API](../../include/boxrig/ui/color.h), [뷰 API](../../include/boxrig/ui/view.h), [문서 목차](./index.md)
