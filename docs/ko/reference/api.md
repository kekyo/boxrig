# 공개 API 인덱스

[English](../../en/reference/api.md) · [العربية](../../ar/reference/api.md) · [Español](../../es/reference/api.md) · [Français](../../fr/reference/api.md) · [हिन्दी](../../hi/reference/api.md) · [日本語](../../ja/reference/api.md) · 한국어 · [Português](../../pt/reference/api.md) · [Русский](../../ru/reference/api.md) · [简体中文](../../zh-CN/reference/api.md)

터미널 출력 해석, 문자열 검색, 창에 삽입하기 등 수행하고자 하는 작업에서 공개 헤더를 찾을 수 있습니다. 화면을 사용하지 않는 처리나 독자적인 렌더링에는 boxrig core를, 환경별 렌더링과 입력 수신에는 boxrig UI를 사용합니다. 공개 API는 C99이며, C++에서도 호출할 수 있습니다.

최소한의 코드와 결과는 [README의 구현 예제](../../../README_ko.md#구현-예시), 객체 간의 관계는 [기본 개념](../architecture.md)을 참조하십시오. 다음은 용도별 색인입니다. 개별 API의 조건은 링크 목적지의 헤더 주석에서 확인할 수 있습니다.

## core와 통신

| 용도 | 공개 헤더 | 가이드 |
| --- | --- | --- |
| core 기능 선택, 배포 SDK의 설정값 | [config.h](../../../include/boxrig/config.h) | [기능 정의와 기본값](../core-features.md#기능-정의-및-기본값) |
| 터미널 생성, 파싱, 셀, 스크롤 기록, 전송, 호스트 요청 | [terminal.h](../../../include/boxrig/terminal.h) | [core 단계별](../step-by-step/step-by-step-core.md) |
| 문자 인코딩 변환, 출력 예약, 변환 후 수신 알림 | [terminal.h](../../../include/boxrig/terminal.h) | [변환기 등록과 전환](../encoding-hooks.md) |
| 문자열, 선택, 검색, 모니터링, 인식, 이미지, 시계 | [terminal.h](../../../include/boxrig/terminal.h) | [문자열](../text.md), [이미지 사양](./graphics.md) |
| 임의 문자열의 정규 표현식, 캡처, 일치 전 이름 검증 | [regex.h](../../../include/boxrig/regex.h) | [정규 표현식](../regex.md) |
| 비블로킹 통신 세션 | [session.h](../../../include/boxrig/session.h) | [세션](../sessions.md) |
| POSIX의 fd와PTY | [posix.h](../../../include/boxrig/posix.h) | [세션](../sessions.md) |
| Win32의 통신과PTY | [session.h](../../../include/boxrig/win32/session.h), [pty.h](../../../include/boxrig/win32/pty.h) | [Win32](../platforms/win32.md) |

터미널의 본문을 표시할 때는 `boxrig_terminal_get_text_fragment()`가 반환하는 `boxrig_text_fragment_view.projected_end_column`로 논리 행의 본문 종단을 가져올 수 있습니다. 값은 논리 행의 열 번호이며, 문자로 출력된 마지막 공백을 포함하고, 삭제된 셀은 포함하지 않습니다. 자동 줄바꿈으로 나뉜 각 물리 행에는 동일한 논리 행의 본문 종단이 반환됩니다.

본문 뒤에 여백이 있는 논리 행에서는, 일반 선택으로 본문 바로 다음 셀을 선택하면 다음 논리 행과의 사이 줄바꿈을 선택할 수 있습니다. 줄바꿈까지 선택하면 복사에 LF(`\n`)가 포함되고, 줄바꿈만 선택하면 LF만 포함됩니다. 선택의 채우기와 윤곽은 본문 뒤의 사용되지 않은 셀로 확장되지 않습니다. 직사각형 선택의 범위는 이 일반 선택 규칙과는 별도로 처리됩니다.

## UI와 입력

| 용도 | 공개 헤더 | 가이드 |
| --- | --- | --- |
| 모델, 변경 동기화 | [ui.h](../../../include/boxrig/ui.h) | [기본 개념](../architecture.md) |
| 뷰, 배치, 프레임, 공통 컴포넌트 | [view.h](../../../include/boxrig/ui/view.h), [component.h](../../../include/boxrig/ui/component.h) | [UI 단계별 안내](../step-by-step/step-by-step-ui.md) |
| 키, 단축키, 붙여넣기 | [input.h](../../../include/boxrig/ui/input.h), [shortcut.h](../../../include/boxrig/ui/shortcut.h), [input_text.h](../../../include/boxrig/ui/input_text.h) | [송수신 설정](../terminal-io.md) |
| IME의 조합 중인 텍스트, 후보, 편집 문서 | [composition.h](../../../include/boxrig/ui/composition.h), [candidates.h](../../../include/boxrig/ui/candidates.h), [editable.h](../../../include/boxrig/ui/editable.h) | [입력과 IME](../input-ime.md) |
| 직접 IME 방식, 연결 상태, 선택 이유 진단 | [ime.h](../../../include/boxrig/ime.h) | [입력 경로의 선택](../input-ime.md#입력-경로-선택) |
| 글꼴과 문자 배치 | [text_layout.h](../../../include/boxrig/ui/text_layout.h) | [글꼴과 배치](../fonts-and-layout.md) |
| 시계, 깜박임, 대기 | [animation.h](../../../include/boxrig/ui/animation.h), [blink.h](../../../include/boxrig/ui/blink.h), [animation_poll.h](../../../include/boxrig/ui/animation_poll.h) | [깜박임](../blinking.md) |
| 색상, 배경 이미지, 커서, 선택, 막대 | [color.h](../../../include/boxrig/ui/color.h), [image.h](../../../include/boxrig/ui/image.h), [decoration.h](../../../include/boxrig/ui/decoration.h), [scrollbar.h](../../../include/boxrig/ui/scrollbar.h) | [배경](../background.md), [장식](../decorations.md), [막대](../scrollbars.md) |

## 환경별 컴포넌트

| 환경 | 공개 헤더 및 설명 |
| --- | --- |
| X11 | [x11.h](../../../include/boxrig/x11.h), [component.h](../../../include/boxrig/x11/component.h), [내장 가이드](../platforms/x11.md) |
| GTK 3 | [gtk3.h](../../../include/boxrig/gtk3.h), [terminal_widget.h](../../../include/boxrig/gtk3/terminal_widget.h), [내장 가이드](../platforms/gtk.md) |
| GTK 4 | [gtk4.h](../../../include/boxrig/gtk4.h), [terminal_widget.h](../../../include/boxrig/gtk4/terminal_widget.h), [내장 가이드](../platforms/gtk.md) |
| 네이티브 Wayland | [wayland.h](../../../include/boxrig/wayland.h), [내장 가이드](../platforms/wayland.md) |
| Win32 | [win32.h](../../../include/boxrig/win32.h), [component.h](../../../include/boxrig/win32/component.h), [내장 가이드](../platforms/win32.md) |

각 환경의 입력 adapter, 호스트 요청, 투명도에 대한 세부 정보도 같은 디렉터리에 있습니다. 공통 인터페이스에 설정 함수가 있더라도 모든 환경이 동일한 기능을 구현하는 것은 아닙니다. [환경별 대응](./platform-support.md)에서 확인하십시오.

## 렌더링·알림·배경 추가 모듈

OpenGL은 [opengl.h](../../../include/boxrig/render/opengl.h)와 [runtime.h](../../../include/boxrig/render/runtime.h)를 사용하고, Direct3D 11은 [d3d11.h](../../../include/boxrig/render/d3d11.h)를 사용합니다. 환경별 하위 창과, 차용한 렌더링 대상으로 출력하는 렌더러의 차이는 [렌더링 방식](../renderers.md)을 참조하십시오.

알림은 [notification.h](../../../include/boxrig/ui/notification.h), [notification_dispatch.h](../../../include/boxrig/ui/notification_dispatch.h), [freedesktop.h](../../../include/boxrig/notification/freedesktop.h)에서 연결합니다. 배경 효과는 [background_effect.h](../../../include/boxrig/ui/background_effect.h)와 각 환경의 provider를 사용합니다. 사용 방법은 [호스트 연동](../host-integration.md)과 [배경](../background.md)에 기재되어 있습니다.

## API 읽는 방법과 결과 코드

공개 정의는 `include/boxrig/`에 있습니다. 각 헤더의 주석에는 인수, 반환값, 대여 기간, 실패 후 상태가 기재되어 있습니다. 내부 헤더를 애플리케이션에서 참조할 필요는 없습니다.

core의 `boxrig_status`는 다음과 같이 처리합니다. 환경별 API는 전용 결과 타입과 진단도 가지고 있으므로, 수치가 같다는 전제 하에 변환하지 마십시오.

| 상태 | 호출 측의 처리 |
| --- | --- |
| OK | 처리가 완료되었습니다 |
| INVALID_ARGUMENT | 인수나 설정의 조합을 확인하십시오 |
| OUT_OF_MEMORY, LIMIT_EXCEEDED | 메모리 부족, 설정 상한을 확인하십시오 |
| WOULD_BLOCK | 큐 등을 진행한 후, 계약에 따라 미처리된 부분을 재시도하십시오 |
| INCOMPLETE | 현재의 인식 결과가 미완성입니다. 스캔이나 재스캔을 진행한 후에 취득하십시오 |
| STALE | 유지된 위치나 범위가 오래되었습니다. 다시 가져옵니다 |
| BUSY | 다른 소유자나 미완료 처리가 있습니다 |

`feed()`에서는 상태와 소비된 바이트 수를 함께 확인합니다. 전송 이벤트가 `WOULD_BLOCK`일 때는 해당 이벤트 전체를 재시도합니다. 이 차이는 [송수신 설정](../terminal-io.md)과 [세션](../sessions.md)에 예가 있습니다.

## 소유권 및 관련 가이드

생성된 터미널, 모델, 뷰는 빌린 측에서 먼저 폐기합니다. 일반적으로는 뷰, 모델, 터미널 순서입니다. 외부의 display, 상위 창, GL context 또는 D3D device는 각각의 대여 계약이 끝날 때까지 보유합니다.

셀이나 호스트 요청으로부터 반환되는 포인터는 다음 변경 후에도 유효하다고 보장할 수 없습니다. 장기간 보유하는 문자열에는 스냅샷을 사용하며, 비동기 요청에서는 완료·취소와 폐기의 순서를 지킵니다. [기본 개념](../architecture.md), [문자열](../text.md), [호스트 연동](../host-integration.md)에서 구체적인 수명을 설명하고 있습니다.

[문서 목차](../index.md)
