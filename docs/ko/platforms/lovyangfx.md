# LovyanGFX 화면에 boxrig의 터미널을 표시합니다

[English](../../en/platforms/lovyangfx.md) · [العربية](../../ar/platforms/lovyangfx.md) · [Español](../../es/platforms/lovyangfx.md) · [Français](../../fr/platforms/lovyangfx.md) · [हिन्दी](../../hi/platforms/lovyangfx.md) · [日本語](../../ja/platforms/lovyangfx.md) · 한국어 · [Português](../../pt/platforms/lovyangfx.md) · [Русский](../../ru/platforms/lovyangfx.md) · [简体中文](../../zh-CN/platforms/lovyangfx.md)

boxrig UI는 애플리케이션이 초기화한 [LovyanGFX](https://github.com/lovyan03/LovyanGFX/tree/1.3.1) 화면에 터미널을 표시합니다. Arduino와 ESP-IDF에서 동일한 렌더링 API를 사용할 수 있습니다. 로그 표시에는 Compact 버전을, 애플리케이션과 양방향으로 통신하는 터미널에는 VT 버전을 선택하십시오.

| 용도 | 컴팩트 버전 | VT 버전 |
| --- | --- | --- |
| 표시 | 인쇄 가능한 ASCII, 16색 | UTF-8, 256색 및 RGB 지정, 문자 장식, 대체 화면 |
| 표준 1셀 | 8×13픽셀 | 4×8픽셀. 초기화 시 변경 가능 |
| 320×240픽셀인 경우 | 40자리×18행. 하단 6픽셀은 표시 영역 외 | 80자리×30행 |
| 입출력 | 로그 기록, 커서 제어, 삭제 | 터미널 응답, 키, 붙여넣기, 포커스, 마우스 |
| Arduino용 설정 | 기본값 | `BOXRIG_VT=1` |
| 스케치 예시 | `BoxrigWrover` | `BoxrigVT`, [`BoxrigScroll`](#시리얼-모니터에서-조작을-시도해-보기), `BoxrigGraphics` |

어떤 구성에서도 `#include <boxrig.h>`을 사용합니다. 스케치와 함께 소스를 컴파일하므로, 동일한 라이브러리를 사용하면서 프로젝트별로 기능을 선택할 수 있습니다. [Kitty graphics](#vt-버전에서-이미지를-표시하기)를 사용하는 경우 VT와 이미지 처리를 모두 활성화하십시오.

컴팩트 버전은 ASCII 이외의 기호 위치를 하나씩 `?`로 표시합니다. VT 버전은 결합 문자 및 전각 문자의 폭을 해석합니다. 내장 폰트에는 ASCII, 선, 블록, 점자 패턴이 있습니다. 필요한 글리프는 애플리케이션에서 추가할 수 있습니다.

## 화면을 준비하기

렌더링 대상에는 `lgfx::LGFXBase`를 사용할 수 있는 디바이스 또는 생성된 메모리 화면(`LGFX_Sprite`)을 전달합니다. 배선, 패널, 통신 속도, 회전, 백라이트는 [LovyanGFX 설정 예시](https://github.com/lovyan03/LovyanGFX/blob/1.3.1/examples/HowToUse/2_user_setting/2_user_setting.ino)에 따라 설정하십시오. 화면의 초기화와 수명은 애플리케이션이 관리합니다.

샘플의 `WroverKit.h`는 실기 테스트에 사용한 ESP-WROVER-KIT 전용입니다. 이 기판은 [생산을 종료](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/eol/eol-boards.html)했습니다. boxrig에서는 특정 기종의 구매를 권장하지 않습니다. 보유하신 기종에서는 화면 초기화 처리를 대체해 주십시오.

검증기에서는 LCD 데이터와 명령을 전환하는 데 사용하는 GPIO21을 [microSD 감지 단자와 공용](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp-wrover-kit/user_guide.html)으로 합니다. 카드를 빼고 나서 시작하십시오. 시작 시 GPIO21이 LOW이면 샘플은 초기화를 중단합니다.

## Arduino IDE에서 샘플 실행하기

1. 보드 관리자에서 대상 보드의 개발 환경을 준비합니다.
2. 라이브러리 관리자에 등록한 후 `boxrig`를 검색하고, 종속되는 LovyanGFX와 함께 설치합니다. 수동으로 도입하는 경우 LovyanGFX 1.3.1 이상을 준비하고, [boxrig의 릴리스](https://github.com/kekyo/boxrig/releases)에서 `boxrig-<version>-arduino.zip`을 가져와 "스케치" → "라이브러리를 포함" → ".ZIP 형식의 라이브러리를 설치"에서 선택합니다.
3. 「파일」→「스케치 예제」에서 `BoxrigWrover`, `BoxrigVT`, `BoxrigGraphics` 중 하나를 열고, 화면 설정을 확인한 후 기록합니다.
4. `BoxrigGraphics`는 실행되면 풍경과 애니메이션을 표시합니다. 다른 2가지 예에서는 시리얼 모니터를 115,200 bps로, 줄 끝을 CR과 LF로 설정한 뒤 `Hello boxrig`을 전송합니다. LCD의 커서 위치에 문자가 나타납니다. `BoxrigVT`의 실행 화면에는 글리프를 추가한 `é`와 `字`도 표시됩니다.

ESP32에서는 스케치와 같은 폴더에 있는 `build_opt.h`에 컴파일러 인수를 작성합니다. Compact는 설정이 필요 없습니다. VT만 사용할 경우 첫 번째 줄을, 이미지도 표시할 경우 두 줄 모두를 사용합니다. 각 스케치 예제에는 필요한 설정을 함께 포함하고 있습니다.

```text
-DBOXRIG_VT=1
-DBOXRIG_KITTY_GRAPHICS=1
```

[Arduino에서는 스케치와 라이브러리를 개별적으로 컴파일](https://docs.arduino.cc/arduino-cli/sketch-build-process/)하기 때문에, `.ino`에만 작성한 `#define`은 라이브러리에 전달되지 않습니다. `build_opt.h`를 C와 C++ 모두에 적용하는 것은 [Espressif의 보드 환경](https://github.com/espressif/arduino-esp32/blob/3.3.7/platform.txt)의 기능입니다. 다른 환경에서는 다음과 같은 PlatformIO 설정 등을 통해 프로젝트 전체에 동일한 값을 전달하십시오.

## PlatformIO에서 사용하기

Arduino 환경에서는 [`lib_deps`](https://docs.platformio.org/en/latest/projectconf/sections/env/options/library/lib_deps.html)로 라이브러리를, `build_flags`로 기능을 선택합니다. 다음은 PlatformIO Registry에 공개한 후 이미지 지원 VT를 사용하는 예입니다. `board`는 대상 보드에 맞게 변경하십시오. PlatformIO는 LovyanGFX도 가져옵니다.

```ini
[env:console]
platform = espressif32
framework = arduino
board = esp-wrover-kit
monitor_speed = 115200
lib_deps = kekyo/boxrig@^1.0.0
build_flags =
    -DBOXRIG_VT=1
    -DBOXRIG_KITTY_GRAPHICS=1
```

ZIP을 사용하는 경우 프로젝트 바로 아래에 `boxrig.zip`로 저장하고, `lib_deps = file://boxrig.zip`로 변경합니다. Compact에서는 `build_flags`를 생략하며, 이미지를 사용하지 않는 VT에서는 `-DBOXRIG_VT=1`만 지정합니다. 스케치 예제를 사용할 때는 `.ino`와 헤더를 `src/`에 복사하고, `pio run -e console -t upload`를 실행하십시오.

## ESP-IDF에서 사용하기

Arduino는 필요하지 않습니다. 애플리케이션의 `main/idf_component.yml`에 사용하려는 버전의 태그를 지정합니다. [IDF Component Manager](https://docs.espressif.com/projects/idf-component-manager/en/latest/reference/manifest_file.html#component-dependencies)가 boxrig와 LovyanGFX 1.3.1을 가져오고, 해결된 커밋을 `dependencies.lock`에 기록합니다.

```yaml
dependencies:
  boxrig:
    git: https://github.com/kekyo/boxrig-artifacts.git
    version: "1.0.0"
```

새로 매니페스트를 추가한 경우 `idf.py reconfigure`을 실행합니다. 기본값은 Compact입니다. `idf.py menuconfig`의 "Component config" → "boxrig"에서 VT나 이미지를 선택한 후, `idf.py build`을 실행해 주세요. 첫 빌드 전에 [`sdkconfig.defaults`](https://docs.espressif.com/projects/esp-idf/en/stable/esp32/api-guides/build-system.html#custom-sdkconfig-defaults)에서 지정할 수도 있습니다.

```ini
CONFIG_BOXRIG_VT=y
CONFIG_BOXRIG_KITTY_GRAPHICS=y
```

PlatformIO의 ESP-IDF 환경에서는 `[platformio]`에서 `src_dir = main`을 지정하고, 대상 환경에서 `framework = espidf`를 선택합니다. 동일한 매니페스트와 설정 파일을 사용할 수 있습니다. `lib_deps`에 LovyanGFX를 추가할 필요는 없습니다.

리포지토리 바로 아래에서 다음 명령을 실행하면, 검증기용의 [PlatformIO 프로젝트](https://docs.platformio.org/en/latest/frameworks/espidf.html)를 빌드할 수 있습니다. 쓰기 시에는 실행하고자 하는 환경을 하나 선택하여 `-t upload`을 붙여 주세요.

```sh
pio run -d examples/esp_wrover_idf -e lcd
pio run -d examples/esp_wrover_idf -e uart
pio run -d examples/esp_wrover_idf -e wifi
```

`lcd`는 Compact 버전에서 54개 화면을 순차적으로 표시하고, 읽어온 결과를 115,200 bps로 출력합니다. `uart`는 2 Mbps, 흐름 제어가 없는 VT 터미널입니다. `wifi`는 USB로부터 연결 설정을 받아, TCP의 8023번 포트에서 대기하는 VT 터미널입니다. 검증기에서는 둘 다 JP14를 제거합니다. 통신 절차는 [notcurses-demo의 예](https://github.com/kekyo/boxrig/blob/main/docs/ja/platforms/wrover-notcurses.md)를 참조하십시오.

## 터미널 생성

다음 예제는 Compact 버전에서 화면 상단의 26픽셀을 다른 표시로 남겨 둡니다. Arduino에서는 `Print`의 `print()`와 `println()`도 사용할 수 있습니다.

```cpp
#include <boxrig.h>

static Boxrig logView;

static bool startLog(lgfx::LGFXBase &display)
{
    BoxrigConfig config;
    config.y = 26;
    if (logView.begin(display, config) != BOXRIG_STATUS_OK) return false;
    const uint8_t text[] = "\033[92m[OK]\033[0m Ready\r\n";
    if (logView.write(text, sizeof(text) - 1) != sizeof(text) - 1) return false;
    return logView.draw() == BOXRIG_STATUS_OK;
}
```

`write(data, length)`의 반환값은 처리된 바이트 수입니다. UTF-8이나 제어 시퀀스가 여러 번의 쓰기로 나뉘어도 이어지는 부분을 해석합니다. `columns()`와 `rows()`로 결정된 자릿수와 행 수를 가져올 수 있습니다.

| `BoxrigConfig` 항목 | 기본값 | 동작 |
| --- | --- | --- |
| `x`, `y` | 0, 0 | 회전 후 화면 왼쪽 상단으로부터의 거리를 픽셀 단위로 지정합니다. |
| `columns`, `rows` | 0, 0 | 0인 항목은 남은 너비 또는 높이에 맞는 문자 수를 사용합니다. 소수점 이하 픽셀은 재기입하지 않습니다. |
| `dma` | `true` | DMA 전송 중에도 또 다른 행 버퍼에 렌더링합니다. `false`이면 하나로 동기 전송합니다. |
| `mergeGap` | Compact는 0, VT는 1 | 같은 행의 변경된 부분을 묶어 전송할 때, 그 사이에 포함해도 되는 변경되지 않은 셀의 상한을 지정합니다. |
| `cellWidth`, `cellHeight` | 4, 8 | VT 버전에서 1셀의 너비와 높이를 픽셀 단위로 지정합니다. 둘 다 1 이상입니다. |

예를 들어 첫 번째 셀과 세 번째 셀을 업데이트할 때, `mergeGap = 0`이면 전송은 2회입니다. `mergeGap = 1`이면 두 번째 셀까지 포함하여 1회에 보냅니다. 글리프를 추가한 경우와 표준이 아닌 셀 크기에서는 변경 범위를 행마다 다시 그리기 때문에 `mergeGap`를 사용하지 않습니다.

## 재렌더링과 메모리

`draw()`는 변경 사항을 화면에 반영하고, 전송이 완료된 후에 반환합니다. 화면과 터미널에 대한 접근은 순서대로 수행하십시오. 다른 처리가 같은 영역에 그린 경우에는 `invalidate()` 후에 `draw()`를 호출하십시오. 화면 회전이나 터미널 크기를 변경하는 경우에는 `end()`로 터미널을 해제한 후 다시 생성하십시오. 다시 생성하면 표시 내용은 초기 상태로 돌아갑니다.

| `begin()`의 반환값 | 의미 |
| --- | --- |
| `BOXRIG_STATUS_OK` | 터미널을 사용할 수 있습니다. |
| `BOXRIG_STATUS_INVALID_ARGUMENT` | 표시 범위, 셀 크기, 용량 지정을 확인하십시오. |
| `BOXRIG_STATUS_OUT_OF_MEMORY` | 메모리가 부족합니다. |
| `BOXRIG_STATUS_LIMIT_EXCEEDED` | 지정한 크기가 처리할 수 있는 상한을 초과하고 있습니다. |
| `BOXRIG_STATUS_BUSY` | 이미 터미널을 생성하고 있습니다. |

Compact 버전의 40자리×18행에서는 셀과 렌더링 캐시가 각각 1,440바이트입니다. RGB565의 행 버퍼에는 하나당 자리 수 × 셀 너비 × 셀 높이 × 2바이트를 사용합니다. Compact 버전의 40자리라면 8,320바이트, VT 버전의 표준 80자리라면 5,120바이트입니다. 별도로 터미널의 관리 정보와 LovyanGFX의 메모리가 필요합니다. 메모리에 여유가 없는 경우 `config.dma = false`을 지정하거나, 자리 수를 줄이십시오.

VT 버전에서는 `BoxrigConfig::limits`로 다음 상한을 조정할 수 있습니다. 실제로 확보되는 양은 입력에 따라 달라집니다.

| 항목 | 기본값 | 용도 |
| --- | ---: | --- |
| `scrollbackRows` | 0행 | 일반 화면의 스크롤 기록 |
| `controlStringBytes` | 4,096바이트, 이미지 지원 버전은 5,122바이트 | 제어 문자열 1건 |
| `outputBytes` | 16,384바이트 | 터미널 응답과 입력 이벤트의 합계 |
| `hyperlinkBytes` | 4,096바이트 | 링크 대상과 식별자의 합계 |
| `hostItems`, `hostPayloadBytes` | 16건, 4,096바이트 | 애플리케이션에 전달하는 이벤트와 요청 |
| `clipboardBytes` | 0바이트 | 클립보드 작업 1건 |
| `notificationBytes`, `pendingNotifications` | 0바이트, 0건 | 알림 1건의 데이터와 미완료 알림 수 |

스크롤 기록, 클립보드, 알림은 0으로 비활성화됩니다. 알림의 2개 항목은 동시에 설정하십시오. 표의 다른 항목에는 양의 값을 지정하십시오. 출력 상한은 응답이나 입력 1건을 담을 수 있는 크기로 하십시오. 스크롤 기록 압축, 체크포인트 등 내장용 빌드에서 생략된 기능은 용량을 늘려도 사용할 수 없습니다.

## VT 버전에서 이미지를 표시하기

[Kitty graphics](https://sw.kovidgoyal.net/kitty/graphics-protocol/)를 사용하면 터미널에 RGB, RGBA, PNG 이미지를 보낼 수 있습니다. 이미지의 등록 및 표시, 삭제, 중첩 순서, 투명도, 확대/축소, 잘라내기, 상대 배치, Unicode 대체 문자를 사용한 배치, 애니메이션을 지원합니다. 데이터를 터미널로 직접 보내는 방식을 사용하십시오. zlib 압축도 지원합니다. 호스트의 파일이나 공유 메모리를 참조하는 전송은 무효입니다.

통합 버전의 `boxrig/examples/BoxrigGraphics`에 단독 데모가 수록되어 있습니다. 외부 폰트, SD 카드, 네트워크는 필요하지 않습니다. 오른쪽 상단에 하늘색 마커, 중앙에 2배로 확대된 풍경, 오른쪽 하단에 빨강, 초록, 파랑으로 전환되는 직사각형이 나타납니다. ESP-WROVER-KIT에서의 표시는 기술 데모입니다. 동영상의 재생 속도는 전송량이나 기기의 성능에 좌우됩니다.

리포지토리에서 시험하는 경우, 다음 명령으로 필요한 라이브러리를 가져온 뒤, 사용할 환경을 빌드하십시오.

```sh
git submodule update --init deps/utf8proc deps/libpng deps/zlib
pio run -e esp-wrover-kit-graphics
pio run -e esp-wrover-kit-graphics-wifi
pio run -d examples/esp_wrover_idf -e graphics-wifi
```

Arduino에서는 `BOXRIG_VT=1`과 `BOXRIG_KITTY_GRAPHICS=1`을 지정합니다. ESP-IDF에서는 `CONFIG_BOXRIG_VT=y`와 `CONFIG_BOXRIG_KITTY_GRAPHICS=y`를 사용합니다.

이미지 지원 버전에서도 이미지와 관련된 6개 항목의 기본값은 모두 0입니다. 이 상태에서는 이미지 조회에 응답하지 않습니다. 정지 이미지를 활성화하려면 처음 4개 항목에 모두 양수 값을 지정하십시오. 다음 예에서는 초기화된 화면 `display`에 Wi-Fi 데모와 동일한 상한으로 터미널을 생성합니다.

```cpp
static Boxrig vt;
BoxrigConfig config;
config.limits.graphicsStorageBytes = 1024 * 1024;
config.limits.graphicsDecodeBytes = 1024 * 1024;
config.limits.graphicsImages = 8;
config.limits.graphicsPlacements = 16;
const auto status = vt.begin(display, config);
```

| 설정 | 제한할 양 |
| --- | --- |
| `graphicsStorageBytes` | 보관하는 모든 이미지의 RGBA 픽셀 총 바이트 수 |
| `graphicsDecodeBytes` | 1건의 전송에 대한 복호에 사용할 수 있는 바이트 수 |
| `graphicsImages` | 등록할 수 있는 이미지의 개수 |
| `graphicsPlacements` | 이미지의 배치 수. 대체 문자로 인해 발생하는 표시 위치는 별도로 셉니다 |
| `graphicsAnimationBytes` | 추가 프레임을 보관하는 데 필요한 바이트 수 |
| `graphicsFrames` | 추가 프레임 수 |

애니메이션을 사용하는 경우 마지막 2개 항목에도 양의 값을 지정하고, [입력이 없는 동안에도 표시를 업데이트](#vt-버전의-화면을-업데이트합니다)하십시오. 이미지 전송에는 헤더와 데이터를 합쳐 최대 5,122바이트인 제어 문자열을 사용합니다. 이미지가 유효할 때 `controlStringBytes`가 이보다 작으면, `begin()`은 `BOXRIG_STATUS_INVALID_ARGUMENT`을 반환합니다.

320×240픽셀의 이미지를 1장 보유하려면 PNG 파일 크기와 관계없이 300 KiB가 필요합니다. 상한분을 시작 시 일괄 확보하지는 않습니다. 등록된 이미지 외에도 복호 중인 데이터, 배치 관리 영역, 렌더링용 버퍼가 필요합니다. Unicode 대체 문자를 사용하는 가상 배치를 등록하면, 검증기의 80자리 30행에서 관리용으로 약 338 KiB를 추가로 사용합니다. 용량을 초과한 경우의 응답 및 이미지 교체는 [터미널 내의 이미지 표시](https://github.com/kekyo/boxrig/blob/main/docs/ja/reference/graphics.md)를 참조하십시오.

## VT 버전에서 스크롤 기록을 따라가고, 문자를 선택합니다

화면에서 위로 스크롤된 줄을 저장하여 나중에 표시하는 기능을 스크롤백이라고 합니다. 스크롤 기록의 표시와 문자 선택은 독립된 기능입니다. 예를 들어, 스크롤 기록을 저장하지 않고 현재 화면만에서 문자를 복사할 수 있습니다.

### 빌드 시 기능 선택

| 매크로 | 기본값 | 1로 설정하면 사용 가능한 기능 |
| --- | ---: | --- |
| `BOXRIG_LGFX_SCROLLBACK` | 0 | 스크롤 기록의 표시 위치 변경 및 스크롤 바 |
| `BOXRIG_LGFX_SELECTION` | 0 | 일반 선택, 직사각형 선택, 검색 결과 강조 표시, UTF-8로 복사 |

PlatformIO에서는 대상 환경에 다음 [빌드 플래그](https://docs.platformio.org/en/latest/projectconf/sections/env/options/build/build_flags.html)를 추가합니다. 사용하는 기능의 줄만 남겨 주세요.

```ini
build_flags =
    -DBOXRIG_VT=1
    -DBOXRIG_LGFX_SCROLLBACK=1
    -DBOXRIG_LGFX_SELECTION=1
```

ESP32의 Arduino IDE에서는 위의 `-D`로 시작하는 줄을 `build_opt.h`에 작성합니다. ESP-IDF에서는 `CONFIG_BOXRIG_VT=y`를 지정하고, 필요에 따라 `CONFIG_BOXRIG_LGFX_SCROLLBACK=y`와 `CONFIG_BOXRIG_LGFX_SELECTION=y`를 추가합니다.

### 터미널별로 용량을 결정하기

`begin()`에 전달하는 `BoxrigConfig`에서 사용 가능한 메모리에 맞춰 상한을 결정합니다. 다음 수치는 `BoxrigScroll`의 설정 예입니다.

```cpp
BoxrigConfig config;
config.limits.scrollbackRows = 12;
#if BOXRIG_LGFX_SCROLLBACK
config.scrollbarWidth = 4;
#endif
#if BOXRIG_LGFX_SELECTION
config.limits.selectionRows = 8;
config.limits.copyBytes = 256;
#endif
```

| 항목 | 기본값 | 상한 및 동작 |
| --- | ---: | --- |
| `limits.scrollbackRows` | 0 | 일반 화면에서 유지하는 행 수입니다. 0이면 저장하지 않습니다. 표시 기능을 포함하지 않아도 core의 스크롤 기록은 설정할 수 있습니다 |
| `scrollbarWidth` | 0 | 문자 영역 오른쪽에 확보하는 너비입니다. 0이면 표시되지 않으며, 최대 1셀 분입니다. 자릿수를 자동으로 결정할 때는 이 너비를 먼저 빼줍니다 |
| `limits.selectionRows` | 0 | 동시에 선택할 수 있는 행 수입니다. 0이면 화면의 행 수가 상한입니다. 접힌 행은 별도로 세어집니다 |
| `limits.copyBytes` | 4,096 | 줄 바꿈을 포함한 복사 결과의 바이트 수입니다. 0이면 복사를 비활성화합니다 |

선택 영역을 확장할 때 필요한 관리 영역은 최대 선택 행 수 × `sizeof(boxrig_text_snapshot_row_range)`입니다. 선택을 해제하면 이 영역을 해제합니다. 복사에는 별도로 문자열과 위치 정보를 유지하는 메모리가 필요합니다. 행 수나 바이트 수가 상한을 초과하면 `BOXRIG_STATUS_LIMIT_EXCEEDED`을 반환합니다. 원래 선택은 그대로 남고, 중간까지의 복사는 반환하지 않습니다.

### 표시 위치와 선택 영역을 변경하기

다음 표의 `vt`는 초기화된 터미널입니다.

| 작업 | 호출 |
| --- | --- |
| 1줄 앞, 1줄 뒤로 이동 | `vt.scrollBy(1)`, `vt.scrollBy(-1)` |
| 유지하고 있는 가장 오래된 줄까지 이동 | `vt.scrollTo(vt.historyRows())` |
| 최신 출력으로 돌아가기 | `vt.scrollTo(0)` |
| 최신 표시부터 거슬러 올라간 줄 수를 가져오기 | `vt.scrollOffset()` |

대체 화면에서는 스크롤 기록으로 이동할 수 없습니다. 스크롤 기록을 보고 있는 동안에도 터미널은 입력을 처리하고, 최신 커서 위치를 응답합니다.

`vt.beginSelection(row, column)`로 선택을 시작하고, `vt.extendSelection(row, column)`로 종점을 이동합니다. 행과 칸의 원점은 현재 화면의 왼쪽 위(0행 0칸)입니다. 시작점과 종점의 문자도 선택 영역에 포함됩니다. 전각 문자는 어느 칸에 닿아도 문자 전체를 선택합니다. 직사각형 선택에서는 `beginSelection`의 3번째 인수를 `true`로 설정하십시오. 스크롤 기록으로 이동한 후 종점을 지정할 수도 있습니다.

core의 문자열 검색으로 얻은 `boxrig_text_search_result`를 `vt.selectMatch(result)`에 전달하면 해당 일치 범위가 선택됩니다. 표시 위치는 변경되지 않습니다. `vt.clearSelection()`로 해제할 수 있습니다. 표시 위치나 선택을 변경한 경우 `vt.draw()`를 호출하십시오. 선택한 행의 내용이 변경되었을 때, 스크롤 기록에서 사라졌을 때, 일반 화면과 대체 화면이 전환되었을 때는 선택이 해제됩니다.

`vt.copySelection(&copy)`로 가져온 문자열은 선택을 해제한 후에도 유효합니다. 일반 선택에서는 자동 줄바꿈을 연결하고, 직사각형 선택에서는 공백을 유지한 채 각 줄을 LF로 구분합니다. 복사 대상은 애플리케이션이 선택할 수 있습니다. 다음 예는 시리얼로 출력하는 경우의 코드입니다.

```cpp
boxrig_text_snapshot *copy = nullptr;
if (vt.copySelection(&copy) == BOXRIG_STATUS_OK) {
    size_t length;
    const auto *bytes = boxrig_text_snapshot_data(copy, &length);
    if (length) Serial.write(bytes, length);
    boxrig_text_snapshot_destroy(copy);
}
```

### 시리얼 모니터에서 조작을 시도해 보기

두 기능을 활성화한 `BoxrigScroll`을 엽니다. 리포지토리의 검증기용 설정에서는 `pio run -e esp-wrover-kit-scroll -t upload`로 작성할 수 있습니다. 시리얼 모니터를 115,200 bps로 설정하고, `h`, `r`, `c` 순서로 보내 주세요. 검증기에서는 맨 앞으로 돌아가서, 줄 번호 `02`, `03`, `04`를 사각형으로 선택한 뒤, 3줄로 나누어 출력합니다.

`u`와 `d`로 각각 한 줄씩 이동하며, `l`로 최신 출력으로 돌아갑니다. `s`는 일반 선택, `r`은 직사각형 선택, `e`는 현재 표시의 4행까지 선택을 확장, `c`는 복사, `x`는 취소입니다.

## VT 버전의 화면을 업데이트합니다

`advanceTime(ms)`에는 시작 시점 등을 기준으로 단조 증가하는 밀리초를 전달합니다. 입력이 없을 때도 `nextDeadline(deadline)`가 `true`를 반환하면, 그 시각에 `advanceTime(ms, &redraw)`을 호출합니다. `redraw`가 참이면 `draw()`로 표시를 업데이트하십시오. 시각을 전달하는 처리는 애플리케이션의 이벤트 루프에 포함할 수 있습니다.

- 일반 문자 깜박임과 깜박이는 커서는 500밀리초마다, 고속 깜박임은 150밀리초마다 표시가 전환됩니다. 동기 업데이트 중에는 렌더링을 보류하고, 종료 지시 또는 만료 시 재개합니다.
- 밝은 색, 굵은 글씨, 기울임꼴, 반전, 숨김, 취소선, 색이 지정된 밑줄을 지원합니다. 밑줄은 단일선, 이중선, 파선, 점선, 파점선입니다. 커서는 블록, 밑줄, 세로막대 중에서 선택할 수 있습니다.
- 4픽셀 폭에서는 선의 굵기나 분수 폭을 근사합니다. 예를 들어 오른쪽 끝의 8분의 1을 채우는 `▕`에는 1픽셀을 사용합니다. LCD로 전송할 때는 색상을 적색 5비트, 녹색 6비트, 청색 5비트로 변환합니다.

### 글리프 추가

`BoxrigVT/SampleGlyphs.h`에는 결합 악센트가 붙은 `e`, `é`, 2자리 폭의 `字`을 그리는 예가 있습니다. `begin()` 전에 `config.glyph = sample_glyph`를 지정하십시오. 필요하면 `glyphContext`에 애플리케이션의 데이터를 전달하여 `end()`까지 유효하게 유지하십시오.

함수는 `boxrig_render_cell`을 통해 결합 문자를 포함한 UTF-8 바이트 시퀀스, 바이트 수, 문자가 차지하는 열 수와 문자 속성을 받습니다. 픽셀은 왼쪽 위부터 행 단위로 나열되며 픽셀당 1바이트입니다. 너비는 셀 너비에 열 수를 곱한 값입니다. UI가 0으로 초기화한 영역에서 글자에 해당하는 픽셀을 1로 설정한 뒤 `true`를 반환하세요. `false`를 반환하면 UI는 전달받은 문자열의 첫 번째 코드 포인트를 내장 글꼴로 그립니다. 글꼴에 없는 문자는 `?`로 대체합니다. 내장 글리프의 크기를 셀에 맞춰 조절해도 문자가 차지하는 열 수는 그대로입니다.

문자열과 픽셀 영역은 함수가 실행 중일 때만 참조할 수 있습니다. 해제는 UI가 수행합니다. 함수 내에서 터미널을 변경하지 마십시오.

### 터미널 응답과 입력을 보내기

`drainOutput(stream)`는 터미널 응답과 입력을 발생 순서대로 보냅니다. `stream.write(data, length)`은 전송할 수 있었던 바이트 수를 반환하십시오. 0이면 미전송분을 남긴 채 `BOXRIG_STATUS_WOULD_BLOCK`를 반환합니다. 전송 가능해졌을 때 다시 호출합니다. 수신한 데이터를 `write()`가 일부만 처리했더라도, 출력을 보낸 후 미처리분만을 전달하십시오.

입력 장치는 애플리케이션 측에서 초기화합니다. 다음 작업은 장치가 없어도 시도할 수 있습니다. `vt`는 초기화된 `Boxrig`입니다. 키 입력에는 연결 대상이 선택한 일반 형식 또는 Kitty 키보드 형식을 사용합니다.

```cpp
boxrig_key_event key{};
key.key = BOXRIG_KEY_UP;
vt.sendKey(key);
vt.sendPaste({BOXRIG_PASTE_BEGIN, nullptr, 0});
vt.sendPaste({BOXRIG_PASTE_CHUNK, "hello", 5});
vt.sendPaste({BOXRIG_PASTE_END, nullptr, 0});
vt.sendFocus(true);

boxrig_mouse_event tap{};
tap.button = BOXRIG_MOUSE_BUTTON_LEFT;
vt.sendPointer(12, 24, tap);
tap.action = BOXRIG_MOUSE_RELEASE;
vt.sendPointer(12, 24, tap);
```

실제 전송 시에는 각 반환값을 확인하고, `BOXRIG_STATUS_WOULD_BLOCK`이면 출력을 보낸 후 동일한 작업을 다시 시도합니다. 붙여넣기의 각 조각은 UTF-8 문자 경계로 구분해 주세요. 포커스와 마우스 보고에는 연결 대상의 요청이 필요합니다.

`sendPointer()`는 회전 후의 픽셀 좌표에서 표시 시작 위치를 빼고, 셀 크기로 나누어 열과 행을 구합니다. 범위를 벗어나면 `BOXRIG_STATUS_INVALID_ARGUMENT`을 반환합니다. 터미널 내의 픽셀과 셀 좌표가 이미 알려져 있다면 `sendMouse()`에 전달하십시오.

### 애플리케이션에서 이벤트를 받기

`config.hostObserver`에 함수를 지정하면, `drainOutput()`가 벨, 제목, 작업 디렉터리, 화면 크기 변경 요청 등을 알립니다. 다음 설정을 `begin()`에 전달하면, 벨 횟수, 제목과 작업 디렉터리의 바이트 수, 요청된 화면 크기를 기록할 수 있습니다.

```cpp
struct Observed {
    unsigned bells = 0;
    size_t titleBytes = 0;
    size_t directoryBytes = 0;
    boxrig_grid_size_request requested{};
};
static Observed state;
BoxrigConfig config;
config.hostContext = &state;
config.hostObserver = [](void *context, const boxrig_host_item &item) {
    auto &seen = *static_cast<Observed *>(context);
    switch (item.type) {
    case BOXRIG_HOST_ITEM_BELL: ++seen.bells; break;
    case BOXRIG_HOST_ITEM_TITLE: seen.titleBytes = item.payload_length; break;
    case BOXRIG_HOST_ITEM_WORKING_DIRECTORY: seen.directoryBytes = item.payload_length; break;
    case BOXRIG_HOST_ITEM_GRID_RESIZE: seen.requested = item.grid_resize; break;
    default: break;
    }
};
```

`hostContext`에는 `end()`를 호출할 때까지 참조할 수 있는 데이터를 지정하세요. 제목(OSC 0, 1, 2)과 작업 디렉터리(OSC 7)의 내용은 `item.payload`에서 시작하며 길이는 `item.payload_length`바이트입니다. 콜백을 실행하는 동안 알림에서 필요한 부분만 복사하고 터미널은 수정하지 마세요. `request_id`가 0이면 응답이 필요하지 않습니다. 0이 아닌 요청은 콜백 등록 여부와 관계없이 UI가 `BOXRIG_HOST_REQUEST_UNAVAILABLE`로 완료합니다. 화면 크기 변경이나 클립보드 조작은 자동으로 수행하지 않습니다.

링크 목적지는 `boxrig_terminal_get_cell(vt.terminal(), row, column, &cell)`로 얻은 `boxrig_cell_view`의 `hyperlink_uri`와 `hyperlink_uri_length`로 확인할 수 있습니다. UI는 링크를 열지 않습니다. `terminal()`에서 참조한 core의 소멸, 크기 변경, 변경 범위 추출은 UI에 맡기십시오.

## 검증한 환경

실기에서 검증한 것은 ILI9341이 탑재된 ESP-WROVER-KIT입니다. LovyanGFX 1.3.1과 Arduino ESP32 2.0.17 또는 ESP-IDF 6.0을 사용했습니다. [LovyanGFX의 설정](https://github.com/lovyan03/LovyanGFX/blob/1.3.1/src/lgfx/v1_autodetect/LGFX_AutoDetect_ESP32_all.hpp#L3013-L3039)에 맞춰 LCD의 쓰기는 40 MHz, 읽기는 20 MHz입니다. 이 설정은 [ILI9341의 사양서의 18.3.4절](https://cdn-shop.adafruit.com/datasheets/ILI9341.pdf#page=243)에 있는 4선식 SPI의 동작 조건을 초과합니다. 80 MHz에서는 읽어낸 화면에 오류가 있었습니다.

검증기에서는 55×91픽셀의 `LGFX_Sprite`에서도 지정 범위 밖에 있는 픽셀이 변하지 않는 것을 확인했습니다. ESP32-S3와 ESP8266에서는 Compact 버전으로 메모리 화면을 사용하는 스케치의 빌드까지를 확인했습니다. 다른 기종에서의 표시와 DMA 사용 가능 여부는 각 기종의 구성에서 확인해 주세요.

boxrig은 MIT 라이선스입니다. 8×13픽셀 글리프는 [퍼블릭 도메인의 X11 Misc Fixed](https://github.com/olikraus/Ucglib_Arduino/blob/1.5.2/src/clib/ucg_pixel_font_data.c#L9237-L9243)에서 유래합니다. 통합 버전에는 각각의 라이선스와 함께 [utf8proc](https://github.com/JuliaStrings/utf8proc), [libpng](https://github.com/pnggroup/libpng), [zlib](https://github.com/madler/zlib)가 포함되어 있습니다.
