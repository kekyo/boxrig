# 환경별 대응 및 검증 범위

[English](../../en/reference/platform-support.md) · [العربية](../../ar/reference/platform-support.md) · [Español](../../es/reference/platform-support.md) · [Français](../../fr/reference/platform-support.md) · [हिन्दी](../../hi/reference/platform-support.md) · [日本語](../../ja/reference/platform-support.md) · 한국어 · [Português](../../pt/reference/platform-support.md) · [Русский](../../ru/reference/platform-support.md) · [简体中文](../../zh-CN/reference/platform-support.md)

boxrig core만으로 터미널 출력을 해석하는 구성, boxrig UI에서 표시하는 구성, PTY로 셸을 실행하는 구성에는 각각 다른 환경 조건이 있습니다. 이 표에서는 사용하는 구성에 따라 필요한 OS와 렌더링·입력 기능을 확인할 수 있습니다. 기능의 전체적인 개요는 [지원 현황](../compatibility.md), 포함 설정 절차는 [환경별 가이드](../index.md#애플리케이션과-통합하기)를 참조하십시오.

코드상의 이용 조건과 해당 기능을 확인하는 방법을 나누어 표시합니다. 실제로 표시나 입력을 이용할 수 있는지는 연결 대상의 기능, OS, 드라이버에도 달려 있습니다.

## core·UI·PTY의 요구사항

| 레이어 | 필요한 것 | 주요 확인 방법 |
| --- | --- | --- |
| core | C99, 표준 C 라이브러리. Unicode, PNG, 압축에 대한 의존성은 정적 라이브러리에 포함 | portable core 테스트 |
| 공통 UI | core. 특정 윈도우 시스템은 필요 없음 | 모델, 입력, 배치, 시계의 단위 테스트 |
| 환경별 UI | 다음 절의 렌더링·입력 라이브러리 | 컴포넌트, SDK, 화면의 테스트 |
| POSIX PTY | POSIX의 PTY 및 비블로킹 I/O | 세션과 자식 프로세스의 테스트 |
| Win32 PTY | ConPTY를 제공하는 실행 환경 | OS 기본 포함 버전 및 함께 포함된 버전을 구분한 테스트 |

빌드 방법은 [빌드와 설치](../building.md), 통신 채널 연결은 [세션](../sessions.md)을 참조하십시오.

## Linux와 각 프론트엔드

| 구성 | 빌드·연결 조건 | 주요 확인 방법 |
| --- | --- | --- |
| X11 | Xlib, Pango 1.50 이상, Cairo 1.18 이상, IBus 1.5.29 이상 | Xvfb에서의 렌더링·입력·클립보드 테스트 |
| GTK 3 | GTK 3.24 이상, 공통의 Pango·Cairo·IBus | GDK X11/Wayland, Cairo/OpenGL의 위젯·SDK 테스트 |
| GTK 4 | GTK 4.14 이상, 공통의 Pango·Cairo·IBus | GDK X11/Wayland, Cairo/OpenGL의 위젯·SDK 테스트 |
| 네이티브 Wayland | wayland-client 1.22 이상, xkbcommon 1.6 이상, Pango·Cairo·IBus | Weston에서의 렌더링·입력 테스트와, 시뮬레이션 서버에서의 프로토콜 테스트 |
| OpenGL | OpenGL 3.3 core 또는 OpenGL ES 3.0. GTK는 libepoxy, X11/Wayland는 EGL 등 | 소프트웨어 GL에서의 렌더링 테스트. GPU와 드라이버는 이용 환경에서 확인 |

Wayland 빌드는 고정된 wayland-protocols 1.50의 XML을 사용합니다. wayland-server는 테스트용입니다. xdg-shell과 창 장식, 임의의 libdecor 0.2 이상은 톱레벨 창을 가진 부속 터미널 측에서 사용합니다.

네이티브 Wayland 컴포넌트에는 `wl_compositor`, `wl_shm`, `wl_subcompositor`가 필요합니다. 생성 시에 없으면 사용할 수 없으며, 실행 중에 손실되면 치명적인 연결 상태로 처리합니다. 키보드와 포인터에는 seat, IME에는 text-input-v3, 복사에는 해당하는 data-device/primary-selection 프로토콜이 별도로 필요합니다.
viewporter와 fractional-scale은 조합하여 분수 배율을 지원합니다. 필요한 프로토콜이 없는 구성에서는 해당 기능을 사용할 수 없습니다.

text-input-v3의 interface version 2에서는 문절 속성을 다루고, version 1에서는 기존의 조합 중인 텍스트를 다룹니다. 프로토콜 정의만 업데이트해도, 연결 대상에 없는 기능은 늘어나지 않습니다. [프로토콜 원본](https://github.com/wayland-mirror/wayland-protocols/blob/1.50/unstable/text-input/text-input-unstable-v3.xml)과 [내장 절차](../platforms/wayland.md)를 참조하십시오. touch, DnD, HTML·이미지 클립보드에는 대응하지 않습니다.

## Windows의 계층별 조건

| 기능 | 코드상의 조건 | 주요 확인 방법 |
| --- | --- | --- |
| i686의 core·공통 UI·통신 기초 | Windows 2000을 기준. `_WIN32_WINNT=0x0500`, PE 5.0 | 산출물의 import 감사 및 core·공통 UI·session의 기능 테스트 |
| amd64의 동일한 기초 부분 | Windows XP x64를 기준. `_WIN32_WINNT=0x0502`, PE 5.2 | 산출물의 import 감사 및 core·공통 UI·session의 기능 테스트 |
| 표준 Win32 UI | Vista SP2+ Platform Update 또는 Windows 7 이후의 DirectWrite | Wine의 기능·렌더링 테스트. 실제 Windows는 P2 테스트에서 별도로 확인 |
| OpenGL 하위 창 | 기본 문자 렌더링 조건에 더해, OpenGL 3.3 core 또는 해당하는 WGL ES 확장에서 ES 3.0 | GPU, ICD, 픽셀 형식의 능력을 생성 시 확인 |
| D3D11 렌더러 | Windows 7 SP1+ Platform Update 이후의 Direct2D 1.1, BGRA 지원 디바이스 | 독립적인 renderer 테스트 |
| D3D11 컴포넌트 | HWND 스와프체인에는 DXGI 1.2. 알파 합성에는 Windows 8 이후의 DirectComposition | 컴포넌트·SDK 테스트. 최종 합성은 실기에서 확인 |
| OS 포함 ConPTY | Windows 10 1809 이후 | 동적으로 해결하며, 없는 경우에는 이용 불가 |
| 시스템 배경 | Windows 11 빌드 22621 이후 | 런타임에 배경 효과 기능을 조회 |

Windows 2000용 기본 부분에는 native UI와 ConPTY가 포함되어 있지 않습니다. 새로운 DirectWrite의 글꼴 fallback API가 없는 경우에는 기본 factory와 글꼴 목록을 사용합니다. 새로운 DPI API에도 런타임 대체 경로가 있습니다. [Windows 7 Platform Update](https://learn.microsoft.com/en-us/windows/win32/direct3darticles/platform-update-for-windows-7)에서도 DirectComposition이 제공되지 않으므로, D3D11의 렌더링과 배경 alpha 조건을 분리하고 있습니다.

기본 ABI는 `make test-win32-core-artifacts test-win32-ui-artifacts`이며, 결과물의 형식과 import를 감사합니다. import 감사와 Wine에서의 실행만으로는 각 구버전 OS에서의 동작을 확인한 것이 되지 않습니다. OS에 포함된 ConPTY와 함께 제공되는 버전의 선택에 대해서는 [배포 조건](./distribution.md)을 참조하십시오.

## 렌더링 방식과 투명도·배경 효과

| 구성 | 배경만 있는 알파 | OS 흐림 등 |
| --- | --- | --- |
| X11 | ARGB visual과 compositor가 필요 | 해당 윈도우 매니저에 대한 요구 사항 |
| GTK | GDK의 렌더링 대상과 compositor에 의존 | 임의의 provider. GTK 4 Wayland용 연결에는 추가 조건 |
| native Wayland | compositor가 surface의 alpha를 합성 | 해당 배경 효과 프로토콜이 필요 |
| Win32 표준 렌더링 | alpha 지원 DirectWrite 렌더링 및 layered child 등의 조건이 필요 | DWM과 대상 OS의 호환성이 필요 |
| Win32 OpenGL | WGL의 픽셀 형식 및 최종 윈도우 합성에 의존 | 상동 |
| Win32 D3D11 | composition swapchain 및 DirectComposition에 의존 | 상동 |

색에 알파를 설정했을 뿐이라면, 배경에 있는 데스크톱이 보이는 것은 아닙니다. 이는 문자를 포함한 창 전체의 투명도와도 별개의 기능입니다. 요구 사항과 실제 상태는 [배경](../background.md)과 [렌더링 방식](../renderers.md)에서 설명하고 있습니다. Wine에서 API가 성공한 결과를 Windows의 최종 합성과 동일하게 취급하지는 않습니다.

## IME·알림·클립보드·접근성

### IME 경로

| 경로 | 주변 문자열 및 편집 | 조건·제약 |
| --- | --- | --- |
| GTK 3/4 | 문서 참조 및 동기화 소유자로의 치환 | GTK 3 API는 선택 anchor를 전달하지 않음 |
| GTK 4＋일반 IBus 모듈 | 상동 | IBus 1.5.29-rc2의 독자 위젯 경로에서는 anchor가 엔진에 전달되지 않음 |
| 직접 IBus | cursor와 anchor를 전달하고, 터미널 내 후보를 표시 | IBus 연결이 필요 |
| 직접 fcitx 5 | cursor와 anchor, 동기화 치환, 장식이 적용된 조합 중인 텍스트, 페이지 후보 | 실행 중인 5계열에 연결. 후보 알림 수신까지는 CLIENT 표시 미확인 |
| 직접 fcitx 4 | 커서와 앵커, 동기 교체, 조합 중인 텍스트를 포함하는 문자열 패널 | 키보드로 후보를 조작합니다. SYSTEM 표시에서는 장식이 적용된 조합 중인 텍스트를 사용합니다 |
| native Wayland text-input-v3 | 삭제와 확정을 하나의 교체로 처리합니다 | 연결 대상 프로토콜이 필요합니다 |
| XIM | 해당 서버에 문맥 및 문자 단위 편집을 제공합니다 | 서버가 문자열 변환 능력을 공개하지 않으면 사용할 수 없습니다 |
| Win32 | DOCUMENTFEED, 선택한 문자열의 재변환 | 일반적인 IME 확정은PTY로 보낸다. 공통의 동기 소유자만으로는 전환되지 않는다 |

애플리케이션이 문서를 등록하지 않는 경우, 일반적인 확인 문자를PTY로 보냅니다. 컨텍스트만 공개하는 GTK/Wayland/대응 XIM에서는 문서 삭제를 거부하며, 이어지는 확인을PTY로 보내지 않습니다. 편집하려면 동기 소유자의 등록이 필요합니다. [입력과 IME](../input-ime.md)를 참조하십시오.

GTK/Wayland로 전달하는 컨텍스트에는 NUL을 포함하지 않습니다. Wayland/XIM으로 전달하는 창은 최대 4,000바이트이며, 전체 선택 영역이 들어가지 않으면 지원하지 않습니다. XIM의 로캘로 표현할 수 없는 요청도 거부합니다. GTK의 장식은 UTF-8 스칼라 경계를 사용하며, 잘못된 범위만 제외합니다. 256개 구간을 초과하는 장식은 생략합니다. Wayland version 2는 한 번의 done 내에서 서로 다른 128개 구간을 상한으로 하며, 초과할 경우에도 유효한 문자와 확정은 유지합니다.

GTK 자동 선택은 비어 있지 않은 `GTK_IM_MODULE`을 우선합니다. GTK 4 Wayland의 단어 표시에는 runtime의 GTK 4.23.4 이상과 text-input-v3 version 2가 모두 필요하며, 이를 충족하지 못하는 경우에는 직접 IBus/fcitx 5/4의 탐지 경로도 마련되어 있습니다. 경로 선택 조건은 [IME 선택의 구현](../../../src/gtk/ime_probe.c), 맥락 및 편집 이용 조건은 [입력과 IME](../input-ime.md)에서 확인할 수 있습니다.

IBus 1.5.29-rc2의 일반 GTK 4 경로에서는 기본 동기화 모드 취소 알림에 제약이 있습니다. 부속 터미널은 설정되지 않은 경우에만 `IBUS_ENABLE_SYNC_MODE=2`를 선택합니다. 라이브러리는 프로세스 환경을 변경하지 않습니다. [IBus의 동기화 처리](https://github.com/ibus/ibus/blob/1.5.29-rc2/src/ibusinputcontext.c#L1557)와 [GTK module](https://github.com/ibus/ibus/blob/1.5.29-rc2/client/gtk2/ibusimcontext.c#L945)가 출처입니다.

### 알림 및 클립보드

전체 5개 환경의 부속 터미널은 OSC 99를 알림 provider에게 전달합니다. Linux는 GLib/GIO를 사용한 비동기 freedesktop Notifications이며, Win32는 Shell의 알림 영역입니다. 기본값은 거부이며, 허용한 후에도 초기 5건, 2초마다 1건을 최대 5건까지 보충하는 제한이 있습니다. 동일한 비어 있지 않은 ID와 내용의 성공한 알림을 1초 이내에 재전송하면 OS로 중복 전송되지 않습니다. 표시 상태가 불분명하면 표시 중으로 처리합니다.

Win32 알림의 제목은 최대 63개의 UTF-16 코드 유닛, 본문은 255자입니다. 초과 시 대리 쌍을 분할하지 않고 생략합니다. OS 설정에 따라 표시되지 않을 수도 있습니다. [NOTIFYICONDATA](https://learn.microsoft.com/en-us/windows/win32/api/shellapi/ns-shellapi-notifyicondataw) 및 [freedesktop Notifications](https://specifications.freedesktop.org/notification-spec/latest/)를 참조하십시오.

| 구성 | 사용자의 복사·붙여넣기 | 부속 터미널의 OSC 52 |
| --- | --- | --- |
| X11/GTK 3/4 | PRIMARY와 CLIPBOARD | 해당 선택 대상에 쓰기. 읽기는 기본적으로 거부 |
| native Wayland | 프로토콜 및 입력 serial 조건 하에서 선택을 처리 | provider 미연결. 쓰기는 UNAVAILABLE, 읽기는 DENIED |
| Win32 | `CF_UNICODETEXT`. 줄바꿈은 필요에 따라 변환 | `c/s/0`을 시스템 클립보드에 대응. 읽기는 기본적으로 거부 |

UI의 기본 붙여넣기 한도는 8 MiB이며 전송을 재시도하는 단위는 4 KiB입니다. 예제 터미널은 core의 32 KiB/64 KiB 한도에 맞춰 명시적으로 설정합니다. 줄 바꿈을 LF로 통일하고 LF와 탭을 제외한 제어 문자를 제거합니다. 전송 대기 상태가 되어도 같은 붙여넣기 작업을 이어 갑니다. Win32에서는 `EmptyClipboard()`가 성공한 뒤 `SetClipboardData()`가 실패하면 기존 내용을 복원하지 못할 수 있습니다. 이는 [Windows 클립보드 작동 방식](https://learn.microsoft.com/en-us/windows/win32/dataxchg/clipboard-operations)에 따른 제약입니다.

GTK 3는 `ATK_ROLE_TERMINAL`을, GTK 4는 `GTK_ACCESSIBLE_ROLE_TERMINAL`를 설정합니다. 본문 노출을 활성화하면, GTK 3의 `AtkText`와 GTK 4의 `GtkAccessibleText`로부터 표시 중인 본문, 카렛, 선택 영역, 문자 속성, 변경 알림을 가져올 수 있습니다. 본문 노출은 기본적으로 비활성화되어 있습니다. GTK 4는 본문 좌표 가져오기와 보조 기술로부터의 카렛·선택 변경을 제공하지 않습니다. role만으로는 본문이 노출되지 않으며, 설정 방법과 범위는 [GTK](../platforms/gtk.md#지원-기술에서-본문을-가져오기)를 참조하십시오.

## 검증 방법과 실제 환경에서의 확인

일반 테스트와 Windows 실기의 P2 시험의 진입점은 [테스트 절차](../development/testing.md)를 참조하십시오. Xvfb, Weston, Wine 또는 모의 콜백을 통한 테스트에서는 렌더링, 입력, API의 상태 전이를 확인합니다. OS의 IME 후보 위치, 데스크톱과의 투명도 합성, GPU 드라이버의 동작은 사용하는 실제 환경에서도 확인하십시오.

일반적으로 GTK 4 Wayland의 OS 후보 위치는 [IBus의 정수 배율 처리](https://github.com/ibus/ibus/blob/1.5.29-rc2/client/gtk2/ibusimcontext.c#L1585)와 [GNOME Shell 46의 논리 좌표 처리](https://github.com/GNOME/gnome-shell/blob/46.0/js/ui/ibusCandidatePopup.js#L211)에 의존합니다. 분수 배율에서의 후보 위치는 터미널의 이동이나 포커스 변경을 포함하여 확인하십시오.

XIM의 문자열 변환은 모의 콜백의 성공만을 외부 서버와의 통신 성공으로 간주하지 않습니다. libX11 1.8.7의 응답 처리에는 NULL 참조와 복사원 문제가 있습니다. 대상은 [공식 소스](https://www.x.org/releases/individual/lib/libX11-1.8.7.tar.xz)의 `modules/im/ximcp/imCallbk.c`입니다. 문자열 변환 능력이 없는 IBus XIM 연결에서는 그 능력을 사용하지 않고 입력을 계속합니다.

## 외부 사양의 출처

위의 제약 외에도, [DirectWrite](https://learn.microsoft.com/en-us/windows/win32/api/dwrite/nn-dwrite-idwritefactory), [ConPTY](https://learn.microsoft.com/en-us/windows/console/createpseudoconsole), [DWM의 배경 효과](https://learn.microsoft.com/en-us/windows/win32/api/dwmapi/ne-dwmapi-dwm_systembackdrop_type), [GTK의 주변 문자열](https://docs.gtk.org/gtk4/method.IMContext.set_surrounding_with_selection.html), [Xlib의 문자열 변환](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html#String_Conversion_Callback)을 참조할 수 있습니다. 외부 API의 존재와 boxrig에서의 이용 조건은 본 표와 함께 확인하시기 바랍니다.

[문서 목차](../index.md)
