# ESP-WROVER-KIT에 notcurses-demo를 표시하기

[English](../../en/platforms/wrover-notcurses.md) · [العربية](../../ar/platforms/wrover-notcurses.md) · [Español](../../es/platforms/wrover-notcurses.md) · [Français](../../fr/platforms/wrover-notcurses.md) · [हिन्दी](../../hi/platforms/wrover-notcurses.md) · [日本語](../../ja/platforms/wrover-notcurses.md) · 한국어 · [Português](../../pt/platforms/wrover-notcurses.md) · [Русский](../../ru/platforms/wrover-notcurses.md) · [简体中文](../../zh-CN/platforms/wrover-notcurses.md)

Linux에서 [notcurses-demo](https://github.com/dankamongmen/notcurses/blob/v3.0.7/doc/man/man1/notcurses-demo.1.md)를 실행하면, USB 시리얼 또는 Wi-Fi를 통해 ESP-WROVER-KIT의 LCD에 표시할 수 있습니다. PC의 중계 프로그램은 의사 터미널(PTY)에서 데모를 시작하고, PTY에서 읽은 바이트 문자열을 그대로 ESP32로 보냅니다. 문자나 제어 명령을 해석하여 LCD에 렌더링하는 것은 ESP32 상의 boxrig입니다. 터미널의 기능이나 커서 위치를 데모가 조회하면, ESP32의 응답이 그대로 PTY로 돌아갑니다.

문자 유지 및 터미널 제어에는 PC 버전과 공통인 Unicode 셀과 VT 제어를 사용합니다. 표시는 1자 4×8픽셀, 80칸×30행입니다. 일반 화면과 대체 화면의 전환, 동기 업데이트, 256색, RGB 지정을 지원합니다. LCD의 색은 적 5비트, 녹 6비트, 청 5비트입니다.

이 예제에서는 [LovyanGFX용 boxrig UI](./lovyangfx.md)의 VT 버전을 사용합니다. 실기 테스트에 사용한 ESP-WROVER-KIT는 [생산 종료 제품](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/eol/eol-boards.html)입니다. 다른 기종에서 사용할 때는 화면 초기화 처리와 배선을 변경하고, 메모리 용량을 확인하십시오. 소형 로그 터미널에는 8×13픽셀의 Compact 버전도 있습니다.

## 실기 화면을 YouTube에서 비교해 보기

Ubuntu의 표준 패키지에 포함된 `notcurses-demo`를 인수 없이 실행하고, Wi-Fi로 연결한 ESP-WROVER-KIT의 화면을 촬영했습니다. 이미지를 터미널로 보내는 기능(Kitty graphics)의 유무에 따라 동일한 장면의 표시가 어떻게 달라지는지 비교해 볼 수 있습니다.

| Kitty graphics 있음 | Kitty graphics 없음 |
| --- | --- |
| [![이미지와 문자로 그리는 데모를 YouTube에서 재생](https://i.ytimg.com/vi/sW5of4ly_M8/mqdefault.jpg)](https://youtu.be/sW5of4ly_M8) | [![문자 셀만으로 그리는 데모를 YouTube에서 재생](https://i.ytimg.com/vi/QqDR9FsX1C8/mqdefault.jpg)](https://youtu.be/QqDR9FsX1C8) |

## 준비하기

PSRAM과 ILI9341을 탑재한 ESP-WROVER-KIT를 사용합니다. LCD와 microSD의 검출 단자가 [GPIO21을 공용](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp-wrover-kit/user_guide.html)하므로, 카드를 빼주십시오.

Linux에 PlatformIO, GNU Make, C 컴파일러, notcurses-demo를 준비합니다. Ubuntu에서는 `notcurses-bin`에 데모가 포함되어 있습니다. 시리얼 모니터를 닫고, 리포지토리 루트에서 다음 명령을 실행하십시오. 포트 이름은 `pio device list`에서 확인할 수 있습니다. 듀얼 포트 FTDI에서는 UART 측을 선택하십시오.

```sh
port=/dev/ttyUSB1
relay=build/examples/wrover-relay
git submodule update --init deps/utf8proc
make example-wrover-relay
```

중계 프로그램은 헤더나 수신 확인을 추가하지 않습니다. 송신의 재개와 정지를 지시하는 제어 문자(XON과 XOFF)도 그대로 전송합니다.

## ESP-IDF에서 테스트하는 경우

다음 프로그래밍 명령은 Arduino용입니다. Arduino를 사용하지 않는 경우, JP14를 둘 다 제거하고 프로그래밍 명령만 다음 중 하나로 바꾸십시오.

```sh
pio run -d examples/esp_wrover_idf -e wifi -t upload --upload-port "$port"
pio run -d examples/esp_wrover_idf -e uart -t upload --upload-port "$port"
```

`wifi`의 연결 설정은 115,200 bps로 전송해 주세요. 수신 대기 중인 데이터량을 가져오기 위해, 샘플에서는 [ESP-IDF의 `CONFIG_LWIP_SO_RCVBUF`](https://github.com/espressif/esp-idf/blob/v6.0/components/lwip/Kconfig#L185-L189)을 활성화하고 있습니다. `uart`는 시작 후 2 Mbps로 전환됩니다. 흐름 제어가 없는 절차를 사용해 주세요. RTS/CTS와 microSD의 측정 예제는 Arduino용입니다.

## Wi-Fi로 연결하기

ESP32를 사용할 수 있는 2.4 GHz 무선 LAN을 준비해 주세요. PC에서 ESP32에 연결할 수 있다면, PC 측은 유선이어도 괜찮습니다. 데모는 인증이나 암호화를 수행하지 않고 TCP 연결을 받아들이므로, 신뢰할 수 있는 LAN 내에서 사용해 주세요. 표준 Wi-Fi 버전은 기판 가공도 SD 카드도 필요하지 않습니다.

기판의 전원을 끄고 USB 케이블을 뽑은 다음, JP14의 점퍼 2개를 모두 제거합니다. USB를 다시 연결하고 전원을 켠 뒤, 다음 명령으로 프로그래밍합니다.

```sh
pio run -e esp-wrover-kit-notcurses-wifi -t upload --upload-port "$port"
pio device monitor --port "$port" --baud 115200
```

EN을 눌러 떼고, `Send SSID and password on two lines.`이 표시되면 네트워크 이름(SSID)과 비밀번호를 한 줄씩 전송해 주세요. 끝은 LF 또는 CRLF입니다. ESP32는 입력 내용을 다시 보내지 않고, [연결 설정을 RAM에 보유](https://docs.espressif.com/projects/esp-idf/en/v4.4.7/esp32/api-reference/network/esp_wifi.html)합니다. 재시작할 때는 다시 입력해 주세요.

연결하면 USB에 중계의 시작 인수가 표시됩니다. 다른 셸에서 다음 예제의 주소를 표시된 IPv4 주소로 바꾸십시오. 첫 번째 명령으로 응답을 확인하고, 다음 명령으로 데모를 기본 순서대로 실행하십시오.

```sh
board=192.0.2.1
make check-wrover-tcp HOST="$board"
build/examples/wrover-relay --tcp "$board" 8023 -- notcurses-demo
```

동시에 연결할 수 있는 것은 1대입니다. 데모 출력과 터미널 응답은 TCP를 통하며, USB는 설정과 진단에 사용합니다. PC는 기본적으로 전송 간격을 제한하지 않습니다. 이후의 시리얼용 예제에서 `"$port"`를 `--tcp "$board" 8023`로 바꾸면, Wi-Fi에서도 기록과 재생이 가능합니다. `--rtscts`는 시리얼 전용입니다.

## Wi-Fi로 Kitty 이미지 표시하기

이미지를 사용하는 상황도 시험하려면 [Kitty graphics 대응판](./lovyangfx.md#vt-버전에서-이미지를-표시하기)을 선택하십시오. 일반 Wi-Fi 버전과 동일한 배선으로 다음 명령을 실행하십시오. ESP-IDF를 사용하는 경우, 프로그래밍 명령을 `pio run -d examples/esp_wrover_idf -e graphics-wifi -t upload --upload-port "$port"`로 바꾸십시오.

```sh
git submodule update --init deps/utf8proc deps/libpng deps/zlib
pio run -e esp-wrover-kit-graphics-wifi -t upload --upload-port "$port"
pio device monitor --port "$port" --baud 115200
```

[Wi-Fi 절차](#wi-fi로-연결하기)에 따라 연결하고, 다른 셸에서 `board`에 표시된 주소를 설정하십시오. 다음 예는 배 이미지가 움직이는 `box`입니다. 난수 시드를 고정하고 대기 시간을 0.1배로 했습니다. 마지막 `b`를 생략하면 기본의 모든 장면을 실행할 수 있습니다.

```sh
build/examples/wrover-relay --tcp "$board" 8023 -- notcurses-demo -c -d 0.1 b
```

실행 결과 목록에서 `SKIPPED`로 표시된 경우는 데모가 렌더링을 생략한 것입니다. 예를 들어 [notcurses 3.0.7의 DFSG 버전](https://github.com/dankamongmen/notcurses/blob/v3.0.7/src/demo/demo.c#L67-L100)은 배포상의 이유로 `eagle` 등 6개의 장면을 비활성화하고 있습니다.

이미지를 복호화하여 LCD에 그리는 것은 ESP32입니다. 이미지 보유 및 복호화의 상한은 각각 1 MiB이며, 등록은 8장, 배치는 16건입니다. 데모는 정지 이미지를 반복적으로 전송하여 움직임을 표현합니다. Kitty의 애니메이션 기능을 사용하는 예는 `BoxrigGraphics`입니다.

ESP-WROVER-KIT에서의 표시는 기술 데모입니다. 320×240픽셀의 RGBA 이미지 1장으로, 전송 시 약 400 KiB가 됩니다. 시리얼에서도 `esp-wrover-kit-graphics-uart`로 시험해 볼 수 있습니다. JP14를 제거한 [흐름 제어 없는 절차](#jp14를-연결하지-않는-경우)를 사용하십시오. 2 Mbps에서는 1장만 보내는 데도 약 2초가 걸리며, 수신 오버플로를 방지하기 위해 송신량도 제한합니다.

## 시리얼로 연결하기

통신 속도는 2 Mbps입니다. 데이터는 8비트, 패리티 없음, 스톱비트는 1비트로 설정합니다. 기판의 점퍼 단자 JP14의 연결에 맞춰 다음 두 절차 중 하나로 프로그래밍하십시오.

### JP14에 점퍼를 장착하는 경우

ESP-WROVER-KIT v4.1에서는 송수신 외에도 RTS 및 CTS 신호선을 사용할 수 있습니다. ESP32의 수신이 따라가지 못하는 동안에는 PC에서의 송신이 중단되고, 여유가 생기면 다시 재개됩니다. 이것이 하드웨어 플로우 제어입니다.

기판의 전원을 끄고 USB 케이블을 뽑은 다음, [JP14의 사진](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/_images/esp-wrover-kit-v4.1-jp14.jpg)과 같은 방향으로 점퍼 2개를 장착합니다. JP2의 송수신용 점퍼는 그대로 두십시오. [회로도](https://dl.espressif.com/dl/schematics/ESP-WROVER-KIT_V4_1.pdf)와 같이, ESP32의 CTS는 GPIO13, RTS는 GPIO15입니다. [JTAG와 단자를 공용으로 사용하는](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp-wrover-kit/user_guide.html#allocation-of-esp32-pins) 관계로, JTAG는 동시에 사용할 수 없습니다.

USB 케이블을 연결하고 전원을 켭니다. RTS는 [자동 리셋](https://docs.espressif.com/projects/esptool/en/latest/esp32/advanced-topics/boot-mode-selection.html)에도 사용하므로, 이 구성에서는 버튼으로 쓰기 모드에 진입합니다. BOOT를 누른 채로 EN을 눌러 떼고, 1초 후에 BOOT를 떼십시오.

```sh
pio run -e esp-wrover-kit-notcurses-rtscts -t upload --upload-port "$port"
```

쓰기가 완료되면, 시리얼 모니터를 닫은 채로 EN만 눌렀다가 떼세요. 검은 화면의 왼쪽 위에 커서가 나타나면, 다음 명령으로 데모를 실행하세요.

```sh
"$relay" "$port" --rtscts
```

`--rtscts`를 지정하면 PC 측에서 전송 간격을 고정하지 않고 전송합니다. 이후의 데모, 녹화, 재생 예제에서도 `"$port"` 바로 뒤에 `--rtscts`를 붙여 주세요.

### JP14를 연결하지 않는 경우

표준 배선 그대로 사용하는 경우, 다음 명령으로 기록합니다.

```sh
pio run -e esp-wrover-kit-notcurses -t upload --upload-port "$port"
```

검은 화면의 왼쪽 상단에 커서가 나타나면, 다음 명령을 실행하십시오.

```sh
"$relay" "$port"
```

렌더링 중 수신 용량 초과를 피하기 위해, PC에서의 송신량은 기본적으로 초당 약 80,000바이트입니다. ESP32에서의 응답은 송신 대기 중에도 데모에 도달합니다.

## 데모 선택

명령을 생략하면 `notcurses-demo -c d`을 실행하여 빨간 곡선이 퍼지는 `dragon`을 표시합니다. 다른 데모를 시도할 때는 `--` 뒤에 명령을 지정해 주세요. 다음 예는 색칠된 격자를 그리는 `grid`입니다.

```sh
"$relay" "$port" -- notcurses-demo -c g
```

중계를 종료해도 ESP32에는 화면과 커서 위치가 남아 있습니다. 처음부터 다시 시작할 때는 중계를 종료한 후 EN을 눌러 주세요.

각 구성에서 `--rate`를 사용하면 초당 송신량을 1에서 200,000바이트 범위로 지정할 수 있습니다. `--rate 0`은 송신 간격 조정을 해제하는 지정입니다. 수신 넘침 등으로 LCD에 `Terminal error`가 표시되면 중계를 중지하고 기판을 리셋하십시오. 다음 예에서는 송신량을 초당 40,000바이트로 줄이고 있습니다.

```sh
"$relay" "$port" --rate 40000 -- notcurses-demo -c d
```

## ESP32가 터미널의 상태를 유지하는지 확인하기

다음 테스트는 터미널 화면을 초기화합니다. 다른 프로그램이 포트를 사용하지 않을 때, 배선에 맞는 명령을 실행하십시오.

| 배선 | 명령어 |
|---|---|
| JP14 연결 | `make check-wrover-uart-rtscts PORT="$port"` |
| 표준 배선 | `make check-wrover-uart PORT="$port"` |

리레이를 시작하기 전에, 시리얼 포트의 7행 14자리에 `ABCDE`를 기입합니다. ESP32가 반환하는 커서 위치는 7행 19자리이며, 문자 크기는 4×8픽셀, 화면은 320×240픽셀입니다. 다음으로 리레이를 시작하고 커서 위치만 조회합니다. 새로 시작한 프로그램에서도 7행 19자리라고 반환하면, 이 확인은 성공입니다.

JP14를 연결한 경우와 Wi-Fi 버전 테스트에서는, 이어서 기록 위치를 바꾸면서 커서 위치를 8,192회 조회합니다. 각 구성에서는 미수록 문자나 결합 문자를 포함하는 3종류의 문자열도 전송합니다. 응답의 내용과 순서가 모두 일치하면 성공입니다.

## PC 버전과 터미널의 응답을 비교하는

기판을 리셋하고 커서가 나타나면 다음 명령을 실행하십시오. `--record`로 PTY 출력을, `--replies`로 ESP32로부터의 응답을 기록합니다. 저장 위치에는 각각 새로운 파일 이름을 지정하십시오.

```sh
"$relay" "$port" --record dragon.bin --replies dragon.replies
```

[Linux 버전의 빌드 환경](../building.md)을 준비하고, 동일한 PTY 출력을 PC 버전의 boxrig에 로드하십시오. 응답의 모든 바이트가 일치하면 `PASS`라고 표시합니다. 응답이 없는 기록은 비교할 수 없습니다. LCD 표시는 실기에서 확인하십시오.

```sh
git submodule update --init
make wrover-reference
build/tests/wrover-reference dragon.bin dragon.replies
```

이미지 지원 버전에서는 조회에 대한 응답이 달라집니다. 이미지 지원 버전에서 가져온 2개 파일은 동일한 이미지 용량을 설정한 다음 명령으로 대조하십시오.

```sh
make wrover-graphics-reference
build/tests/wrover-graphics-reference dragon.bin dragon.replies
```

기록된 출력을 다시 LCD에 표시하려면, 기판을 리셋한 후 다음 명령을 실행합니다. `--replay`는 바이트 시퀀스를 순차적으로 전송하며, 원래의 시간 간격은 재현하지 않습니다.

```sh
"$relay" "$port" --replay dragon.bin
```

## Wi-Fi 버전의 스택과 힙을 측정하기

애플리케이션을 포팅할 때의 메모리 여유는 측정용 Wi-Fi 버전에서 확인할 수 있습니다. 일반 버전과 동일한 배선으로 다음 명령을 실행하십시오. 이미지를 사용하는 경우 환경명을 `esp-wrover-kit-graphics-wifi-memory`로 변경하십시오.

```sh
pio run -e esp-wrover-kit-notcurses-wifi-memory -t upload --upload-port "$port"
pio device monitor --port "$port" --baud 115200
```

일반 Wi-Fi 버전과 동일한 절차로 네트워크에 연결하십시오. 시작 후 첫 연결에서 데모를 측정하기 위해, 이번에는 `make check-wrover-tcp`을 생략하겠습니다. 다른 셸에서 주소를 지정하고 데모를 실행하십시오.

```sh
board=192.0.2.1
build/examples/wrover-relay --tcp "$board" 8023 -- notcurses-demo
```

TCP 연결을 정상적으로 종료하면, USB에 `MEM`로 시작하는 4줄이 표시됩니다. 각 줄은 측정한 시점과 바이트 단위의 수치 10개로 구성됩니다.

| 숫자 순서 | 측정 대상 | 값의 배열 |
| --- | --- | --- |
| 1–2 | Arduino의 `setup()` 및 `loop()`를 실행하는 태스크 스택 | 할당량, 시작부터 해당 시점까지의 최소 여유 용량 |
| 3–6 | 내부 RAM 힙 | 할당됨, 여유, 최소 여유, 확보 가능한 최대 연속 영역 |
| 7–10 | 외부 RAM(PSRAM) 힙 | 내부 RAM과 동일한 순서 |

스택 사용량의 기준은 설정량에서 [최소 여유 용량](https://docs.espressif.com/projects/esp-idf/en/v4.4.7/esp32/api-reference/system/freertos.html#uxTaskGetStackHighWaterMark__TaskHandle_t)을 뺀 값입니다. 힙은 1바이트 단위로 접근할 수 있는 영역을 대상으로 합니다. [힙의 최소 여유 용량](https://docs.espressif.com/projects/esp-idf/en/v4.4.7/esp32/api-reference/system/mem_alloc.html#heap_caps_get_minimum_free_size__uint32_t)은 영역별 최소값의 합계입니다. 각 영역이 최소가 되는 시점은 서로 다를 수 있습니다.

동일한 입력으로 비교하려면, 보드를 재시작한 후 `--replay`로 동일한 녹화 파일을 재생하십시오. USB 출력을 파일로 저장한 경우, `awk -f tests/performance/wrover/check-memory.awk usb.log`로 행 순서나 남은 용량의 일관성을 확인할 수 있습니다.

### ESP-WROVER-KIT에서의 측정 예

80자리×30행의 터미널에서, notcurses-demo 3.0.7의 전체 25개 파트를 기록한 124,177,974바이트를 Wi-Fi로 재생했습니다. 터미널의 초기화와 첫 렌더링에서, 힙의 할당된 용량은 내부 RAM에서 22,824바이트, PSRAM에서 283,008바이트 증가했습니다.

스택 설정량은 8,192바이트입니다. 이 테스트에서는 최대 약 5,732바이트를 사용하여 2,460바이트의 여유가 남았습니다. 표의 단위는 모두 바이트입니다.

| 시점 | 스택 최소 여유 | 내부 RAM 할당 완료 | 내부 RAM 여유 | 내부 RAM 최소 여유 | 내부 RAM 최대 연속 영역 |
| --- | ---: | ---: | ---: | ---: | ---: |
| `lcd` LCD 초기화 후 | 6,576 | 28,004 | 247,100 | 241,804 | 110,580 |
| `terminal` 터미널의 첫 렌더링 후 | 6,092 | 50,828 | 224,052 | 218,756 | 110,580 |
| `ready` TCP 연결 대기 | 6,092 | 99,532 | 172,716 | 168,292 | 110,580 |
| `closed` 첫 연결 종료 후 | 2,460 | 100,168 | 171,936 | 154,552 | 110,580 |

| 시점 | PSRAM 할당 완료 | PSRAM 여유 | PSRAM 최소 여유 | PSRAM 최대 연속 영역 |
| --- | ---: | ---: | ---: | ---: |
| `lcd` | 0 | 4,192,123 | 4,192,123 | 4,128,756 |
| `terminal` | 283,008 | 3,909,051 | 3,909,051 | 3,866,612 |
| `ready` | 283,008 | 3,909,051 | 3,909,051 | 3,866,612 |
| `closed` | 283,008 | 3,909,051 | 3,890,755 | 3,866,612 |

힙 값에는 Wi-Fi 등 펌웨어 전체의 사용량이 포함됩니다. PlatformIO가 보고하는 정적 RAM은 일반 버전에서 49,644바이트, 측정 버전에서 49,884바이트였습니다. 입력이나 애플리케이션 구성에 따라 필요한 양이 달라지므로, 실제로 사용하는 데이터에서도 확인해 주세요.

### 이미지 지원 버전의 측정 예시

ESP-WROVER-KIT에서 Arduino ESP32 2.0.17과 LovyanGFX 1.3.1을 사용하여 Wi-Fi로 측정했습니다. 이미지를 사용하는 일반적인 Wi-Fi 버전은 앱용 플래시 영역 1,310,720바이트 중 1,298,545바이트를 사용합니다. 이미지를 사용하지 않는 경우에 비해 107,736바이트 증가하며, 남은 용량은 12,175바이트입니다. 기능을 추가할 때는 사용하는 기기의 영역 설정과 빌드 후의 여유 용량을 확인하십시오.

다음 표는 측정용 Wi-Fi 버전이며, 시작 후 첫 연결 시 각 입력을 보낸 결과입니다. 여유 용량은 시작 후 최소값을 바이트 단위로 표시합니다. 스택 설정량은 8,192바이트입니다.

| 입력 | 전송량(바이트) | 소요 시간 | 스택 여유 | 내부 RAM 여유 | PSRAM 여유 |
| --- | ---: | ---: | ---: | ---: | ---: |
| `box`만 | 4,992,790 | 16.69초 | 2,524 | 162,468 | 3,866,983 |
| 상류 버전의 전체 25장면 | 188,150,277 | 501.81초 | 2,492 | 160,796 | 3,043,703 |
| 전체 화면 RGBA 이미지 16장 | 6,568,476 | 12.91초 | 5,964 | 164,112 | 3,289,479 |

notcurses-demo 3.0.7에는 `-c -d 0.1`을 지정했습니다. 전체 25개 장면에서 7,217바이트의 터미널 응답이 PC 버전과 일치했으며, 이미지 전송과 제어에 78,212,867바이트를 사용했습니다. [동영상 전송 수량이 실행 속도에 따라 달라지는 장면](https://github.com/dankamongmen/notcurses/blob/v3.0.7/src/demo/xray.c#L1-L10)도 있으므로, 데모 소요 시간만으로는 렌더링 속도를 비교할 수 없습니다.

전체 화면 테스트에서는 세로 줄이 이동하는 320×240픽셀의 비압축 이미지를 대기 시간 없이 전송했습니다. 30 fps로 녹화하여 16장을 순서대로 확인한 결과, 표시 간격의 중앙값은 0.80초, 평균으로는 초당 약 1.25장이었습니다. 여기에는 Wi-Fi를 통한 전송, 복호화, LCD로의 렌더링이 포함됩니다. 등록된 이미지를 전환하는 경우나 작은 이미지를 겹치는 경우에는 전송량이 달라집니다.

### 큐의 최대 크기를 줄인 경우

동일한 기록을 사용하여 `esp-wrover-kit-notcurses-wifi-memory-small`에서도 측정했습니다. 이 구성에서는 `BoxrigConfig::limits`의 제어 문자열, 하이퍼링크, 호스트용 데이터를 각각 1,024바이트로 설정합니다. 출력은 4,096바이트이며, 호스트로의 이벤트와 요청은 4건이 상한입니다. 스크롤 기록은 두 구성 모두 저장하지 않습니다.

| 설정 | 첫 렌더링까지의 내부 RAM 증가량 | PSRAM 증가량 | 스택 최소 여유 | 내부 RAM 최소 여유 | PSRAM 최소 여유 |
| --- | ---: | ---: | ---: | ---: | ---: |
| 기본값 | 22,824 | 283,008 | 2,460 | 154,552 | 3,890,755 |
| 소용량 | 20,720 | 278,400 | 2,604 | 154,832 | 3,913,675 |

첫 번째 렌더링까지의 증가량은 `terminal`과 `lcd`의 할당된 용량 차이입니다. 소용량에서는 내부 RAM과 PSRAM을 합쳐 6,712바이트 감소했습니다. 두 구성 모두 7,186바이트의 응답이 PC 버전과 일치했습니다. 상한을 작게 하면 긴 제어 시퀀스를 받지 못하거나, 전송 대기가 늘어날 수 있습니다. 실제 입력에서 응답도 확인해 주세요.

## Wi-Fi를 통해 내장 microSD 읽기를 측정하는 경우

이 테스트는 옵션입니다. [ESP-WROVER-KIT v4.1의 배선](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp-wrover-kit/user_guide.html#allocation-of-esp32-pins)에서 저항 R167을 제거하여 카드 감지선을 GPIO21에서 분리한 기판을 대상으로 합니다. 가공되지 않은 기판에서는 슬롯을 비워 두고, 표준 Wi-Fi 버전을 사용하십시오.

JP14의 점퍼는 두 개 모두 제거하고, JTAG를 사용하지 않으며, 탑재 모듈에 따라 [GPIO12와 GPIO13의 풀업 조건](https://docs.espressif.com/projects/esp-idf/en/v4.4.7/esp32/api-reference/peripherals/sd_pullup_requirements.html)을 확인하십시오. 이 예에서는 eFuse를 변경하지 않습니다.

다음 명령으로 4 MiB 크기의 측정 파일을 생성합니다. `build/tests/BOXRIG.BIN`을 FAT 형식 카드의 루트에 복사하십시오. 기판의 전원을 끈 상태에서 카드를 삽입하십시오.

```sh
make wrover-sd-sample
```

먼저 [SDMMC의 4비트 전송](https://docs.espressif.com/projects/esp-idf/en/v4.4.7/esp32/api-reference/peripherals/sdmmc_host.html)의 상한을 20 MHz로 설정한 구성부터 시작하십시오. 전원을 켜고 쓰기를 수행한 후, 표준 Wi-Fi 버전과 동일한 절차로 연결하십시오. USB 모니터를 열어 둔 채, 다른 셸에서 `grid`를 실행하십시오.

```sh
pio run -e esp-wrover-kit-notcurses-wifi-sd20 -t upload --upload-port "$port"
pio device monitor --port "$port" --baud 115200
```

```sh
build/examples/wrover-relay --tcp "$board" 8023 -- notcurses-demo -c g
```

USB에 카드의 식별명, 전송 폭, 설정 상한, 드라이버가 선택한 클록(`selected_khz`)이 표시됩니다. TCP 수신과 교대로 수행하는 측정은 2가지입니다. 처음에는 4 KiB씩 1,024회의 연속 읽기이고, 다음에는 서로 다른 위치에서 8바이트씩 4,096회의 읽기입니다. 읽어낸 내용이 모두 일치하면, 각 방식의 실효 속도, 평균 및 최장 대기 시간, `SD PASS errors=0`이 표시됩니다. 입력이 짧으면 계속해서 데모를 실행하십시오. 재측정에는 재시작이 필요합니다.

20 MHz에서 성공한 후, 해당 카드에서는 환경명을 `esp-wrover-kit-notcurses-wifi-sd40`으로 바꾸어 동일한 측정을 수행할 수 있습니다. 상한을 40 MHz로 설정해도 선택되는 클록은 카드에 따라 달라집니다. 데모는 측정 파일을 읽기 전용으로 열며, 카드를 포맷하지 않습니다.

## 표시 범위

이 데모에서는 [VT 버전의 글리프를 추가하는 기능](./lovyangfx.md#글리프-추가)을 사용하지 않고, 표준 4×8픽셀로 렌더링합니다. 준비한 글리프는 ASCII, 선, 블록 문자, 점자 패턴입니다. ASCII에서는 굵은 글씨와 기울임꼴을 함께 사용할 수 있습니다. 수록되지 않은 문자는 `?`로 대체하며, 전각 문자의 열 폭은 유지합니다. 이미지 대응 버전과 SD 측정 버전도 내장 폰트는 동일합니다. 일본어 글리프, 이모지, 복잡한 문자 조판은 지원하지 않습니다. Kitty 이미지를 사용하지 않는 구성에서의 표시는 프로그램 측의 대체 표현에 의존합니다.

이 샘플은 표시와 터미널 응답을 다룹니다. PC 키보드 입력은 전송하지 않습니다. 일반 텍스트의 경우, [PTY 설정](https://man7.org/linux/man-pages/man3/termios.3.html)에 따라 줄 바꿈 시 행 시작 부분으로 돌아갑니다. 바이너리 데이터를 보내는 경우, 실행한 프로그램에서 Pty를 raw 모드로 전환하십시오.

일반 시리얼 모니터에서 문자를 입력할 경우, [BoxrigWrover](../../../examples/BoxrigWrover/BoxrigWrover.ino)를 사용하십시오.
