# 부속 터미널 사용

[English](../en/boxrig_term.md) · [العربية](../ar/boxrig_term.md) · [Español](../es/boxrig_term.md) · [Français](../fr/boxrig_term.md) · [हिन्दी](../hi/boxrig_term.md) · [日本語](../ja/boxrig_term.md) · 한국어 · [Português](../pt/boxrig_term.md) · [Русский](../ru/boxrig_term.md) · [简体中文](../zh-CN/boxrig_term.md)

`boxrig_term`은 boxrig core와 boxrig UI의 공개 API를 사용하여 셸을 조작하는 터미널 구현의 코드 예제입니다. 색상이 지정된 문자, 이미지, 선택·복사, IME, 배경 투명도 등을 시험해 보고, 애플리케이션에 통합하는 방법을 소스에서 확인할 수 있습니다. 다음은 `boxrig_term`으로 셸 출력을 표시한 예제입니다.

![boxrig_term에서 셸을 조작하는 표시 예시](../../images/shell.png)

이 페이지에서는 구현 예제를 실행하고 표시 및 조작을 시험하는 방법을 설명합니다. 여기에 표시된 환경 변수와 단축키는 `boxrig_term` 전용 설정입니다. 라이브러리를 사용하는 애플리케이션에서는 각 기능의 API로 설정합니다.

## 데모의 목적과 준비

