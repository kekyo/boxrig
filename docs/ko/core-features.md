# boxrig core의 기능과 크기를 조정하는

[English](../en/core-features.md) · [العربية](../ar/core-features.md) · [Español](../es/core-features.md) · [Français](../fr/core-features.md) · [हिन्दी](../hi/core-features.md) · [日本語](../ja/core-features.md) · 한국어 · [Português](../pt/core-features.md) · [Русский](../ru/core-features.md) · [简体中文](../zh-CN/core-features.md)

boxrig core에서는 애플리케이션에서 사용할 기능을 컴파일 시에 선택할 수 있습니다. 예를 들어, 데스크톱 터미널에서 유니코드 표시와 대체 화면을 사용하면서 이미지 처리만 제외하여 배포할 수 있습니다. 설정을 선택할 때는 실행 파일에 포함되는 코드와 상수의 크기, 터미널별로 확보해야 하는 메모리를 모두 비교하십시오.

## 필요한 기능에서 구성을 선택하세요

셀은 화면상의 문자와 표시 속성을 유지하는 단위입니다. 커서의 위치나 화면 전환 등은 통신 상대가 보내는 VT 제어 시퀀스로 지정합니다.

| 용도 | 빌드 시 지정 | 얻어지는 동작 및 크기에 미치는 영향 |
| --- | --- | --- |
| 대화형 터미널 | 기본 Unicode 셀 및 확장 VT 제어 | 전체 화면 앱의 대체 화면, 이미지, 검색 등을 사용할 수 있음 |
| 텍스트를 다루는 데스크톱 터미널 | `BOXRIG_FEATURE_KITTY_GRAPHICS=0` | Unicode 표시 및 대체 화면을 유지하고, Kitty 이미지 처리와 libpng를 링크 대상에서 제외함 |
| 터미널 출력을 화면에 표시하지 않고 검색하는 도구 | `BOXRIG_FEATURE_TEXT_MONITOR=0`, `BOXRIG_FEATURE_TEXT_RECOGNIZER=0` | 일반적인 문자열 검색을 사용하고, 모니터링 및 정규 표현식에 의한 인식에 사용하는 버퍼를 생략함 |
| 명령 출력을 색상으로 표시하는 로그 뷰어 | `BOXRIG_FEATURE_EXTENDED_VT=0` | Unicode 셀을 사용하고, 제어 시퀀스를 색상 지정이나 행 삭제 등 로그 표시에 사용하는 것으로 한정함 |
| ASCII와 16색으로 충분한 로그 표시 | `BOXRIG_FEATURE_COMPACT_CELLS=1` | 스크롤 기록이 없는 단일 화면을 사용하고, 1셀을 2바이트로 유지함 |

유니코드 셀은 문자의 묶음과 표시 폭을 유지합니다. 기본 설정에서는 예를 들어 `e`와 결합 악센트(U+0301)가 함께 1열, 한글 `가`(U+AC00)가 2열입니다. 화면상의 글리프는 렌더링 측이 글꼴에서 가져옵니다. [문자의 폭과 글꼴](./fonts-and-layout.md)

소형 셀의 2바이트는 ASCII 문자 1바이트와 전경·배경색 각 4비트에 사용합니다. 표시할 수 없는 Unicode 부호 위치는 1개당 1열의 `?`가 됩니다. 통신 채널에 사용하는 문자 인코딩과 셀 형식은 별도의 설정입니다. 표준 UTF-8로 다국어 문자열을 수신할 수 있으며, 다른 문자 인코딩을 사용하는 연결에는 변환기를 등록할 수 있습니다.[문자 인코딩 변환기의 연결](./encoding-hooks.md)

## 기능을 지정하여 SDK를 만들기

이미지를 다루지 않는 터미널용 정적 SDK를 만드는 예입니다. 소스 트리의 루트에서 실행하십시오. [빌드 준비](./building.md)

```sh
make install-core BUILD_DIR=build/text-terminal \
  CPPFLAGS='-DBOXRIG_FEATURE_KITTY_GRAPHICS=0' PREFIX="$PWD/build/text-sdk"
```

