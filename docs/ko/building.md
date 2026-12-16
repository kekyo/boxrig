# 빌드와 설치

[English](../en/building.md) · [العربية](../ar/building.md) · [Español](../es/building.md) · [Français](../fr/building.md) · [हिन्दी](../hi/building.md) · [日本語](../ja/building.md) · 한국어 · [Português](../pt/building.md) · [Русский](../ru/building.md) · [简体中文](../zh-CN/building.md)

소스에서 boxrig을 빌드하고, 애플리케이션에서 사용할 헤더와 라이브러리를 준비하는 절차입니다. Linux상의 GCC와 GNU Make를 기본으로 하며, Windows용은 MinGW-w64로 크로스빌드합니다.

화면을 사용하지 않고 터미널 출력을 해석하는 경우나, 렌더링을 직접 구현하는 경우에는 boxrig core를 사용합니다. 기존 창에 통합하는 경우에는 boxrig UI와 대상 환경의 라이브러리를 추가합니다. 셸과 통신하는 구성에는 추가로 세션과PTY의 라이브러리가 필요합니다. 선택 방법은 [라이브러리의 구성](../../README_ko.md#용도별-라이브러리-선택), 생성 후에 테스트할 프로그램은 [시작하기](./getting-started.md)를 참조하십시오.

## 소스와 종속성 준비하기

```sh
git clone --recursive https://github.com/kekyo/boxrig.git
cd boxrig
```

이미 가져온 소스를 사용할 경우, 레포지토리 루트에서 `git submodule update --init`을 실행하십시오. 고정 버전의 종속 소스가 `deps/`에 배치됩니다. 외부 코드를 직접 수정할 필요는 없습니다.

Makefile이 참조하는 주요 개발 환경은 다음과 같습니다. 버전 조건은 이 소스 트리의 빌드 정의에 기반합니다. 사용하는 구성에 필요한 개발 패키지를 OS에 설치하십시오.

| 용도 | 필요한 것 |
| --- | --- |
| 공통 | GCC, GNU Make, Git, pkg-config |
| X11 | Xlib, XComposite, XRender, XFixes, GLib/GIO |
| Linux 문자 렌더링 | Pango 1.50 이상, Cairo 1.18 이상, PangoCairo, PangoFT2, Fontconfig |
| GTK 3/4 | GTK 3.24 이상/GTK 4.14 이상, IBus 1.5.29 이상, Wayland 클라이언트. 기본 GL 지원 구성에서는 libepoxy |
| 네이티브 Wayland | Wayland 클라이언트/서버 1.22 이상, xkbcommon 1.6 이상, IBus 1.5.29 이상, wayland-scanner, wayland-cursor |
| OpenGL | OpenGL 및 EGL 개발 패키지. Wayland 버전에서는 wayland-egl도 사용 |
| Windows | amd64용 및 i686용 MinGW-w64. C++로 작성된 샘플 부분에는 해당하는 g++도 사용 |
| SDK 설정 헤더 및 라이선스 정보 생성 | Node.js, npm, [생성 도구](../../tools/codegen/package.json)의 개발 종속성 |
| 배포용 패키지 생성 | Bash, tar, gzip, zip. Linux의 여러 타겟을 위해서는 Podman과 QEMU/binfmt |

공통 Makefile은 지정된 타겟 이외의 의존성도 설정을 불러올 때 조회합니다. 불필요한 UI를 링크하지 않는 경우에도 pkg-config의 부족 메시지가 표시될 수 있습니다. 먼저 도입하는 구성과 실행한 타겟을 확인하십시오.

기본 core에는 Unicode 처리용 utf8proc, PNG 이미지용 libpng 및 zlib를 포함하고, `libboxrig.a`에 통합합니다. core만 사용하는 애플리케이션에서는 X11이나 GTK를 링크할 필요가 없습니다. UI의 빌드 및 실행에 필요한 시스템 라이브러리는 위 표에서 환경별로 확인하십시오.

fcitx 5/4로의 직접 경로는 GLib/GIO의 D-Bus 통신을 사용하므로, fcitx용 개발 패키지는 필요하지 않습니다. 실행 시에는 사용하는 버전의 데몬과 입력 엔진이 필요합니다. 5.1.7, 5.1.12, 5.1.19 및 4.2.9.9에서 동작을 확인했습니다. Debian/Ubuntu에서 Mozc를 사용하는 경우, 5계열에는 `fcitx5`와 `fcitx5-mozc`, 4계열에는 `fcitx`와 `fcitx-mozc`가 필요합니다.
4계 X11에서 시스템 후보를 표시하는 경우, `fcitx-ui-classic` 등의 UI도 도입합니다. GTK로 입력을 위임하는 경우에는, 해당하는 GTK용 IME 모듈도 도입해 주십시오. 직접 연결과 위임의 대응 범위는 [입력과 IME](./input-ime.md)를 참조하십시오.

Linux 또는 Windows SDK를 설치하기 전에, 설정 헤더 등을 생성하는 도구를 준비합니다. `./build_package.sh --target win32`로 Windows 버전만 생성하는 경우에도 먼저 다음 명령을 실행하십시오.

```sh
npm ci --prefix tools/codegen
```

Wayland 확장의 정의는 고정된 [wayland-protocols 1.50](https://gitlab.freedesktop.org/wayland/wayland-protocols/-/tags/1.50)에서 생성합니다. 생성된 헤더 및 C 파일은 `build/`에 배치되며, 공개 SDK에는 포함되지 않습니다.

## Linux용으로 빌드하기

Linux용 라이브러리와 데모를 함께 작성하는 경우, 다음을 실행합니다.

```sh
make native
```

`make`만 실행하면 Linux용에 더해 Windows의 amd64/i686도 빌드합니다. Windows를 사용하지 않는 경우 `native`를 지정하십시오.

| 필요한 산출물 | 명령어 | 주요 출력 대상 |
| --- | --- | --- |
| core만 | `make core` | `build/libboxrig.a` |
| GTK 3 데모 | `make boxrig-term-gtk3` | `build/boxrig_term/gtk3/boxrig_term` |
| GTK 4 데모 | `make boxrig-term-gtk4` | `build/boxrig_term/gtk4/boxrig_term` |
| 네이티브 Wayland 데모 | `make boxrig-term-wayland` | `build/boxrig_term/wayland/boxrig_term` |
| X11 데모 | `make build/boxrig_term/x11/boxrig_term` | 위와 동일한 경로 |

공통 UI, 통신, POSIX 연결은 각각 `build/libboxrig-ui.a`, `build/libboxrig-session.a`, `build/libboxrig-posix.a`가 됩니다. 환경별 정적 라이브러리도 `build/`에 배치됩니다.

### Linux 공유 라이브러리 사용

core·UI·session·POSIX 공유 버전은 다음 명령으로 생성 및 설치할 수 있습니다.

```sh
make shared-base BUILD_DIR=/tmp/boxrig-build
make install-shared-base BUILD_DIR=/tmp/boxrig-build PREFIX="$HOME/.local"
pkg-config --cflags --libs boxrig-ui boxrig-posix
```

생성 대상은 `BUILD_DIR/shared/`입니다. 지정을 생략하면 `build/shared/`가 됩니다. 공유 버전용 PIC 객체를 사용하므로 일반 정적 빌드와 출력 대상이 분리됩니다. 설치 대상에는 공유 버전과 정적 버전이 모두 포함되며, 공유 버전의 SONAME은 `libboxrig.so.0` 등입니다. 배포 대상에는 사용하는 라이브러리의 `.so.0`과 그 의존성인 boxrig 라이브러리도 포함해 주십시오.
동일 디렉터리의 종속성을 로드할 수 있지만, 애플리케이션이 해당 디렉터리를 찾도록 하는 설정이 필요합니다. 표준 라이브러리 검색 경로, 애플리케이션의 RUNPATH 또는 `LD_LIBRARY_PATH`을 사용합니다.

`PREFIX`·`LIBDIR`·`INCLUDEDIR`·`PKGCONFIGDIR`에는 공백을 포함하지 않는 절대 경로를 지정하십시오. 스테이징에는 `DESTDIR`을 사용할 수 있습니다. 생성된 pkg-config 정보는 설치 위치로부터의 상대 경로이므로, SDK 전체를 이동해도 사용할 수 있습니다. 고유한 위치에 놓은 경우, `PKG_CONFIG_PATH`에 해당 `lib/pkgconfig`를 추가하십시오.
정적 버전의 종속성도 가져오는 경우에는 `pkg-config --static --libs`을 사용합니다. 공유 버전이 동일한 검색 위치에 있는 경우, 정적 링크를 선택하려면 컴파일러 및 링커 측의 설정도 필요합니다. 공개 API는 설치된 헤더에 선언된 함수입니다. `BOXRIG_PRIVATE_0`의 심볼은 애플리케이션에서 사용하지 않습니다. 동봉된 libpng·zlib·utf8proc는 공개되지 않으며, 애플리케이션이나 GTK가 사용하는 codec와는 독립적입니다.

Linux용 전체 15종을 공유 버전에서 사용할 경우, 다음을 실행합니다.

```sh
make shared
make install-shared PREFIX="$HOME/.local"
PKG_CONFIG_PATH="$HOME/.local/lib/pkgconfig" pkg-config --cflags --libs boxrig-x11-ogl
```

`make native` 단독으로는 정적 버전을 생성합니다. 공유 버전에는 위의 `shared`를 지정하십시오. 배포 패키지의 Linux SDK에는 다음의 총 15종류의 공유 라이브러리와 정적 라이브러리가 포함됩니다. 표의 이름에는 `lib`와 `.so.0`이 붙습니다. 링크 시에 사용하는 `.so`도 함께 포함합니다.

| 용도 | 라이브러리명 |
| --- | --- |
| 기초 | `boxrig`, `boxrig-ui`, `boxrig-session`, `boxrig-posix` |
| GTK 위젯 | `boxrig-gtk3`, `boxrig-gtk4` |
| X11·Wayland | `boxrig-x11`, `boxrig-wayland` |
| OpenGL 렌더링 | `boxrig-render-ogl`, `boxrig-x11-ogl`, `boxrig-wayland-ogl` |
| 알림·배경 효과 | `boxrig-notification`, `boxrig-background-wayland`, `boxrig-background-gtk3`, `boxrig-background-gtk4` |

일부 구성만 사용하는 경우 다음 대상을 지정합니다. 필요한 boxrig 의존 라이브러리도 포함됩니다.

| 필요한 구성 | 빌드 | 설치 |
| --- | --- | --- |
| 기본 4종류 | `shared-base` | `install-shared-base` |
| GTK3 또는 GTK4 | `shared-gtk3` 또는 `shared-gtk4` | `install-shared-gtk3` 또는 `install-shared-gtk4` |
| X11·Wayland | `shared-native` | `install-shared-native` |
| OpenGL과 X11·Wayland | `shared-opengl` | `install-shared-opengl` |
| 알림·배경 효과와 X11·Wayland | `shared-effects` | `install-shared-effects` |

GTK 위젯은 `GTK_OPENGL=0`으로 Cairo만 사용하는 구성도 선택할 수 있습니다. 생성되는 `.pc`의 버전은 `BOXRIG_VERSION`로 지정할 수 있으며, 배포 패키지에서는 `screw-up`이 획득한 버전이 됩니다. pkg-config 이름은 위의 라이브러리 이름과 동일합니다. 공유 링크에는 `pkg-config --cflags --libs`를, 정적 링크에 필요한 의존성도 함께 획득할 경우에는 `--static`을 추가합니다.

## Windows용으로 크로스빌드하기

```sh
make win32
```

한쪽만 필요한 경우에는 `make win32-amd64` 또는 `make win32-i686`를 사용합니다. 라이브러리는 `build/win32/amd64/` 또는 `build/win32/i686/`로, 터미널 데모는 `build/boxrig_term/win32/<arch>/`로 생성됩니다.

일반적인 PTY 연결은 Windows에 기본 포함된 ConPTY를 사용합니다. 빌드나 표준 SDK 설치에 NuGet에서 ConPTY를 가져오는 것은 필요하지 않습니다. Windows에서 실행하는 조건은 [지원 현황](./compatibility.md)을 확인하십시오.

## 배포용 패키지 생성

[Arduino 및 ESP-IDF용 boxrig UI](./platforms/lovyangfx.md)만 생성하려면 Git, GNU Make, C 컴파일러, Node.js 22.12 이상, npm, npx, zip을 준비한 후 `./build_package.sh --target arduino`을 실행합니다. 하나의 ZIP에 core, LovyanGFX용 UI, 스케치 예제, 일영 이용 가이드, utf8proc, libpng, zlib 및 각 라이선스를 수록합니다. Compact, VT, Kitty graphics의 선택은 이용 측의 빌드 시에 수행합니다.

추출한 라이브러리를 호스트에서 테스트하려면 `make test-arduino-package`을 실행하십시오. Arduino CLI에 Espressif의 ESP32 보드 환경과 LovyanGFX를 도입하고, PlatformIO도 준비하면, `make test-arduino-consumers`로 3가지 구성을 각 환경에서 배포 ZIP에서 빌드할 수 있습니다. 실제 기기로의 프로그래밍은 수행하지 않습니다.

Linux 버전은 배포 대상과 CPU별로 Podman 컨테이너로 생성합니다. 대상은 다음 9종류입니다. Windows 버전은 호스트의 MinGW-w64에서 기존과 같이 amd64 및 i686용으로 생성합니다.

| 배포처 | 릴리스 | CPU |
| --- | --- | --- |
| Debian | 13（trixie） | x86_64、i686、arm64、armv7l、riscv64 |
| Ubuntu | 24.04 | x86_64、arm64 |
| Ubuntu | 26.04 | x86_64、arm64 |

호스트에는 Podman, GNU Make, Git, tar, Node.js 22.12 이상, npm 및 npx가 필요합니다. Node.js는 [생성 도구의 종속 조건](../../tools/codegen/package-lock.json)을 충족하는 버전을 사용하십시오. 호스트와 다른 CPU용으로는 QEMU와 binfmt의 핸들러 등록도 필요합니다. 자세한 내용은 [Podman의 다중 아키텍처용 빌드](https://docs.podman.io/en/v4.9.3/markdown/podman-build.1.html)를 참조하십시오. Windows 버전도 생성하는 경우, 앞서 설명한 크로스빌드 환경을 준비하십시오.

먼저 종속 라이브러리를 포함한 이미지를 생성한 후, 그 다음에 패키지를 생성합니다.

```sh
./prereq.sh
./build_package.sh
```

`prereq.sh`는 생성된 이미지를 재사용합니다. 종속성을 업데이트할 경우 `./prereq.sh --force`로 다시 생성하십시오. 대상을 좁힐 경우, 둘 모두에 동일한 `--distro`, `--release`, `--arch`를 지정하십시오.

```sh
./prereq.sh --distro debian --arch i386,armhf,riscv64
./build_package.sh --target linux --distro debian --arch i386,armhf,riscv64 --jobs 8
```

각 필터는 쉼표로 구분하여 여러 개 지정할 수 있습니다. `amd64`는 `x86_64`, `i386`는 `i686`, `aarch64`는 `arm64`, `armhf`는 `armv7l`로 처리합니다. 릴리스로는 `13`, `noble`, `resolute`도 지정할 수 있으며, 각각 `trixie`, `24.04`, `26.04`에 해당합니다. `--list-targets`를 붙이면 이미지나 패키지를 만들지 않고 대상 목록을 확인할 수 있습니다.

`build_package.sh`는 필요한 서브모듈을 초기화합니다. Windows 버전만 생성하는 경우를 제외하고, `npm ci`도 실행합니다. 출력 대상은 리포지토리 바로 아래의 `artifacts/`입니다. 기본적으로 Linux 버전 9종, Windows 버전 2종, Arduino·ESP-IDF 공통 ZIP 1개를 생성합니다. 버전 번호는 [screw-up의 format 명령](https://github.com/kekyo/screw-up#format-command)을 `npx --yes screw-up format -f -e '{version}'`로 실행하여 획득합니다.

| 파일명 | 대상 |
| --- | --- |
| `boxrig-<version>-linux-<distro>-<release>-<arch>.tar.gz` | 지정된 배포 대상 및 CPU용 Linux SDK |
| `boxrig-<version>-win32-amd64.zip` | 64비트 Windows |
| `boxrig-<version>-win32-i686.zip` | 32비트 Windows |
| `boxrig-<version>-arduino.zip` | Arduino IDE, PlatformIO, ESP-IDF 공통 소스 라이브러리 |

예를 들어 Ubuntu 24.04의 x86_64 버전은 `boxrig-0.1.0-linux-ubuntu-24.04-x86_64.tar.gz`입니다. Linux 버전과 Windows 버전의 압축 해제 대상 디렉터리 이름에도 동일한 버전 번호가 포함됩니다. Arduino·ESP-IDF용 ZIP은 `boxrig/`에 압축 해제합니다. 이 폴더는 ESP-IDF의 컴포넌트로도 사용할 수 있습니다.
Linux 버전은 파일명에 기재된 배포처와 CPU에 맞춰 선택하십시오.

Linux 버전과 Windows 버전의 각 아카이브에는 대상 OS의 SDK, 터미널 데모, 에미터, 영어 README, 라이선스 문서가 포함됩니다. 사용 예제의 소스 코드는 동봉되지 않습니다. 리포지토리의 [examples/](../../examples/)를 참조하십시오. 일본어 문서는 동봉되지 않으며, README에서 웹상의 일본어 버전을 참조할 수 있습니다. Linux의 터미널 데모는 `bin/boxrig_term_x11`, `boxrig_term_gtk3`, `boxrig_term_gtk4`, `boxrig_term_wayland`입니다.
Windows 버전에는 `bin/boxrig_term.exe`와 런처를 포함합니다.

각 타겟은 순차적으로 처리합니다. `--jobs`는 하나의 타겟 내에서의 Make 병렬 수이며, 기본값은 `JOBS` 환경 변수이고, 지정되지 않으면 호스트의 CPU 수입니다. 선택한 모든 타겟이 성공한 후에 동일한 이름의 아카이브를 대체합니다. 컨테이너용 이미지가 아직 생성되지 않은 경우에는 필요한 `prereq.sh` 명령을 표시한 뒤 종료합니다.

Windows 버전만 생성할 경우 `./build_package.sh --target win32`을 사용합니다. 호스트의 개발 환경에서 Linux 버전을 생성할 경우 `./build_package.sh --target native`를 사용합니다. 이 경우 이름은 `boxrig-<version>-linux-<arch>.tar.gz`이며, `<arch>`는 `uname -m`의 결과입니다.

빌드를 수반하지 않는 스크립트 검증은 `bash tests/check_package_scripts.sh`에서, 전체 테스트는 `make -j1 test`에서 실행합니다. 전체 테스트의 패키지 검증은 호스트 Linux 버전과 Windows 버전을 대상으로 합니다.

## 필요한 모듈을 설치합니다

`PREFIX`로 설치 위치를 지정합니다. 시스템에 기록하지 않고 시험해 보려면, 레포지토리의 `build/` 하위를 지정할 수 있습니다.

```sh
make install-gtk4 PREFIX="$PWD/build/sdk-gtk4"
```

| 사용하는 구성 | 설치 대상 | pkg-config 이름 |
| --- | --- | --- |
| core의 정적 라이브러리만 | `install-core` | `lib/libboxrig.a`를 직접 지정 |
| GTK 3 | `install-gtk3` | `boxrig-gtk3` |
| GTK 4 | `install-gtk4` | `boxrig-gtk4` |
| 네이티브 Wayland | `install-wayland` | `boxrig-wayland` |
| OpenGL 렌더링 API | `install-render-ogl` | `boxrig-render-ogl` |
| X11 OpenGL 컴포넌트 | `install-x11-opengl` | `boxrig-x11-ogl` |
| Wayland OpenGL 컴포넌트 | `install-wayland-opengl` | `boxrig-wayland-ogl` |
| Win32 core | `install-core-win32-amd64` | `boxrig` |
| Win32 표준 UI | `install-win32-amd64` | `boxrig-win32` |
| Win32 OpenGL | `install-win32-opengl-amd64` | `boxrig-render-ogl`, `boxrig-win32-ogl` |
| Direct3D 11 렌더링 API | `install-render-d3d11-amd64` | `boxrig-render-d3d11` |
| Direct3D 11 컴포넌트 | `install-win32-d3d11-amd64` | `boxrig-win32-d3d11` |

Windows의 i686 버전은 타겟 끝부분을 `i686`으로 바꿉니다. 다른 아키텍처에는 별도의 설치 위치를 지정하십시오.

알림 및 GTK·Wayland 배경 효과에는 별도의 설치 대상도 있습니다. 사용할 때 [배경 가이드](./background.md)와 공개 헤더를 확인하십시오. 설치 대상이 없는 단독 구성은 소스 트리에서 생성한 라이브러리를 사용합니다. 대상 OS의 SDK를 한꺼번에 준비하는 경우에는 위의 `build_package.sh`를 사용합니다.

## 설치 위치에서 링크하기

공개 헤더는 `include/boxrig/`에, 라이브러리는 `lib/`에, pkg-config 정보는 `lib/pkgconfig/`에 배치됩니다.

```sh
export PKG_CONFIG_PATH="$PWD/build/sdk-gtk4/lib/pkgconfig${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}"
pkg-config --cflags --libs --static boxrig-gtk4
```

위의 개별 설치 대상에는 정적 아카이브가 배치됩니다. `--static`를 붙이면 아카이브에 필요한 종속 라이브러리도 가져올 수 있습니다. Linux에서 공유 버전도 사용할 경우 `install-shared`를 선택하십시오. 명령에 표시되는 시스템 라이브러리의 개발 패키지도 필요합니다. Ubuntu 24.04에서 GTK 등의 정적 종속성을 링크할 경우, D-Bus가 지정하는 `libsystemd`를 해결하기 위해 [`libsystemd-dev`](https://packages.ubuntu.com/noble/libsystemd-dev)도 설치하십시오.

Windows용의 경우 호스트 측 라이브러리가 섞이지 않도록, 대상 설치 위치만 지정합니다.

```sh
make install-win32-amd64 PREFIX="$PWD/build/sdk-win64"
PKG_CONFIG_LIBDIR="$PWD/build/sdk-win64/lib/pkgconfig" \
  pkg-config --cflags --libs --static boxrig-win32
```

`make install-*`로 설치하는 사용 예는 모듈마다 다릅니다. `share/boxrig/examples/`에는 Win32 실행 가능 예제나 각 환경의 외부 스크롤바용 헤더 등을 배치합니다. 모든 데모가 설치되는 것은 아닙니다.

Win32 UI를 정적 링크하는 경우, boxrig에서 유래한 추가 DLL은 필요하지 않습니다. OS에 포함된 ConPTY에도 추가 DLL이나 EXE는 필요하지 않지만, 임의의 boxrig DLL을 선택한 경우에는 해당 DLL을 함께 포함합니다. 함께 포함된 버전의 ConPTY를 명시적으로 사용하는 경우, 대상 아키텍처의 DLL, OS에 맞는 호스트, 라이선스 표시가 필요합니다. [ConPTY 배포 파일](../../deps/conpty/README.md)을 확인하십시오.

## 임의 기능 선택

### core의 기능을 선택하기

`make core`로 터미널 본체의 정적 라이브러리를 만들 수 있습니다. 사용 가능한 정의와 기본값은 설정 헤더에 있습니다. 기본 터미널은 Unicode를 처리하며 모든 터미널 기능을 사용할 수 있습니다. [설정 헤더](../../include/boxrig/config.h)

예를 들어, Unicode 표시와 확장 VT 제어를 사용하고, 이미지 처리와 libpng를 생략한 터미널을 빌드할 수 있습니다.

```sh
make core BUILD_DIR=build/text-terminal CPPFLAGS='-DBOXRIG_FEATURE_KITTY_GRAPHICS=0'
```

| 정의(접두사는 `BOXRIG_FEATURE_`) | 선택 가능한 내용 |
| --- | --- |
| `ENCODING_HOOKS` | `1`로 외부 문자 인코딩 변환기를 등록할 수 있습니다. 기본값은 두 셀 형식 모두 `1`입니다.[문자 인코딩과 생바이트](./terminal-io.md#문자-인코딩과-생바이트) |
| `KITTY_GRAPHICS` | `0`으로 이미지 처리와 libpng를 생략할 수 있습니다. |
| `TEXT_MONITOR`, `TEXT_RECOGNIZER` | 문자열의 출현 감시와 패턴 인식을 개별적으로 선택할 수 있습니다. 유니코드 구성에서는 둘 다 `0`으로 해도 일반 검색을 사용할 수 있습니다. |
| `HISTORY_DEFLATE`, `CHECKPOINT` | 스크롤 기록의 압축과 터미널 상태의 저장·복원을 개별적으로 선택할 수 있습니다. 이 둘과 이미지를 `0`으로 하면 zlib를 생략할 수 있습니다. 유지할 스크롤 기록의 행 수는 생성 시의 `scrollback_capacity`로 지정합니다. |
| `ALT_SCREEN` | `0`이면 주 화면만 확보합니다. |
| `EXTENDED_VT`, `LOG_CURSOR` | `EXTENDED_VT=0`일 때는 복귀·줄바꿈·뒤로 이동·탭, 줄바꿈 반복, 스크롤, 16색, 줄 삭제를 사용하는 로그 표시가 됩니다. `LOG_CURSOR=1`을 추가하면 커서 이동·표시 전환 및 화면 삭제도 사용할 수 있습니다. |
| `COMPACT_CELLS` | `1`에서는 1셀을 ASCII 문자 1바이트와 전경·배경색 각 4비트로 유지합니다. 셀에 쓰는 문자가 ASCII 범위를 벗어나면, 부호 위치 1개당 1열의 `?`가 됩니다. 다국어 본문이나 이모지를 표시하는 경우에는 기본 Unicode 셀을 사용합니다. |

소형 셀은 스크롤 기록이 없는 단일 화면용 core입니다. 이미지, 문자 모니터링·인식, 스크롤 기록 압축, 체크포인트, 대체 화면, 확장 VT의 기본값이 `0`이 됩니다. 렌더링 측은 `boxrig_terminal_take_dirty()`로 변경 범위를 가져오고, `boxrig_terminal_get_cell()`로 임의의 셀을 다시 읽을 수 있습니다. 소형 셀에서 화면 크기를 바꾸면 왼쪽 위를 기준으로 겹치는 범위가 남습니다.

배포할 때는 위와 동일한 `BUILD_DIR`와 `CPPFLAGS`를 지정하여 `make install-core`을 실행하십시오. 설치 대상의 `boxrig/config.h`에는 확정된 설정이 들어갑니다. SDK를 사용하는 앱은 이 헤더에서 이용 가능한 API를 판단할 수 있습니다. 구성별 코드·상수의 크기와 초기 힙은 동일한 드라이버에서 비교할 수 있습니다. [core의 기능 선택과 크기의 실측값](./core-features.md#구성별-코드-크기-및-메모리-사용량)

배포 대상에서 SDK를 소스에서 빌드하는 경우, 빌드 호스트에서 동일한 `CPPFLAGS`를 사용하여 `make package-codegen`을 실행할 수 있습니다. 생성된 `$(BUILD_DIR)/generated/include/boxrig/config.h`를 포함하고, 배포 대상의 Make에 `BOXRIG_PREGENERATED_CONFIG`로 해당 경로를 전달하면 라이브러리와 SDK가 동일한 설정이 됩니다.

### GUI의 렌더링 방식을 선택하기

GTK의 기본 빌드는 Cairo와 OpenGL 모두를 포함합니다. Cairo만을 사용하는 구성은 다음과 같이 만듭니다.

```sh
make GTK_OPENGL=0 boxrig-term-gtk3 boxrig-term-gtk4
```

다시 `GTK_OPENGL=1`을 지정하면 GL 지원 구성으로 돌아갑니다. 라이브러리 설정의 기본값은 Cairo이지만, 포함된 데모는 GL을 우선시합니다. 빌드에 포함하는 방식과 실행 시에 선택하는 방식을 구분하십시오.

네이티브 Wayland 데모는 기본값인 `WAYLAND_LIBDECOR=auto`로 libdecor 0.2 이상을 감지합니다. `1`은 도입을 필수로 하고, `0`은 사용하지 않습니다. libdecor는 데모의 장식에 사용하는 종속성이며, 일반 Wayland 컴포넌트 SDK에는 포함되지 않습니다.

## 빌드에 실패했을 때

pkg-config 오류는 지정된 개발 패키지의 유무와 버전을 확인합니다. Windows용 컴파일러가 없는 경우 MinGW-w64를 설치하거나, Linux 타겟만 지정하십시오.

빌드는 경고를 오류로 처리합니다. 경고를 비활성화하고 진행하기 전에, 사용 중인 컴파일러, 종속성 버전, 실행한 명령을 확인하십시오. 소스 트리의 파일과 다른 SDK의 헤더를 섞지 않도록 하는 것도 확인하십시오.

[문서 목차로 돌아가기](./index.md)