`boxrig_term`에서는 터미널의 내용을 core가, 렌더링과 입력 수신을 UI가 담당하며, 셸 실행, 통신, 이벤트 루프는 애플리케이션 측에서 연결하고 있습니다. 짧은 코드로 역할을 확인하고 싶은 경우에는 [README의 구현 예제](../../README_ko.md#구현-예시), 단계적으로 터미널을 만들 경우에는 [UI용 step-by-step](./step-by-step/step-by-step-ui.md)을 참조하십시오. 전체 구현은 [X11](../../examples/boxrig_term/x11/application.c), [GTK 3](../../examples/boxrig_term/gtk3/application.c), [GTK 4](../../examples/boxrig_term/gtk4/application.c), [Wayland](../../examples/boxrig_term/wayland/application.c), [Win32](../../examples/boxrig_term/win32/application.c) 애플리케이션에서 추적할 수 있습니다.

[빌드 절차](./building.md)에 따라, Linux에서는 `make native`, Windows에서는 `make win32`로 생성합니다. 필요한 GUI 라이브러리와 실행 환경을 준비해 주세요. core만 빌드해서는 터미널 데모를 할 수 없습니다.

표시 내용을 일정하게 유지하여 확인하려면, [boxrig_emitter](./boxrig_emitter.md)를 자식 프로세스로 실행할 수 있습니다. 라이브러리 사용법을 순서대로 배우려면 [UI step-by-step](./step-by-step/step-by-step-ui.md)를 참조하십시오.

## 각 환경에서 실행

리포지토리 루트에서 사용하는 환경의 명령을 실행합니다.

```sh
./build/boxrig_term/x11/boxrig_term
./build/boxrig_term/gtk3/boxrig_term
./build/boxrig_term/gtk4/boxrig_term
./build/boxrig_term/wayland/boxrig_term
```

Linux에서는 `SHELL`을, 설정되어 있지 않으면 `/bin/sh`를 자식 프로세스로 합니다. 실행할 프로그램을 지정하는 경우 `--` 뒤에 둡니다.

```sh
./build/boxrig_term/x11/boxrig_term -- /bin/sh -l
```


네이티브 Wayland 버전에는 실행 중인 Wayland 컴포지터가 필요합니다. `BOXRIG_WAYLAND_DECORATION=auto`에서는 사용 가능한 server decoration, libdecor, 무장식 순으로 선택합니다. `server`, `client`는 지정한 방식을 사용할 수 없으면 실패하며, `none`은 장식을 생성하지 않습니다. libdecor는 임의의 빌드에 종속됩니다.

Windows에서는 대상 ABI의 `build\boxrig_term\win32\amd64\boxrig_term.exe` 또는 `i686\boxrig_term.exe`를 실행합니다. 같은 디렉터리의 `boxrig_term_launcher.exe`도 필요합니다. 기본 자식 프로세스는 명령 프롬프트입니다. Linux에서 Wine으로 테스트하는 경우 다음과 같이 실행할 수 있지만, 실제 Windows의 렌더링 및 ConPTY 확인과는 분리해 주십시오.

```sh
wine ./build/boxrig_term/win32/amd64/boxrig_term.exe
```

## 키·마우스·복사·링크 조작

| 작업 | 결과 |
| --- | --- |
| 마우스 왼쪽 버튼을 누른 채 드래그 | 문자 단위로 선택 |
| 두 번 클릭 또는 세 번 클릭 | 두 번 클릭하면 유니코드 단어를 선택합니다. 세 번 클릭하면 화면 너비에 맞춰 나뉜 줄을 하나의 논리 행으로 선택합니다. |
| Ctrl을 누른 채 왼쪽 버튼으로 드래그 | 행과 열을 기준으로 직사각형 영역 선택 |
| Shift를 누른 채 드래그 | 자식 프로세스가 마우스를 추적하는 중에도 터미널에서 선택 |
| Ctrl+Shift+C | 선택한 텍스트를 CLIPBOARD에 복사 |
| Ctrl+Shift+V, Shift+Insert | CLIPBOARD에서 붙여넣기 |
| 가운데 버튼 클릭 | Linux에서 PRIMARY를 사용할 수 있으면 해당 내용 붙여넣기 |
| 오른쪽 버튼 클릭 | 마우스 추적이 우선하지 않고 유효한 선택 영역이 있으면 CLIPBOARD에 복사 |
| 휠 | 기본적으로 스크롤 기록을 3줄씩 이동합니다. 자식 프로세스가 마우스를 추적하면 입력을 전송합니다. |
| Shift+휠 | 터미널의 스크롤 기록 이동 |
| Ctrl＋휠 | 문자 확대·축소 |

Ctrl 키를 누른 상태에서 여러 번 클릭하는 것도 직사각형 문자 선택입니다. 선택 시작 시 결정한 이동 목적지를 종료까지 유지하며, 중간에 수정 키가 바뀌어도 PTY로 중복 전송하지 않습니다. 직사각형 복사는 표시 행을 LF로 구분하고, 기본적으로 행의 오른쪽 끝까지 이어지는 빈 셀과 반각 공백을 제거합니다. 선택 영역의 오른쪽에 문자가 있는 경우, 그 바로 앞의 공백은 유지합니다. `BOXRIG_BLOCK_COPY_TRIM_TRAILING_SPACES=0`이면 공백을 유지하고, `1`이면 제거합니다.
이 환경 변수를 지정하면 Ctrl+Shift+F5로 실행 중에도 전환할 수 있습니다. 같은 선택 항목에서 다시 복사할 수 있습니다. 비어진 줄도 남기고, 줄 사이의 LF는 유지합니다. 끝에 불필요한 LF는 추가하지 않습니다. 전각 공백이나 결합 문자 등의 처리 방법은 [선택과 복사](./text.md#선택-및-복사)를 참조하십시오. Linux는 선택 종료 시 PRIMARY도 업데이트합니다. Win32에서는 선택 종료만으로는 시스템 클립보드를 덮어쓰지 않습니다.

alternate screen에서는 스크롤 기록 바를 비활성화합니다. 마우스 추적이 없고 모드 1007이 활성인 경우, 세로 휠을 자식 프로세스로 이동하는 위/아래 키로 사용할 수 있습니다. 복사 및 붙여넣기의 상한과 환경 차이는 [대응표](./reference/platform-support.md)를 참조하십시오.

보조 키 없이 마우스 왼쪽 버튼을 클릭하면 OSC 8 링크와 자동으로 인식한 HTTP/HTTPS 링크를 열 수 있습니다. 드래그나 연속 클릭과 구분하기 위해 클릭한 직후에는 잠시 기다립니다. 포인터가 범위를 벗어나거나 포커스를 잃거나 본문이 바뀌면 열기 동작이 취소됩니다. OSC 8이 우선하며, 해당 URI가 허용되지 않아도 자동으로 인식한 링크를 대신 열지 않습니다. 호스트가 비어 있거나 공백 또는 제어 문자가 포함된 URI와 8,192바이트를 초과하는 URI는 열지 않습니다. `BOXRIG_AUTO_URLS=0`으로 자동 인식만 끌 수 있습니다.

## 폰트와 표시 변경

Ctrl＋`+`/`-`로 문자를 확대·축소하고, Ctrl＋`0`으로 기본값으로 돌립니다. 커서는 기본적으로 깜박임 직사각형입니다. 셸에서 `printf '\033[5 q'`를 실행하면 깜박이는 세로줄이 되고, `printf '\033[1 q'`에서는 직사각형이 됩니다. `q` 바로 앞에 공백이 필요합니다.

| 환경 변수 | 테스트할 내용 | 활성화 시 전환 |
| --- | --- | --- |
| `BOXRIG_SCROLLBAR=always/auto/never` | 바를 항상 표시/스크롤 기록이 있을 경우/표시하지 않음 | Ctrl＋Shift＋F9 |
| `BOXRIG_GRID_ALIGNMENT=auto/top` | Linux에서 터미널의 행을 자동으로 배치하거나 위쪽으로 정렬함(기본값은 `auto`) | 시작 시 지정 |
| `BOXRIG_SELECTION_STYLE_DEMO=1` | 선택 영역의 장식 | Ctrl＋Shift＋F10 |
| `BOXRIG_CURSOR_STYLE_DEMO=1` | 커서 장식 | Ctrl＋Shift＋F11 |
| `BOXRIG_CURSOR_STYLE_DEMO=2` | 포커스에 따라 색을 구분하는 3가지 형태의 상자 | Ctrl＋Shift＋F11 |
| `BOXRIG_FONT_ANTIALIAS=system/grayscale` | 문자 윤곽을 시스템 표준 또는 그레이스케일로 그림(기본값은 `system`) | — |
| `BOXRIG_BOX_DRAWING=legacy/conservative/bulk` | Cairo 선 렌더링(기본값은 `conservative`) | — |
| `BOXRIG_COLOR_GLYPHS=0/1` | Linux에서 이모지 등의 단색/컬러 표시 | Ctrl＋Shift＋F11 |
| `BOXRIG_COLOR_FILTER_DEMO=1` | 표시 색상 보정 | Ctrl＋Shift＋F12 |
| `BOXRIG_AMBIGUOUS_WIDTH=narrow/wide/font` | 모호한 너비 문자를 1열/2열/폰트에 따라 표시 | 시작 시 지정 |

지정이 없는 경우, 바는 항상 표시되며 컬러 폰트는 활성화됩니다. 모호 폭 문자의 기본값은 `narrow`의 1열입니다. 2열로 고정하려면 `wide`를, 폰트에 의존하게 하려면 `font`를 지정하십시오. 폰트 의존 방식에서는 보내기 폭을 정수 열로 올림하고, 글리프를 원래 폭으로 중앙에 배치합니다. 예를 들어 2.1셀 분이면 3열이 됩니다. 데모용 전환 키는 해당 환경 변수를 설정했을 때만 사용할 수 있습니다.
F11을 사용하는 두 개의 데모는 각각 따로 테스트해 주세요.

GTK3 버전, X11 버전, 네이티브 Wayland 버전에서는 일반 창의 테두리를 드래그하면 터미널의 너비와 높이가 셀 단위로 변경됩니다. 최대화나 타일 배치에서는 윈도우 관리자가 할당한 너비와 높이를 사용합니다.

일부 Wayland 환경에서 마우스 버튼을 놓으면 GTK3 버전의 창이 드래그 중이던 크기로 돌아가는 현상을 확인했습니다. Ubuntu 24.04의 GTK3 패키지 `3.24.41-4ubuntu1.3`와 Weston 13.0.0의 조합에서 재현됩니다. [GTK3의 Wayland에서의 크기 복원 처리](https://github.com/GNOME/gtk/blob/11ba24a1f643447d98c09cf71dfe5be305d94733/gdk/wayland/gdkwindow-wayland.c#L1693-L1731)

기본값인 `auto`는 출력의 모든 줄이 표시 영역에 들어 있는 동안은 위쪽 정렬입니다. 줄 바꿈이나 줄 절반 회전으로도 모두 들어가지 않게 되면, 마지막 줄을 하단에 맞춥니다. 창을 넓혀 모든 줄이 들어갔을 때나 화면을 지운 직후에는 다시 위쪽 정렬로 돌아갑니다.

예를 들어, 24줄 분량의 출력이 있는 터미널을 최대화했을 때 표시 영역의 높이가 24줄 분량보다 1픽셀 낮아지면, 상단에서는 첫 번째 줄 위의 1픽셀만 가려집니다. 항상 위쪽에 맞추려면 `top`을 지정하십시오. 이 경우에는 줄 전체가 들어갈 만큼만 표시하고, 하단에 여백을 남깁니다. 어느 설정에서도 열은 왼쪽부터 정수 열만 표시하며, 소수 부분은 오른쪽 끝의 여백이 됩니다.

```sh
BOXRIG_GRID_ALIGNMENT=top ./build/boxrig_term/wayland/boxrig_term
```


색 보정은 보정 있음, 보정 없음, 색을 변경하지 않는 보정 순서로 전환됩니다. 터미널이 유지하는 색이나 복사된 문자열은 변경되지 않습니다.

```sh
BOXRIG_COLOR_FILTER_DEMO=1 ./build/boxrig_term/x11/boxrig_term --renderer=x11
```

API에서 설정하는 경우, [폰트](./fonts-and-layout.md), [색 보정](./color-filters.md), [장식](./decorations.md), [바](./scrollbars.md)를 참조하십시오.

## 입력 및 IME 선택

| 환경 변수 | 선택 |
| --- | --- |
| `BOXRIG_GTK_IME=auto/gtk/ibus/fcitx5/fcitx4` | GTK 자동 선택, 일반 GTK, 직접 IBus, 직접 fcitx 5/4 |
| `BOXRIG_WAYLAND_IME=auto/wayland/ibus/fcitx5/fcitx4` | 네이티브 Wayland 자동 선택, text-input-v3, 직접 IBus, 직접 fcitx 5/4 |
| `BOXRIG_IME_CANDIDATES=auto/system/client` | 자동, OS 측, 터미널 내 후보 |

비어 있지 않은 `GTK_IM_MODULE`은 GTK 측의 자동 선택보다 우선합니다. 일반적으로 GTK만 선택하려면 `BOXRIG_GTK_IME=gtk`를 사용하십시오. native Wayland에서 명시한 `wayland`도 터미널 내 후보 지정보다 우선합니다.

터미널 내 후보는 IBus/fcitx 5/4의 후보 정보를 직접 렌더링하는 기능입니다. 표준 GTK/Wayland 경로에서 동일한 후보 목록을 가져올 수 있는 것은 아닙니다. GTK 4의 X11 경로는 후보의 좌표 처리를 GTK module에 맡기기 때문에, `ibus`, `fcitx5`, `fcitx4`를 지정해도 직접 연결로 전환되지 않습니다. 후보는 키보드로 선택하며, 후보 영역의 클릭은 Pty로 보내지지 않습니다.
포커스를 잃으면 후보를 제거하며, 포커스가 복귀해도 이전 후보를 다시 표시하지 않습니다. 기본값인 AUTO는 설정과 실행 중인 서비스에서 직접 연결 대상을 선택합니다. GTK는 선택된 fcitx 모듈을 유지합니다. `ime-route`, `direct-backend`, `direct-selection`, `candidate-owner`, `candidate-reason`의 진단을 통해 실제 경로를 확인할 수 있습니다.
fcitx 5/4에서 CLIENT를 요구한 경우에도, 유효한 후보 알림을 받을 때까지 후보 소유자는 NONE이 됩니다. 4계열 터미널 내 후보는 조합 중인 텍스트와 후보를 하나로 묶은 문자열 패널입니다. 개별 후보 수는 알림되지 않으므로, 표시 중에도 `candidate-count=0`이 됩니다. 패널 표시 및 4계열 호환 서비스의 제약 사항은 [입력과 IME](./input-ime.md#입력-경로-선택)를 참조하십시오.

일반 데모는 앱이 소유한 편집 문서를 제공하지 않습니다. 따라서 IBus가 주변 문자열을 요청했을 때의 미대응 경고는 화면에 문자가 표시될 수 없다는 의미는 아닙니다. 편집 문서를 제공하는 방법과 입력 메서드의 제약은 [입력과 IME](./input-ime.md) 및 [환경별 대응](./reference/platform-support.md)에 기재되어 있습니다.

## 렌더링 방식과 배경 선택

`--renderer=name`는 자식 프로세스 지정의 `--`보다 앞에 배치합니다.

| 환경 | 지정 가능한 값 | auto 선택 |
| --- | --- | --- |
| X11 | `auto`, `x11`, `opengl` | 사용 가능한 ES/GL을 시도하고, 표준 렌더링으로 돌아감 |
| GTK 3/4 | `auto`, `cairo`, `opengl` | OpenGL을 우선하고, Cairo로 돌아감 |
| 네이티브 Wayland | `auto`, `wayland`, `opengl` | 생성 시 OpenGL이 UNAVAILABLE이면 표준 렌더링 |
| Win32 | `auto`, `win32`, `opengl`, `d3d11` | ES/GL을 시도하고, 표준 렌더링. 빌드 및 진단 설정에도 의존 |

`opengl`의 명시는 필수 지정이므로, 사용할 수 없으면 시작에 실패합니다. 네이티브 Wayland는 실행 중인 컨텍스트 장애로 인해 자동 전환되지 않습니다. GTK 위젯 라이브러리 자체의 기본값은 Cairo이며, 이 데모의 auto와는 다릅니다. GTK에서는 `BOXRIG_RENDERER_DEMO=1`로 Ctrl＋Shift＋F6/F7/F8에 의한 Cairo/OpenGL 우선/OpenGL 필수도 시험해 볼 수 있습니다.

다음은 터미널 배경을 투명하게 하고 그 배경 뒤에 반투명한 빨강을 배치하는 X11 예제입니다. OpenGL과 투명도를 합성할 수 있는 윈도우 환경이 필요합니다.

```sh
BOXRIG_BACKGROUND_OPACITY=0 BOXRIG_BACKGROUND_RGBA=255,0,0,128 \
    ./build/boxrig_term/x11/boxrig_term --renderer=opengl
```

배경 불투명도는 0~100%이며, RGBA는 각각 0~255입니다. `BOXRIG_BACKGROUND_IMAGE=cover/contain/stretch`는 내장된 격자무늬 배치를 시험하는 설정으로, 이미지 파일 이름은 받지 않습니다.

Ctrl＋`<`로 10% 낮추고, Ctrl＋`>`로 10% 높입니다. Ctrl＋Shift＋O는 100%와 직전의 반투명도 값을 전환하며, 처음에는 80%입니다. `<`와 `>`는 논리 기호이므로, 일반적인 배열에서는 Shift도 누릅니다.

배경 효과는 `BOXRIG_BACKGROUND_EFFECT=none/prefer/require`입니다. 기본값은 none이며, prefer는 사용할 수 없어도 계속 진행되고, require는 이용할 수 없으면 실패합니다. GTK의 임의 provider를 시험하려면 `make gtk-background-effects`로 생성한 `gtk3/boxrig_term_effects` 또는 `gtk4/boxrig_term_effects`를 사용합니다.
표준 바이너리와 OS의 조건은 [배경](./background.md)을 참조하십시오.

Win32의 `BOXRIG_TRANSPARENCY_MODE=background/window/opaque`는 배경만, 창 전체, 불투명을 선택합니다. 전체 투명도의 초기값은 `BOXRIG_WINDOW_OPACITY=1..100`이며, 기본값은 100입니다. 배경 투명도를 사용할 수 없는 경우에는 기본적으로 전체 투명도로 돌아갑니다. `BOXRIG_TRANSPARENCY_FALLBACK=opaque`는 그 대체를 금지합니다.
배경 0%부터는 완전히 투명해지지 않고 불투명 상태로 돌아갑니다.

## 실행 인수 및 환경 변수

| 설정 | 값·목적 |
| --- | --- |
| `-- command ...` | 지정된 자식 프로세스 실행 |
| `BOXRIG_TERM` | 기본값은 `xterm-256color`입니다. `xterm`도 지정할 수 있습니다. |
| `BOXRIG_ALLOW_NOTIFICATIONS` | `1`과 완전히 일치할 때에만 알림을 허용 |
| `BOXRIG_ALLOW_GRAPHICS_EXTERNAL` | `1`과 완전히 일치할 때에만 외부 이미지 데이터를 허용 |
| `BOXRIG_AUTO_URLS` | `0`으로 자동 URL 인식을 비활성화 |
| `BOXRIG_CONPTY` | Win32에서 `system`, `packaged-preferred`, `packaged-required` |
| `BOXRIG_CONPTY_DIRECTORY` | 함께 포함된 ConPTY의 절대 경로 |

자식 프로세스에는 24비트 컬러 지원을 나타내는 `COLORTERM=truecolor`를 전달합니다. 부모의 `COLORTERM`이 설정되지 않았거나, 빈 문자열이거나, 다른 값이어도 마찬가지입니다. 색 표시 선택에 사용하는 `NO_COLOR`나 `FORCE_COLOR`는 그대로 상속합니다.

Linux 알림에는 세션 D-Bus 알림 서비스를, Windows에는 Shell 알림 기능을 사용합니다. 빈도 제한 및 OSC 52의 환경 차이에 대해서는 [호스트 연동](./host-integration.md)과 [환경별 대응](./reference/platform-support.md)을 참조하십시오.

## 진단 및 종료

지정된 방식과 실제 방식은 시작 시 진단을 통해 확인합니다. `auto`라는 지정명만으로는 GPU 렌더링이 선택되었는지 판단할 수 없습니다. GPU·IME·ConPTY 조건은 [대응표](./reference/platform-support.md)에 정리해 두었습니다.

창을 닫으면 통신을 종료하고 자식 프로세스를 회수합니다. POSIX에서는 SIGHUP을, Win32에서는 launcher를 포함한 종료 처리를 수행합니다. Wine의 ConPTY에서 Ctrl+C가 셸의 종료로 처리된 경우에도, 상태를 잃는 별도의 셸을 자동으로 다시 생성하지 않습니다. 종료 시 동작은 [Win32 샘플 테스트](../../tests/win32/test_win32_sample.c)에서 확인할 수 있습니다.

ConPTY를 통한 VT 열의 재출력에 대해서는, [상류의 논의](https://github.com/microsoft/terminal/issues/1985)를 참조하십시오.

[문서 목차](./index.md)