`build/text-sdk`에는 정적 라이브러리와 헤더가 포함됩니다. 라이브러리만 빌드하는 경우 동일한 `BUILD_DIR`와 `CPPFLAGS`로 `make core`을 실행하십시오.

소스의 `<boxrig/config.h>`에는 `#ifndef`로 기본값이 정의되어 있습니다. `CPPFLAGS`에서 사용할 수 있는 값은 정수 리터럴인 `0`과 `1`입니다. 배포 SDK에는 빌드 시의 값을 확정한 헤더가 포함되므로, 이용 측은 이 헤더와 동일한 SDK의 라이브러리를 사용합니다. 기능 판정은 `#if BOXRIG_FEATURE_ENCODING_HOOKS`과 같이 값으로 수행합니다. SDK와 모순되는 재정의는 컴파일 오류입니다. [설정 헤더](../../include/boxrig/config.h)

## 기능 정의 및 기본값

표의 이름에는 모두 `BOXRIG_FEATURE_`을 붙입니다. 오른쪽의 수치 열은 `COMPACT_CELLS=1`을 지정한 경우의 기본값입니다.

| 정의 | 유니코드 셀 | ASCII·16색 셀 | `1`로 사용 가능한 기능 |
| --- | ---: | ---: | --- |
| `COMPACT_CELLS` | 0 | 1 | ASCII와 16색을 유지하는, 스크롤 기록이 없는 단일 화면 |
| `EXTENDED_VT` | 1 | 0 | 확장 VT 제어 및 타이틀 등의 호스트 요청 |
| `LOG_CURSOR` | 0 | 0 | 로그 표시에 커서 이동·표시 전환 및 화면 소거를 추가합니다. 확장 VT 제어에는 표준으로 포함됩니다 |
| `ENCODING_HOOKS` | 1 | 1 | 터미널별로 외부 문자 인코딩 변환기를 등록 |
| `KITTY_GRAPHICS` | 1 | 0 | Kitty 이미지 전송 및 배치. libpng와 zlib 사용 |
| `TEXT_MONITOR` | 1 | 0 | 지정된 문자열의 출현을 모니터링 |
| `TEXT_RECOGNIZER` | 1 | 0 | 정규 표현식으로 터미널 상의 문자열을 인식 |
| `HISTORY_DEFLATE` | 1 | 0 | 스크롤 기록을 zlib로 압축 |
| `CHECKPOINT` | 1 | 0 | zlib를 사용하는 체크포인트로 터미널 상태를 저장 및 복원 |
| `ALT_SCREEN` | 1 | 0 | 메인 화면과는 별도로, 전체 화면 앱용 대체 화면을 확보 |

Unicode 구성에서는 각 기능을 개별적으로 선택할 수 있습니다. 예를 들어 `HISTORY_DEFLATE=0`이더라도, 생성 시 `scrollback_capacity`에 행 수를 지정하면 압축하지 않고 스크롤 기록을 유지할 수 있습니다. 모니터링 및 인식을 제외한 구성에서도 일반적인 문자열 검색은 유효합니다. 이미지, 스크롤 기록 압축, 체크포인트를 모두 제외하면 zlib에 대한 의존도도 사라집니다.

예를 들어 다음 명령으로, Unicode 문자와 열 너비, 외부 변환 훅을 유지하면서 제어 시퀀스를 로그용으로 좁힌 core를 만들 수 있습니다. 이는 다음 절의 표에서 용량을 비교한 구성 중 하나입니다.

```sh
flags='-DBOXRIG_FEATURE_EXTENDED_VT=0 -DBOXRIG_FEATURE_KITTY_GRAPHICS=0'
flags="$flags -DBOXRIG_FEATURE_TEXT_MONITOR=0 -DBOXRIG_FEATURE_TEXT_RECOGNIZER=0"
flags="$flags -DBOXRIG_FEATURE_HISTORY_DEFLATE=0 -DBOXRIG_FEATURE_CHECKPOINT=0"
make core BUILD_DIR=build/unicode-log CPPFLAGS="$flags -DBOXRIG_FEATURE_ALT_SCREEN=0"
```

