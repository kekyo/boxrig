# SDK를 사용한 애플리케이션의 배포

[English](../../en/reference/distribution.md) · [العربية](../../ar/reference/distribution.md) · [Español](../../es/reference/distribution.md) · [Français](../../fr/reference/distribution.md) · [हिन्दी](../../hi/reference/distribution.md) · [日本語](../../ja/reference/distribution.md) · 한국어 · [Português](../../pt/reference/distribution.md) · [Русский](../../ru/reference/distribution.md) · [简体中文](../../zh-CN/reference/distribution.md)

boxrig을 포함한 애플리케이션의 배포 패키지는 core만 사용하는지, UI나PTY를 추가하는지에 따라 달라집니다. 이 페이지에서는 현재 준비할 수 있는 SDK를 보인 후, 링크 시와 실행 시의 종속성, OS별 포함 항목, 라이선스를 설명합니다. SDK 생성 절차는 [빌드와 설치](../building.md), 첫 사용 예는 [SDK용 README](../../../README_pack.md)를 참조하십시오.

## 현재 제공하는 SDK 및 모듈

SDK는 헤더, 라이브러리, pkg-config 정의, 사용 예제, 라이선스 자료를 임의의 프리픽스에 설치하는 형식입니다. 모든 기능을 포함하는 공통 아카이브를 다운로드할 수 있다는 설명은 아닙니다.

