# 개발 시 검증하기

[English](../../en/development/testing.md) · [العربية](../../ar/development/testing.md) · [Español](../../es/development/testing.md) · [Français](../../fr/development/testing.md) · [हिन्दी](../../hi/development/testing.md) · [日本語](../../ja/development/testing.md) · 한국어 · [Português](../../pt/development/testing.md) · [Русский](../../ru/development/testing.md) · [简体中文](../../zh-CN/development/testing.md)

boxrig의 코드나 공개 예제를 수정한 사람을 대상으로, 분석 결과, 화면 표시, 입력, SDK에서의 이용을 확인하는 절차를 설명합니다. core의 기능, UI의 표시 및 조작, 터미널 구현 예제로의 연결을 각각의 테스트에서 확인합니다. 라이브러리를 이용하는 애플리케이션의 도입은 [빌드 가이드](../building.md)를 참조하십시오.

## 테스트 환경을 준비하기

C99의 GCC, Make, Linux의 GUI 개발 패키지, MinGW의 amd64/i686, Wine, Node.js와 npm을 준비합니다. GUI의 자동 테스트에는 Xvfb, Weston, IBus 등 대상에 따른 실행 환경도 필요합니다. GTK의 AT-SPI 테스트를 빌드하려면 `pkg-config`로 `atspi-2`와 `gobject-2.0`을 가져올 수 있는 개발 패키지를 준비합니다. AT-SPI·Orca 테스트를 실행하려면 D-Bus의 접근성 서비스, Xvfb, Orca, `xdotool`도 필요합니다.
Ubuntu 24.04에서는 `libatspi2.0-dev`, `libglib2.0-dev`, `at-spi2-core`, `dbus-daemon`, `orca`, `xvfb`, `xauth`, `xdotool`, `util-linux`, `bsdutils`를 준비해 주세요. `dbus-run-session`은 `dbus-daemon`에, `setsid`는 `util-linux`에, 터미널 내에서 Orca를 실행하는 `script`는 `bsdutils`에 포함됩니다.
구체적인 빌드 종속성은 [빌드와 설치](../building.md), npm 종속성은 [생성 도구의 package.json](../../../tools/codegen/package.json) 및 [Win32 P2의 package.json](../../../tests/p2/win32/package.json)에서 확인할 수 있습니다.

```sh
npm ci --prefix tools/codegen
npm ci --prefix tests/p2/win32
```

필요한 패키지가 없으면, 이름과 실행할 수 없는 범위를 기록한 뒤 설치합니다. 환경이 없다는 사실을 테스트 성공으로 간주하지 않습니다.

## 공개하지 않고 배포 절차를 시험하기

전체 테스트에 포함된 `make test-release`에는 Bash, Git, jq, zip, unzip, sha256sum이 필요합니다. 태그 판정, 12점 대조, 배포 실패 및 재실행을 임시 리포지토리에서 테스트합니다. GitHub에 대한 쓰기 권한이나 비밀 키는 사용하지 않습니다.

임베디드용 스케치를 Arduino CLI와 PlatformIO에서 테스트하려면 `make test-arduino-consumers`을 실행하십시오.

