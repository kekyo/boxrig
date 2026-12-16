# 제어 시퀀스를 출력하여 확인하기

[English](../en/boxrig_emitter.md) · [العربية](../ar/boxrig_emitter.md) · [Español](../es/boxrig_emitter.md) · [Français](../fr/boxrig_emitter.md) · [हिन्दी](../hi/boxrig_emitter.md) · [日本語](../ja/boxrig_emitter.md) · 한국어 · [Português](../pt/boxrig_emitter.md) · [Русский](../ru/boxrig_emitter.md) · [简体中文](../zh-CN/boxrig_emitter.md)

`boxrig_emitter`를 사용하면 색상, 커서, 이미지, 키 입력 등을 하나씩 시험하고 터미널의 표시와 응답을 확인할 수 있습니다. 확인용 문자, 제어 시퀀스, 문의를 출력하는 CLI 도구로, boxrig 이외의 터미널에서도 실행할 수 있습니다. 표시 결과를 알고 싶은 경우에는 이 페이지의 짧은 실행 예제부터 시작하십시오. 보낸 바이트 시퀀스의 해석이나 대응 범위를 조사하려는 경우에는 맨 끝의 사양 가이드로 넘어가십시오.

## 빌드와 실행

Linux 버전은 `make native`로, Windows 버전은 `make win32`로 생성합니다. 도구만이라면 다음 생성물을 직접 지정할 수 있습니다.

```sh
make build/boxrig_emitter/posix/boxrig_emitter
./build/boxrig_emitter/posix/boxrig_emitter --help
```

Windows 버전은 `build\boxrig_emitter\win32\amd64\boxrig_emitter.exe`와 `i686\boxrig_emitter.exe`입니다. 실행할 터미널과 같은 ABI일 필요는 없지만, OS에서 실행할 수 있는 버전을 선택하십시오.

## 첫 번째 확인