| 구성 | 설치 대상·pkg-config명 |
| --- | --- |
| 정적 core만 | `install-core`. 포함된 설정 헤더와 `libboxrig.a`를 사용하여 직접 링크합니다.[기능을 지정하여 SDK를 만들기](../core-features.md#기능을-지정하여-sdk를-만들기) |
| Linux 공유 버전의 기초 4 라이브러리 | `install-shared-base`. `boxrig`, `boxrig-ui`, `boxrig-session`, `boxrig-posix` |
| Linux 공유 버전의 GTK | `install-shared-gtk3`/`install-shared-gtk4`, 두 버전 모두라면 `install-shared`. `boxrig-gtk3`/`boxrig-gtk4` 및 기본 4개 라이브러리 |
| GTK 3/4 | `install-gtk3`/`install-gtk4`, `boxrig-gtk3`/`boxrig-gtk4` |
| 네이티브 Wayland | `install-wayland`, `boxrig-wayland` |
| 공통 OpenGL 렌더러 | `install-render-ogl`, `boxrig-render-ogl` |
| X11/Wayland의 OpenGL 컴포넌트 | `install-x11-opengl`/`install-wayland-opengl`, `boxrig-x11-ogl`/`boxrig-wayland-ogl` |
| Windows용 core, 표준 component | `install-core-win32-{amd64,i686}`, `install-win32-{amd64,i686}`. `boxrig`, `boxrig-win32` |
| Windows용 OpenGL | `install-win32-opengl-{amd64,i686}`. `boxrig-render-ogl`, `boxrig-win32-ogl` |
| Windows의 D3D11 | `install-render-d3d11-{amd64,i686}`, `install-win32-d3d11-{amd64,i686}`. `boxrig-render-d3d11`, `boxrig-win32-d3d11` |

기존의 install 타겟은 정적 라이브러리를 제공합니다. Linux의 공유 버전 타겟과 배포 패키지에는 core·UI·session·POSIX·GTK3·GTK4의 `.so.0`도 포함됩니다. Windows의 OpenGL에는 DLL과 import library 구성도 있습니다. D3D11의 현재 설치는 정적 라이브러리입니다. 대상 ABI별로 prefix를 나누십시오.

## 링크 시와 실행 시의 종속성

헤더는 `include/boxrig/`, 라이브러리와 `.pc`는 `lib/`와 `lib/pkgconfig/`, 사용 예는 `share/boxrig/examples/`, 라이선스 자료는 `share/licenses/boxrig/`에 들어갑니다. 모듈에 따라 포함되는 사용 예가 다릅니다.

`.pc`는 자신의 위치로부터 프리픽스를 구하기 위해 디렉터리 단위로 이동할 수 있습니다. Linux 공유 버전의 6개 `.pc`는 `BOXRIG_VERSION`로 버전을 지정할 수 있으며, 배포 패키지에서는 배포 버전과 일치합니다. 그 외의 `.pc`는 `0.0.0`입니다. Windows용 링크에서는 `PKG_CONFIG_LIBDIR`를 대상 SDK에만 설정하고, 호스트 Linux의 `.pc`를 섞지 마십시오.
정적 링크 추가 의존성은 `pkg-config --static --libs`에서 가져옵니다.

정적 라이브러리를 링크하더라도 GTK, Pango, Cairo 등의 시스템 공유 라이브러리까지 실행 파일에 포함되는 것은 아닙니다. 필요한 런타임 종속성은 선택한 구성에 따라 달라집니다.

기본 core에는 utf8proc, libpng, zlib가 포함됩니다. 소형 셀에서는 utf8proc를 생략합니다. libpng는 이미지에, zlib는 이미지·스크롤 기록 압축·체크포인트에 사용되므로, 선택한 기능에 따라 링크 대상이 달라집니다. [제3자 라이선스](#제3자-라이선스-및-출처)

## Linux에서 배포하는

core의 Unicode, PNG, 압축에 대한 종속성은 `libboxrig.a`와 `libboxrig.so.0`에 포함되며, codec의 심볼은 공유 버전에서 공개되지 않습니다. 공유 버전을 사용하는 경우, 필요한 boxrig의 `.so.0`을 같은 디렉터리에 배치하십시오. 애플리케이션의 RUNPATH나 `LD_LIBRARY_PATH` 등을 통해 해당 디렉터리를 라이브러리 검색 경로로 지정하십시오.
공개 헤더에 없는 `BOXRIG_PRIVATE_0` 함수는 애플리케이션에서 사용하지 않으며, SDK 내 라이브러리는 동일한 버전으로 맞춥니다. UI를 사용하는 애플리케이션에는 선택한 X11, GTK, Wayland, Pango, Cairo, IBus 등의 공유 라이브러리가 필요합니다. OpenGL에는 대상 환경의 EGL/GL과 드라이버도 필요합니다.

첨부 터미널의 URL 실행에는 cardio를 사용하지만, 내장 애플리케이션은 자신의 호스트 처리를 선택할 수 있습니다. 첨부 터미널의 모든 종속성을 core만 사용하는 앱에 부과할 필요는 없습니다.

배포 시 라이선스 취급은 감사가 완료된 [제3자 라이선스 자료](../../../packaging/licenses/README_ko.md)에 따라 실제로 사용하는 구성을 확인하십시오. 시스템 공유 라이브러리의 이용과 해당 라이브러리 자체의 포함·정적 링크에서는 확인해야 하는 조건이 다릅니다. [LGPL 2.1 원문](https://www.gnu.org/licenses/old-licenses/lgpl-2.1.html)도 참조할 수 있습니다.

## Windows에서 배포하는

표준 정적 링크에서는 boxrig 자체의 DLL이 필요하지 않습니다. OpenGL의 DLL 구성을 선택한 경우, 링크한 DLL과 필요한 런타임을 해당 ABI로 함께 포함합니다. 실행 파일이 추가한 종속성을 포함하여 import를 확인하십시오.

부속 터미널은 `boxrig_term.exe`와 같은 위치에 있는 `boxrig_term_launcher.exe`를 사용합니다. 이 런처는 데모의 자식 프로세스 시작용이며, SDK를 이용하는 애플리케이션 전반에 필수인 파일은 아닙니다.

DirectWrite, DWM, Direct3D, OpenGL은 OS나 드라이버가 제공합니다. boxrig의 파일만 두고는 오래된 OS에 이러한 기능을 추가할 수 있는 것이 아닙니다. 배경 투명도 및 GPU 렌더링에 필요한 조건은 [환경별 대응](./platform-support.md)으로 나누어 두었습니다.

## OS에 포함된 ConPTY와 함께 제공되는 버전을 선택하세요

기본값은 `BOXRIG_WIN32_PTY_RUNTIME_SYSTEM`이며, OS에 포함된 ConPTY를 동적으로 로드합니다. 이 구성에서는 Microsoft의 DLL이나 실행 파일을 포함하지 않습니다.

| 선택 | 동작 |
| --- | --- |
| SYSTEM | OS 포함 버전 사용 |
| PACKAGED_PREFERRED | 지정된 디렉터리의 포함 버전을 우선합니다. 대상 파일이나 기능을 사용할 수 없는 조건에서는 OS 포함 버전으로 돌아갑니다 |
| PACKAGED_REQUIRED | 포함 버전만 사용하며, 실패 시에는 OS 포함 버전으로 돌아가지 않습니다 |

PREFERRED는 모든 실패를 숨기는 설정이 아닙니다. 접근 권한, 리소스 부족 등의 실패나, 이미 시작된 자식 프로세스를 다시 실행하기 위한 전환은 수행하지 않습니다. 진단에서 표시되는 host 후보 정보도 실제로 시작된 프로세스에 대한 증명과는 구별합니다. 설정의 정의는 [pty.h](../../../include/boxrig/win32/pty.h)를 참조하십시오.

임의의 `make conpty-runtime-assets`은 Makefile에서 고정된 ConPTY 1.24.260710001을 가져와 SHA-256을 대조합니다. `conpty.dll`은 애플리케이션의 ABI에, `OpenConsole.exe`는 OS의 아키텍처에 맞춥니다. 배포 시에는 필요한 x86/x64/arm64 호스트 구성을 유지하고, `LICENSE.conpty.txt`와 `NOTICE.conpty.md`도 포함하십시오.
[대상 패키지](https://www.nuget.org/packages/Microsoft.Windows.Console.ConPTY/1.24.260710001)와 [대응하는 상류 릴리스](https://github.com/microsoft/terminal/releases/tag/v1.24.11911.0)가 출처입니다.

## 제3자 라이선스 및 출처

boxrig은 [MIT License](../../../LICENSE)입니다. 서드파티 코드와 데이터의 조건은 각각의 원문을 유지합니다. SDK의 `share/licenses/boxrig/`에는 utf8proc, libpng, zlib, Unicode, 구성별 Wayland, cardio, MinGW-w64, GCC 등의 자료가 들어갑니다.

취득 원본 URL과 해시는 [sources.json](../../../packaging/licenses/sources.json)에 있으며, 구성별 설명은 [제3자 라이선스 자료](../../../packaging/licenses/README_ko.md)에 있습니다. GCC 런타임에는 [GCC Runtime Library Exception](https://www.gnu.org/licenses/gcc-exception-3.1.html)도 관련됩니다. 다른 버전의 툴체인으로 배포하는 경우, 해당 버전의 원문과 대조하십시오.

## 제공되지 않은 배포 기능

SDK는 Makefile의 install 타겟으로 생성할 수 있으며, `build_package.sh`로 아카이브할 수도 있습니다. Linux 공유 버전은 SONAME과 심볼의 version을 가지지만, 버전 간 ABI 호환성 보장이나 호환성 검사의 자동화는 제공하지 않습니다.

[문서 목차](../index.md)