소형 셀에서는 utf8proc, libpng, zlib를 생략할 수 있습니다. 이 구성과 조합될 수 있는 것은 `LOG_CURSOR`와 `ENCODING_HOOKS`입니다. 확장 VT나 위 표의 6가지 터미널 기능을 명시적으로 활성화하면 설정 헤더에서 오류가 발생합니다. 소형 구성의 공개 API에는 터미널 생성·리사이즈, 수신, 셀과 커서의 가져오기, 텍스트와 생바이트의 전송이 있습니다. 표준 UI나 키·붙여넣기 이벤트를 사용하는 앱은 Unicode 구성을 선택하십시오. [터미널의 공개 API](../../include/boxrig/terminal.h)

## 구성별 코드 크기 및 메모리 사용량

다음 표는 Linux x86-64, GCC 13.3.0, `-O2`에서 동일한 로그를 처리하는 C 드라이버를 정적 링크했을 때의 실측값입니다. 각 터미널은 80칼럼×24행, 스크롤 기록 0행으로 맞추었습니다. 코드와 읽기 전용 데이터는 링크 후 ELF의 섹션 크기이며, 힙은 터미널 생성 직후에 확보 중인 요청 바이트 수입니다.

| 구성 | 코드(`.text`) | 상수(`.rodata`) | 초기 힙 |
| --- | ---: | ---: | ---: |
| 기본 Unicode 터미널 | 435,168 B | 385,492 B | 5,287,962 B |
| Unicode 터미널, 이미지·감시·인식·스크롤 기록 압축·체크포인트·대체 화면 없음 | 131,646 B | 348,724 B | 1,226,544 B |
| 위와 동일한 Unicode 터미널에서 제어 시퀀스를 로그용으로 제한 | 123,278 B | 348,340 B | 160,920 B |
| ASCII 로그, 변환 훅 있음 | 15,167 B | 872 B | 4,848 B |
| ASCII 로그, 변환 훅 없음 | 11,614 B | 872 B | 4,768 B |

화면의 행 수와 열 수에 따라서도 힙 사용량은 달라집니다. 40열×15행에서는 ASCII·16색 셀 600개로 1,200바이트입니다. 이 터미널의 초기 힙은 훅 없이 1,984바이트, 있을 때는 2,064바이트였습니다. 여러 터미널을 동시에 여는 앱에서는 화면과 스크롤 기록의 메모리가 터미널마다 필요합니다. 애플리케이션 전체의 메모리를 추정할 때는 피크 시의 송수신 데이터, 변환기, 폰트, 렌더링 버퍼, 할당기의 관리 영역도 포함하십시오.
`make test-embedded-log`로 동일한 조건의 측정을 재현할 수 있습니다. [측정에 사용하는 드라이버](../../tests/measure_embedded_core.c)

## 로그에서 사용할 수 있는 제어 시퀀스

`EXTENDED_VT=0`에서는 복귀(CR), 줄바꿈(LF), 백스페이스(BS), 수평 탭(HT)을 처리합니다. 줄 끝에서 줄 바꿈하고, 화면 하단에서 스크롤합니다. 표의 `CSI`는 ESC 바이트(`0x1b`)와 `[`가 나란히 배치된 것입니다.

| 용도 | 지정 |
| --- | --- |
| 문자색·배경색 | `CSI … m`. 전경`30–37`, `90–97`, 배경`40–47`, `100–107`. `39`와 `49`로 각 색을 기본값으로 되돌리고, `0`으로 둘 다 되돌림 |
| 행 삭제 | `CSI 0 K`로 커서부터 행 끝까지, `CSI 1 K`로 행 시작부터 커서까지, `CSI 2 K`로 행 전체 |
| `LOG_CURSOR=1`에서의 위치 지정 | `CSI n A/B/C/D`로 상대 이동, `CSI n G`로 열 지정, `CSI row ; column H/f`로 행·열 지정. 행·열은 1부터 세기 |
| `LOG_CURSOR=1`에서의 표시·삭제 | `CSI ? 25 h/l`로 커서를 표시·비표시합니다. `CSI 0/1/2 J`로 커서부터 화면 끝까지, 화면 시작부터 커서까지, 화면 전체를 삭제합니다 |