ESP-IDF 테스트에는 [빌드 절차](../building.md#배포용-패키지-생성)에 따라 생성한 ZIP을 사용합니다. 임시 리포지토리에 ZIP을 풀고, Git을 통해 boxrig을 가져오면 LovyanGFX도 획득할 수 있음을 확인합니다. ESP-IDF 개발 환경을 활성화한 후 다음 명령을 실행하십시오.

```sh
archive="artifacts/boxrig-$(npx --yes screw-up format -f -e '{version}')-arduino.zip"
bash tests/check_espidf_consumers.sh "$archive" idf
```

PlatformIO로 테스트할 때는 끝에 있는 `idf`를 `pio`로 바꾸세요. `examples`로 바꾸면 ESP-WROVER-KIT의 4개 샘플을 같은 ZIP으로 빌드할 수 있습니다.

## C/C++ 정적 분석

전체 테스트에는 Cppcheck에 의한 정적 분석이 포함됩니다. CI와 동일한 버전을 사용하려면 Ubuntu 24.04에서 `sudo apt install cppcheck`을 실행하십시오.

Linux용 및 Win32용 64비트 설정에서 라이브러리(`src/`)와 샘플(`examples/`, `docs/ja/step-by-step/`)을 파싱합니다. 오류나 경고, 성능 및 이식성에 관한 지적이 있으면 테스트는 실패합니다.

Make와 Cppcheck가 있으면, 리포지토리 루트에서 CI와 동일한 검사를 실행할 수 있습니다.

```sh
make test-cppcheck
```

## 전체 테스트 실행

리포지토리 루트에서 실행합니다.

```sh
make -j1 test
```

core, UI, 렌더링, 각 환경의 컴포넌트, SDK, 공개 예제, 생성 도구 등을 포함하므로 시간이 걸립니다. native 대상에서는 ASan/UBSan도 사용하며, Win32는 두 ABI를 Wine에서 확인할 대상이 있습니다. GUI나 Wine의 공유 상태를 피하기 위해 먼저 순차 실행을 사용하십시오.

Windows 실기의 P2 테스트는 [실기 준비](#windows-실기기-준비하기)를 마친 후 `make test-p2-win32`로 별도로 실행합니다.

접근성 버스가 없는 격리 환경에서는 보조 기술 연결이 필요하지 않은 GTK 테스트에 한해 `NO_AT_BRIDGE=1 GTK_A11Y=none`을 지정할 수 있습니다. `test-gtk3-atspi`, `test-gtk4-atspi`, `test-gtk3-orca`, `test-gtk4-orca`는 시작 시 이러한 변수를 해제하고 D-Bus의 접근성 서비스에 연결합니다.

AT-SPI만 확인하려면 다음을 실행합니다. Orca 테스트는 AT-SPI에 더하여 스크린 리더가 터미널 본문을 읽어주는 것을 확인합니다.

```sh
make test-gtk3-atspi test-gtk4-atspi
make test-gtk3-orca test-gtk4-orca
```

## 기능별로 실행

수정 중에는 관련 테스트에서 문제를 재현하고, 수정 후에는 동일한 조건에서 확인하십시오. 마지막으로 전체 테스트를 실행하십시오.

| 대상 | 주요 target |
| --- | --- |
| 줄 바꿈·키·문자 인코딩 | `test-terminal-newline`, `test-terminal-key-mapping`, `test-terminal-codec` |
| 문자 인코딩 변환 훅 및 배포 SDK | `test-encoding-hooks`, `test-encoding-sdk`. 실제 외부 변환기를 사용하는 테스트에는 elder-terms의 소스를 지정. [연결 예](../encoding-hooks.md#기존-연결-마이그레이션) |
| 코어 기능 선택, 셀 렌더링, 코드 및 힙 크기, 저장 형식 | `test-core-features`, `test-embedded-log`, `test-checkpoint-builds`. [측정 조건](../core-features.md#구성별-코드-크기-및-메모리-사용량) |
| 깜박임·장식 | `test-text-blink`, `test-cursor-style`, `test-selection-style` |
| 배경·알림 | `test-background-layers`, `test-notification-dispatch`, `test-notification-samples` |
| GTK와 IME | `test-ime-clause`, `test-gtk-ime-routing`, `test-gtk-ibus-direct` |
| fcitx 5 | `test-fcitx5`, `test-fcitx5-panels`, `test-fcitx5-auto` |
| fcitx 4 | `test-fcitx4`, `test-fcitx4-panels-core`, `test-fcitx4-panels-gtk`, `test-fcitx4-discovery` |
| Wayland 입력 | `test-wayland-input`, `test-wayland-candidates-startup` |
| 빌드 시의 생성 처리 | `test-codegen` |
| Win32의 첫 렌더링 동기화 | `test-win32-first-frame-fence`, `test-win32-sample-first-frame-fence` |

target의 의존성과 실행 조건은 [Makefile](../../../Makefile)에서 정의하고 있습니다. 실행 파일의 컴파일만으로 끝나는 target과, 시작까지 수행하는 target을 구분하십시오.

실제 데몬 테스트에서는 Mozc와 테스트 전용 D-Bus·표시 서버·설정 디렉터리를 사용합니다. 4계와 5계를 분리한 Podman 환경에서 Debian 13, Ubuntu 24.04, Ubuntu 26.04의 포함 패키지를 확인할 수 있습니다. 호스트의 IME 설정이나 사용자 사전은 공유하지 않습니다.

```sh
bash tests/ime/run_distribution.sh debian13 fcitx5
bash tests/ime/run_distribution.sh debian13 fcitx4
```

1번 인수에는 `ubuntu2404`와 `ubuntu2604`도 지정할 수 있습니다. 결과는 `build/test-results/ime-distributions/`에 있으며, 패키지 버전, 입력 테스트 로그, 부속 터미널의 이미지 및 동영상을 저장합니다. 4계열은 실제 4.2.9.9로 검증하고, 5계열 테스트에서는 4계열 호환 서비스와 AUTO 선택도 확인합니다.

## SDK 및 문서 내 사용 예시 확인하기

다음은 설치된 SDK에서 사용 예제를 빌드하는 테스트와, step-by-step 코드를 추출하여 실행하는 테스트입니다. README의 짧은 발췌에 해당하는 전체 예제가 공개 헤더와 라이브러리만으로도 사용할 수 있는지 확인합니다.

```sh
make test-gtk3-package test-gtk4-package test-wayland-package
make test-opengl-packages test-win32-sdk
make test-simple-ui-guide
```

SDK 테스트는 일시적인 프리픽스에 설치된 공개 헤더, 라이브러리, pkg-config로부터 사용 예제를 작성합니다. 소스 트리의 비공개 헤더가 우연히 보이는 조건에서 성공했을 뿐이라면 충분하지 않습니다.

UI 가이드는 기존 추출기가 Markdown 내의 코드를 추출하고, 빌드와 화면·입력 확인까지 수행합니다. [추출기](../../../tests/test_ui_guide.c)와 [가이드의 Makefile](../../ja/step-by-step/Makefile)이 연결 지점입니다. 문서만 변경하는 경우라도, 추출되는 코드나 빌드 입력을 변경한 경우에는 이 연결을 확인합니다.

## GUI·동영상·실기기 확인

화면 테스트는 기대하는 문자, 색상, 이미지, 선택, 좌표를 실제로 렌더링하여 확인합니다. 마스터 이미지를 새로 생성하거나 변경하는 경우, 사람이 이미지를 보고 의도한 내용인지 확인하십시오.

깜박임, IME의 확인 및 취소, 후보 이동 등은 시간 방향의 동작도 대상입니다. 기존의 동영상 테스트에서는 frame의 순서와 변화를 확인합니다. 정지 화면 1장을 흔들림이나 중복 확인이 없다는 증거로 삼지 않습니다.

## LovyanGFX의 렌더링 및 입출력 확인하기

PC에서는 `make test-wrover-lcd test-lovyangfx test-lovyangfx-vt`을 실행하십시오. 검사 대상은 Compact 버전에서는 54화면의 RGB565 대조값과 스크롤 순서이며, VT 버전에서는 모의 LCD의 픽셀과 양방향 바이트열입니다. 실제 발색, 전송 중, 깜박임 간격은 실기에서도 확인하십시오.

검증기에서 `esp-wrover-kit-boxrig-check` 또는 [ESP-IDF의 `lcd`](../platforms/lovyangfx.md)를 실행하고, 115,200 bps로 읽어온 결과를 저장하십시오. 처음 54개 항목을 `tests/lovyangfx/demo.rgb565`와 비교하십시오. LCD 영상은 화면의 네 모서리를 맞춘 뒤 320×240픽셀, 초당 30프레임으로 보정합니다. 영상의 종점은 24번째 줄을 표시한 직후의 대기 상태입니다. Arduino 버전은 자동으로 반복하므로, 다음 루프에서 첫 화면으로 돌아가기 전에 잘라내십시오.

```sh
ffmpeg -v error -i scroll.mp4 -pix_fmt rgb24 -f rawvideo - | build/wrover-lcd/video-check
```

동영상의 `lines`는 맨 아래 줄의 번호가 바뀐 횟수이며, `complete`는 필요한 줄의 배경색이 모두 순서대로 정렬된 단계의 수입니다. 둘 다 24가 되는지 확인하십시오. `split_frames`는 인접한 번호가 같은 배경색으로 보였던 프레임의 수입니다. 0이 아니라면 해당 부분의 앞뒤를 비교하여 전송 중간을 촬영한 것인지, 다음 단계까지 표시가 깨진 채로 남아 있는 것인지 확인하십시오.

다음으로 [Wi-Fi 버전의 VT 터미널](../platforms/wrover-notcurses.md#wi-fi로-연결하기)을 실행하고, 표시된 IP 주소를 `HOST`에 지정하십시오. 깜박임 테스트에서는 `blink.sh`를 실행한 후 5초 동안을 촬영하십시오. 일반 깜박임과 커서가 동일한 타이밍에 전환되고, 고속 깜박임만이 짧은 간격으로 전환되는지를 검사합니다.

```sh
bash tests/lovyangfx/blink.sh "$HOST"
ffmpeg -v error -i blink.mp4 -pix_fmt rgb24 -f rawvideo - | make -s check-wrover-blink-video
```

동기 업데이트 테스트는 `prepare`로 왼쪽 사각형을 표시하는 부분부터 시작하십시오. 촬영을 시작한 지 약 1초 후에 `exercise`를 실행하고, 총 5초 동안 녹화하십시오. 업데이트 중에 보낸 중앙 사각형은 보이지 않으며, 업데이트 종료 시 오른쪽 사각형이 나타납니다. 다음 업데이트는 종료 지시를 보내지 않고 연결을 끊는 테스트입니다. 터미널의 대기 시간이 지나면 왼쪽 사각형으로 돌아갑니다.

```sh
bash tests/lovyangfx/sync.sh "$HOST" prepare
bash tests/lovyangfx/sync.sh "$HOST" exercise
ffmpeg -v error -i sync.mp4 -pix_fmt rgb24 -f rawvideo - | make -s check-wrover-sync-video
```

### 스크롤 기록의 이동 및 선택을 검사합니다

`pio run -e esp-wrover-kit-scroll -t upload`에 [BoxrigScroll](../platforms/lovyangfx.md#시리얼-모니터에서-조작을-시도해-보기)을 기록합니다. 실행 후, 11행부터 25행이 보이는 상태에서 녹화를 시작하십시오. 다음 스크립트는 스크롤 기록 이동, 일반 선택, 직사각형 선택, 복사, 선택한 행 수의 상한을 테스트합니다. 첫 번째 명령으로 실기의 응답을 확인한 후 녹화를 중지하고, LCD의 네 모서리를 맞춘 동영상을 사용하여 두 번째 명령을 실행하십시오.

```sh
bash tests/lovyangfx/scroll.sh /dev/ttyUSB1
ffmpeg -v error -i history.mp4 -vf scale=320:240:flags=area -pix_fmt rgb24 -f rawvideo - | make -s check-wrover-scroll-video
```

동영상 검사에서는 초당 30프레임의 영상을 사용하며, 14단계의 표시마다 총 15줄의 줄 번호, 선택 영역 및 스크롤 바를 대조합니다. 각 단계에서는 연속 10프레임 이상의 일치가 필요합니다. 다음 단계로 넘어갈 때에만 최대 3프레임의 전환 중인 표시를 허용합니다.

## ESP-WROVER-KIT에서 입력 및 렌더링 시간을 측정하기

[Wi-Fi 버전과 동일한 기판 준비](../platforms/wrover-notcurses.md)를 마친 뒤, JP14와 microSD 카드를 빼놓은 상태에서 사용합니다. 고정 입력 재생에는 무선 LAN 연결이 필요하지 않습니다. 다음 예에서는 7종류의 입력을 USB로 기판에 보내고, 수신이 끝난 뒤 마지막 LCD 전송이 완료될 때까지의 처리 시간을 측정합니다.

```sh
port=/dev/ttyUSB1
bench=tests/performance/wrover
make test-wrover-replay
bash "$bench/cases.sh" build/wrover-cases
pio run -e esp-wrover-kit-profile -t upload --upload-port "$port"
# 2000000 bps로 READY를 확인한 후, 측정 전에 시리얼 모니터를 닫습니다.
bash "$bench/measure.sh" "$port" build/wrover-cases/* > build/wrover-runs.txt
awk -f "$bench/report.awk" build/wrover-runs.txt
```

데모를 추가하려면 `grid.raw`, `view.raw`, `qrcode.raw`, `box.raw`, `dragon.raw`를 각 파트의 맨 앞에서 개별적으로 녹화하고, 저장할 디렉터리를 `cases.sh`의 2번째 인수로 지정하십시오. 1건당 최대 크기는 512 KiB입니다.

`profile`에서는 동일한 펌웨어로 상세 측정을 끈 경우(`off`)와 켠 경우(`on`)를 1세트로 하여 순서를 번갈아 바꿉니다. 첫 번째 세트를 제외한 5세트가 집계 대상입니다. 표의 시간은 모두 마이크로초로 표시합니다.

| 열 | 내용 |
| --- | --- |
| `median`, `min`, `max` | 상세 측정을 끌 때의 중앙값, 최솟값, 최댓값 |
| `on` | 상세 측정을 켤 때의 중앙값 |
| `paired_delta` | 각 쌍마다 `on`에서 `off`를 뺀 차이의 중앙값 |

상세 측정을 포함하지 않는 경우 환경명을 `esp-wrover-kit-replay`로 바꾸십시오. `mode` 열이 `plain`인 행은 첫 번째를 제외한 5회의 집계 결과입니다. 빌드를 바꾸면 측정을 끄더라도 소요 시간이 달라질 수 있습니다. 처리별 시간은 원인 조사에 사용하고, 고속화 효과는 `plain`끼리, 그리고 일반 Wi-Fi 버전에서 동일한 녹화를 재생한 결과로 확인하십시오.

### 고정 입력으로 측정 결과를 비교하기

ESP-WROVER-KIT의 80자리×30행, LCD 기록 40 MHz에서 변경 전(`35da31a`)과 변경 후(`3ff8c63`)를 비교했습니다. 입력으로는 동일한 바이트 문자열을 4,096바이트씩 주었습니다. 표는 각 데모의 시작 부분을 재생했을 때의 `plain` 중앙값입니다. USB 전송 시간은 포함하지 않습니다.

| 입력 | 바이트 수 | 변경 전(ms) | 변경 후(ms) | 단축률 |
| --- | ---: | ---: | ---: | ---: |
| `grid` | 242,571 | 358.438 | 302.987 | 15.5% |
| `view` | 231,473 | 581.666 | 409.423 | 29.6% |
| `qrcode` | 204,042 | 674.084 | 601.843 | 10.7% |
| `box` | 239,932 | 505.192 | 452.569 | 10.4% |
| `dragon` | 154,701 | 1,125.119 | 653.434 | 41.9% |
| 중앙값 합계 | 1,072,719 | 3,244.499 | 2,420.256 | 25.4% |

동일한 5개 항목에 대해 상세 측정하면, 렌더링 시 확인한 셀 수의 합계는 159,146에서 90,507로 감소했습니다. LCD로 보낸 셀 수는 39,052, 직사각형 수는 1,724로 변함이 없습니다. 논리 행 업데이트를 포함한 입력 분석 후 처리 시간(`sync`)은 중앙값 합계 기준으로 505.255 ms에서 211.534 ms로 단축되었습니다.

서로 다른 빌드의 측정값을 빼면, 측정 처리의 부하를 크게 추정하게 될 수 있습니다. 예를 들어 최적화 전에 선이나 점자를 그리는 `rules`를 시험해 보면, `plain`에서는 242.767 ms가 걸렸습니다. 상세 측정을 포함한 동일한 펌웨어에서는 `off`에서 313.285 ms, `on`에서 313.438 ms였습니다. 그룹별 차이의 중앙값은 0.159 ms입니다.

### Wi-Fi로 동일한 녹화를 재생하기

[일반 Wi-Fi 버전](../platforms/wrover-notcurses.md)에서 notcurses-demo 3.0.7의 전체 25개 파트를 녹화한 124,177,974바이트를 재생했습니다. 측정 시작은 PC에서 중계를 시작한 시점입니다. 재생 후 터미널의 상태와 커서 위치를 조회하고, 마지막 응답을 받을 때까지의 시간을 측정했습니다. 매번 기판을 재시작했으며, 테스트 순서는 그룹별로 바꿨습니다. 첫 번째 그룹은 변경 전 버전에서입니다.

| 구성 | 1회차(초) | 2회차(초) | 3회차(초) | 중앙값(초) | 중앙값에서의 실효 속도 |
| --- | ---: | ---: | ---: | ---: | ---: |
| 변경 전 | 398.970 | 399.790 | 399.211 | 399.211 | 311.058 kB/s |
| 변경 후 | 351.510 | 368.014 | 347.839 | 351.510 | 353.270 kB/s |

중앙값 기준으로 47.701초(11.9%) 단축되었고, 실효 속도는 13.6% 증가했습니다. 실효 속도는 입력 바이트 수를 소요 시간으로 나눈 값입니다. TCP 통신, 터미널 처리, LCD로의 렌더링을 포함합니다. 변경 후 최단과 최장의 차이는 20.175초이며, 통신을 포함한 측정에는 편차가 남아 있습니다.

6회 모두 재생 중인 응답 7,186바이트가 PC 버전과 일치했으며, 재생 후 커서는 30행 1자리에 있었습니다. 변경 후 데모 본체를 실행했을 때도 전체 25개 파트를 모두 완주했습니다. 데모가 생성하는 데이터의 양은 실행마다 달라지므로, 속도 비교에는 동일한 기록을 사용하십시오.

## Windows 실기기 준비하기

Windows 11의 amd64 PC와, 테스트에 사용할 GPU·모니터를 준비합니다. 화면·입력 테스트에서는 사용자가 로컬 콘솔에 로그인하고, 데스크톱의 잠금을 해제해 두십시오. agent는 해당 대화형 데스크톱에서 실행하십시오. 물리 화면 확인에는 Windows 서비스나 RDP 전용 세션을 사용하지 않습니다.

컨트롤러와 실기 모두에서 agent-rover 0.11.0을 사용합니다. 기본 연결 섹션은 `win11`입니다. [Win32 P2의 종속성 설정](../../../tests/p2/win32/package.json) 버전 관리 외의 `.agent-rover`로 연결 대상을 설정합니다.

```ini
[win11]
windows-test.example.invalid=<access-token>
```

SDK는 먼저 작업 디렉터리를 찾고, 파일이나 대상 섹션이 없으면 홈 디렉터리를 확인합니다. npm으로 실행하는 P2의 작업 디렉터리는 `tests/p2/win32/`입니다. 연결 설정의 자세한 내용은 agent-rover의 공식 설명에 있습니다. [연결 설정 파일](https://github.com/kekyo/agent-rover/blob/0.11.0/README_ja.md#接続設定ファイル) 기본 포트는 39397이며, 통신 본문은 암호화되지 않습니다. 연결 출처를 제한한 LAN이나 VPN 등을 사용하고, 토큰을 로그나 화면 기록에 포함하지 마십시오. [agent-rover의 통신 방식](https://github.com/kekyo/agent-rover/blob/0.11.0/README_ja.md#特徴)

OS 빌드, GPU·드라이버, 화면 배율, 사용할 폰트와 IME를 기록하고, 대상 창이 전경에 있는지와 실제 입력 대상을 확인합니다. 준비가 끝나면 리포지토리 루트에서 실행합니다.

```sh
make test-p2-win32
```

실기기가 사용 중이면 연결을 대기합니다. 테스트 본체 종료 후에는 보유한 process와 임시 영역을 회수하고, 변경된 화면·focus·pointer·설정을 원래대로 되돌린 뒤 연결을 해제합니다. 절단이나 화면 잠금으로 확인하지 못한 항목은 그 이유와 함께 기록해 주세요. Wine, 실제 Windows, GPU 실기기의 결과는 구분하여 기록해 주세요.

## 실패 및 미실행 기록

결과에는 대상 커밋, 명령, 환경, 종료 코드, 로그, PASS/FAIL/SKIP 및 이유를 남깁니다. 첫 실패와 재실행 성공은 둘 다 남기며, 재실행만으로 불안정한 동작이 사라졌다고 보지 않습니다.

컴파일러 경고, 런타임 환경 경고, 결함 주입에서 기대하는 진단을 구분하여 조사합니다. 실패가 계획 변경에서 비롯된 것인지, 기존 구현이나 실행 환경의 문제인지 확인하고, 필요하면 계획으로 되돌아갑니다. 환경을 모의한 테스트의 성공으로부터, 연결되지 않은 외부 서비스나 사용되지 않는 OS에서의 성공을 추정하지 않습니다.

[문서 목차](../index.md)