다음은 boxrig의 X11 터미널에서 백스페이스를 확인하는 예입니다. `ABC`의 끝에 있는 C가 사라지고 `AB`가 남는 결과를 확인할 수 있습니다. 먼저 [빌드 가이드](./building.md#linux용으로-빌드하기)에서 `boxrig_term`도 생성해 주세요.

```sh
./build/boxrig_term/x11/boxrig_term -- \
    ./build/boxrig_emitter/posix/boxrig_emitter -t backspace
```

케이스는 `ABC`를 출력한 후, BS와 공백을 사용하여 끝의 C를 지웁니다. `EXPECT`의 설명과 `BEGIN`부터 `END`까지의 표시를 비교하여 `AB`가 남는 것을 확인하십시오. 종료 시 Enter 대기를 생략하려면 `--no-hold`를 붙이십시오.

```sh
./build/boxrig_emitter/posix/boxrig_emitter -t backspace --no-hold
```

## 케이스 선택

다음은 사용 가능한 케이스를 목록으로 확인하고, Kitty graphics에 대한 설명을 읽은 후 해당 케이스를 실행하는 명령입니다. 해당 터미널에서 실행하면 이미지 전송 및 배치를 이용한 표시를 확인할 수 있습니다.

```sh
./build/boxrig_emitter/posix/boxrig_emitter --list
./build/boxrig_emitter/posix/boxrig_emitter --describe kitty-image-static
./build/boxrig_emitter/posix/boxrig_emitter -t kitty-image-static
```

`--list`는 이름, 분류, 입출력 유형을 나열하고, `--describe`는 기대되는 결과와 작업을 표시합니다. `-t`에는 하나의 이름을 지정합니다. 다음은 `boxrig_term`에서 `kitty-image-static`을 표시한 예입니다.

![Kitty graphics의 표시 예시](../../images/kitty-image-static.png)

## 출력과 응답 확인하기

출력되었다는 사실과 뷰가 올바르게 해석했다는 결과는 별도로 확인하십시오.

`output`는 표시를 관찰하는 경우, `round-trip`은 터미널로부터의 응답을 읽는 경우, `interactive`는 이용자가 키 등을 입력하는 경우입니다. `frontend`는 리사이즈나 IME의 조합 중인 텍스트 등, 제어 시퀀스만으로는 발생시킬 수 없는 조작을 시도합니다.

`--no-hold`는 말미의 대기를 생략합니다. 쿼리나 대화형 조작 자체를 자동화하는 지정은 아닙니다. 출력만 파일에 저장하더라도 터미널의 응답이나 렌더링은 검증할 수 없습니다. 기존의 자동 검증은 [tests/test_emitter.c](../../tests/test_emitter.c)에서 실제 출력과 core의 결과를 확인하고 있습니다.

`host-effect`가 있는 경우는 제목, 클립보드, 알림 등 화면 밖의 상태와도 관련이 있습니다. `clipboard-write`는 내용을 `boxrig clipboard fixture`로 변경하고, `clipboard-read`는 허용된 경우 내용을 자식 프로세스로 반환합니다. 부착된 터미널의 읽기는 기본적으로 거부합니다. 알림과 외부 이미지에는 각각 `BOXRIG_ALLOW_NOTIFICATIONS=1`, `BOXRIG_ALLOW_GRAPHICS_EXTERNAL=1`이 필요합니다.

권한을 설정하더라도 연결 대상에 해당 기능이 없으면 성공하지 않습니다. 예를 들어 네이티브 Wayland의 기본 터미널은 OSC 52 프로바이더를 연결하지 않고 있습니다. Windows에서는 ConPTY에 의한 제어 시퀀스의 재출력도 영향을 미칩니다. [환경별 대응](./reference/platform-support.md)도 함께 확인해 주세요.

## 케이스 목록

실행 파일의 `--list`가 현재 목록입니다. 아래는 용도별로 정리한 전체 경우입니다.

| 용도 | 케이스명 |
| --- | --- |
| 통신 | `transport-bytes` |
| 문자 | `text-ascii`, `text-cjk`, `text-combining`, `text-long-grapheme`, `text-ligatures`, `text-complex-scripts`, `text-bidi`, `text-emoji`, `text-ambiguous-width`, `text-invalid-utf8` |
| C0・ESC | `backspace`、`c0-controls`、`cancel-recovery`、`esc-indexing`、`character-sets`、`terminal-reset` |
| 커서·편집 | `cursor-movement`, `character-editing`, `line-scrolling`, `tab-stops`, `erase-display`, `erase-line`, `selective-erase`, `margins`, `save-restore-soft-reset`, `cursor-style-protection` |
| 모드 | `standard-modes`, `private-modes`, `alternate-screen-modes`, `title-stack` |
| 장식·색상 | `sgr-attributes`, `sgr-ansi-colors`, `sgr-extended-colors`, `sgr-underline-styles` |
| OSC | `osc-titles`、`osc-working-directory`、`osc-hyperlink`、`osc-palette`、`osc-dynamic-colors`、`clipboard-write`、`desktop-notification`、`desktop-notification-options` |
| 이미지 | `kitty-image-static`, `kitty-image-external`, `kitty-animation-direct`, `kitty-animation-client`, `kitty-animation-loop`, `kitty-animation-compose` |
| 문의 | `query-cursor-position`, `query-device-status`, `query-device-attributes`, `query-modes`, `query-decrqss`, `query-colors`, `clipboard-read`, `notification-query`, `query-kitty-graphics`, `query-kitty-keyboard` |
| 대화 입력 | `input-key`, `input-application-cursor`, `input-application-keypad`, `input-kitty-keyboard`, `input-paste`, `input-focus`, `input-mouse`, `input-ime-commit` |
| 창 조작 | `frontend-resize`, `frontend-scrollback`, `frontend-font-zoom`, `frontend-ime-preedit` |
| 비지원 상태에서의 복구 | `safe-no-op`, `unsupported-recovery` |

## 대응 사양 안내

제어 시퀀스와 응답 값은 [터미널 시퀀스](./reference/terminal-sequences.md), 이미지 형식과 상한은 [이미지 사양](./reference/graphics.md), OS·IME·렌더링 조건은 [환경별 대응](./reference/platform-support.md)을 참조하십시오. boxrig_term의 설정은 [부속 터미널](./boxrig_term.md)에 있습니다.

[문서 목차](./index.md)