예를 들어 `"\r\033[32mOK\033[K"`는 줄 시작 부분에 녹색 `OK`를 표시하고, 그 오른쪽에 남아 있는 이전 표시를 지웁니다. 제목 지정(OSC)이나 장치 제어 문자열(DCS)은 로그 표시에서는 종료까지 건너뜁니다. Unicode 구성에서의 Kitty 이미지는 `KITTY_GRAPHICS`로 선택하는 별도의 기능입니다. [일반 터미널이 처리하는 제어 시퀀스](./reference/terminal-sequences.md)

## ASCII 및 16색 로그 표시

UTF-8로 전달되는 영숫자 시리얼 로그를 표시하는 예입니다. ASCII·16색 셀을 선택하고, 외부 변환 훅을 생략한 SDK를 사용합니다.

```sh
sdk="$PWD/build/serial-sdk"
flags='-DBOXRIG_FEATURE_COMPACT_CELLS=1 -DBOXRIG_FEATURE_ENCODING_HOOKS=0'
make install-core BUILD_DIR=build/serial CPPFLAGS="$flags" PREFIX="$sdk"
cc -std=c99 -I"$sdk/include" tests/test_embedded_log.c \
  "$sdk/lib/libboxrig.a" -lm -o build/serial/log-demo
build/serial/log-demo
```

마지막 명령은 터미널에 로그를 보내고, 반전, 스크롤, 색상, 행말소 및 변경 범위를 검사한 후 `PASS`를 출력합니다.[로그를 보내는 C 드라이버](../../tests/test_embedded_log.c)

### 변경된 셀을 그리기

`boxrig_terminal_config_default()`로 초기값을 가져와 `columns`와 `rows`를 설정하여 터미널을 생성합니다. 소형 셀에서는 `scrollback_capacity`를 기본값인 `0`으로 설정하십시오. 수신한 바이트를 `boxrig_terminal_feed()`로 전달하고, 처리된 바이트 수를 확인한 후 다음 함수로 변경 범위를 그릴 수 있습니다. `paint`에는 지정된 위치에 문자와 배경색을 그리는 앱 측 함수를 전달합니다.

```c
#include <boxrig/terminal.h>

void draw_log(boxrig_terminal *terminal,
    void (*paint)(size_t row, size_t column, const boxrig_cell_view *cell))
{
    boxrig_dirty dirty;
    while (boxrig_terminal_take_dirty(terminal, &dirty)) {
        for (size_t i = 0; i < dirty.column_count; ++i) {
            size_t column = dirty.column + i;
            boxrig_cell_view cell;
            if (boxrig_terminal_get_cell(terminal, dirty.row, column, &cell) == BOXRIG_STATUS_OK)
                paint(dirty.row, column, &cell);
        }
    }
}
```

API에서 사용하는 행과 열의 시작은 0입니다. 소형 셀에서는 `cell.text[0]`이 ASCII 문자이며, `foreground.index`와 `background.index`는 0~15의 색 번호입니다. 삭제된 공백도 배경색으로 다시 칠해 주세요. 셀의 문자를 참조할 수 있는 것은 다음에 터미널을 변경할 때까지입니다.

ASCII·16색 셀을 사용하는 화면의 크기를 조정하면 왼쪽 위에서 겹치는 셀은 유지되고, 화면 전체가 다음 렌더링 대상이 됩니다. 앱에서 전체 재렌더링을 요청하려면 `boxrig_terminal_invalidate()`를 사용합니다. 커서가 겹치는 경우에는 `boxrig_terminal_get_cursor()`로 위치와 표시 상태를 가져오십시오. Arduino나 ESP-IDF에서 LovyanGFX를 사용하는 경우, [boxrig UI의 `draw()`](./platforms/lovyangfx.md)가 이 렌더링 처리를 담당합니다. [LVGL](https://github.com/lvgl/lvgl/) 등을 사용하여 직접 렌더링하는 경우에는 위의 `paint`에 해당하는 처리를 준비하십시오.

[문서 목차](./index.md)
