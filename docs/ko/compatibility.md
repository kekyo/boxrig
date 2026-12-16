# 지원 현황

[English](../en/compatibility.md) · [العربية](../ar/compatibility.md) · [Español](../es/compatibility.md) · [Français](../fr/compatibility.md) · [हिन्दी](../hi/compatibility.md) · [日本語](../ja/compatibility.md) · 한국어 · [Português](../pt/compatibility.md) · [Русский](../ru/compatibility.md) · [简体中文](../zh-CN/compatibility.md)

[README의 기능](../../README_ko.md#기능)에 대해, 사용 가능한 범위와 필요한 구성을 확인하기 위한 개요입니다. 문자나 이미지의 제어 시퀀스를 boxrig core에서 해석하고, boxrig UI에서 표시나 입력을 통합할 수 있습니다. 먼저 기능의 개요를 확인한 후, 이용할 환경의 조건으로 넘어가 주세요. 제어 시퀀스의 세부 사항, OS의 최소 조건, 검증 환경은 말미의 참조처에 정리해 두었습니다.

## 대응표 읽는 방법

"대응"은 공개 API 또는 부속 구현에서 다루는 기능을 의미합니다. OS, 렌더링 방식, 입력 메서드, 애플리케이션 측의 연결에 따라 이용 조건이 달라집니다. 코드상의 최소 조건과 실행하여 확인한 환경은 동일하지 않습니다.

## 터미널 기능 개요

문자열의 가져오기·검색 및 입력 열로의 변환은 core만으로도 사용할 수 있습니다. 폰트에 의한 표시, 조합 중인 텍스트나 후보, 선택 영역의 장식에는 UI를 사용합니다. 셸과의 통신, 제목·알림 등의 OS 조작은 애플리케이션 측에서 연결합니다.

| 용도 | 대응하는 내용 | 상세 |
| --- | --- | --- |
| 문자와 제어 | UTF-8, 결합 문자, 이모지, ANSI 색상, RGB 색상, 장식, 깜박임, 화면과 스크롤 기록 | [제어 시퀀스](./reference/terminal-sequences.md) |
| 입력 | 줄 바꿈 설정, 키 설정, Kitty keyboard, 붙여넣기, 마우스, 포커스 | [송수신 설정](./terminal-io.md) |
| 본문 활용 | 스냅샷, 선택, 정확 일치 검색, 출현 모니터링, 범위를 제한한 정규 표현식 인식 | [문자열](./text.md) |
| 이미지 | Kitty graphics의 정지 이미지, 배치, 외부 전송, 애니메이션 | [이미지 사양](./reference/graphics.md) |
| 호스트 연동 | 제목, 링크, 클립보드, 알림, 외부 이미지 요청 | [호스트 연동](./host-integration.md) |
| 외관 | 글꼴, 확대, 배경, 투명도, 색 보정, 커서 및 선택 영역 | [문서 목차](./index.md) |

## 환경별 차이

[LovyanGFX용 boxrig UI](./platforms/lovyangfx.md)는 Arduino와 ESP-IDF에서 사용할 수 있습니다. Compact 버전은 ASCII와 16색 로그 표시를, VT 버전은 UTF-8, RGB 지정, 터미널 응답 및 입력을 지원합니다. 문자의 폭과 내장 폰트로 표시할 수 있는 글리프의 범위는 별개입니다. 실기에서 검증한 것은 ILI9341이 탑재된 ESP-WROVER-KIT입니다. 다음의 데스크톱용 기능 대응표는 임베디드 버전에는 적용되지 않습니다.

UI는 X11, GTK 3, GTK 4, 네이티브 Wayland, Win32에 통합할 수 있습니다. 표준 렌더링 외에도 임의의 OpenGL과 Windows의 Direct3D 11을 선택할 수 있습니다. core만이라면 창이나 렌더링 라이브러리는 필요하지 않습니다.

배경 효과, 후보 창, 클립보드, 접근성은 OS 측 기능에도 의존합니다. [환경별 대응표](./reference/platform-support.md)에서 이용 조건을 확인하십시오.

## IME의 주변 문자열 및 동기 편집

조합 중인 텍스트의 표시와 일반적인 IME 확정 문자 전송을 지원합니다. 애플리케이션이 편집 문서를 등록한 경우, 주변 문자열 참조 및 동기 편집도 이용할 수 있습니다.

주변 문자열만 전달하는 연결과, 편집 요구를 확정할 수 있는 소유자의 연결은 다릅니다. GTK 3/4, native Wayland, XIM에서는 편집 소유자를 연결한 경우 문서의 삭제·확정을 한 번만 실행합니다. Win32에서는 주변 문서나 재변환을 처리하지만, 일반적인 IME 확정은PTY로의 전송을 계속합니다. 공통의 설정 함수가 있다고 해서 모든 환경의 편집 경로가 같아지는 것은 아닙니다.

[입력과 IME](./input-ime.md)에는 연결 절차를, [환경별 대응](./reference/platform-support.md#ime알림클립보드접근성)에는 입력 메서드별 조건을 기재하고 있습니다.

## Windows의 계층별 최소 요구 사항

core와의 통신 기초 부분, 문자 렌더링, GPU 렌더링의 경우 ConPTY에서는 필요한 Windows 버전이 다릅니다. 오래된 OS용으로 core를 링크할 수 있다는 이유만으로 터미널 데모 전체도 작동한다고 판단하지 마십시오.

SDK의 i686 기초 부분은 Windows 2000을, amd64는 Windows XP x64를 기준으로 합니다. 표준 UI에는 DirectWrite가, D3D11에는 Direct2D 1.1 등이 필요하며, OS에 포함된 ConPTY는 Windows 10 1809 이후입니다. 자세한 버전과 확인 범위는 [Windows의 계층별 조건](./reference/platform-support.md#windows의-계층별-조건)을 참조하십시오.

<a id="osc-99-desktop-notification"></a>

## 알림 처리

OSC 99의 제목, 본문, 식별자, 표시 조건, 긴급도를 파싱합니다. 부속 터미널은 총 5개 환경에서 알림 제공자에게 연결하지만, 기본적으로는 표시를 거부합니다. `BOXRIG_ALLOW_NOTIFICATIONS=1`로 실행한 경우에만 허용하며, 빈도도 제한합니다.

알림의 파싱 능력에 대한 문의는 OS의 표시 허용을 의미하지 않습니다. 자세한 내용은 [제어 시퀀스](./reference/terminal-sequences.md#osc-99-알림) 및 [환경별 대응](./reference/platform-support.md)을 참조하십시오.

## 미지원

sixel과 iTerm2의 이미지는 프린터 출력을 지원하지 않습니다. GTK 3/4는 터미널의 role에 더하여, 기본적으로 비활성인 본문 노출을 제공합니다. 활성화하면 표시 중인 본문, caret, 선택 영역, 문자 속성 및 변경 알림을 보조 기술로부터 가져올 수 있습니다. GTK 4의 본문 좌표 가져오기와 보조 기술로부터의 caret·선택 변경은 제공하지 않습니다. 설정 방법과 범위는 [GTK](./platforms/gtk.md#지원-기술에서-본문을-가져오기)를 참조하십시오.

정규 표현식 인식에는 구문과 처리량의 제한이 있으며, 완전 일치 검색에는 Unicode case folding이나 정규화의 검색 옵션이 없습니다. 과거의 [검색 변환의 시제품](./search-capability-prototype.md)은 공개 기능으로 취급하지 않습니다.

## 상세 사양 안내

| 알아보고 싶은 내용 | 문서 |
| --- | --- |
| 수신하는 제어 시퀀스, 응답, 전송 키 | [제어 시퀀스](./reference/terminal-sequences.md) |
| 이미지 형식, 배치, 전송, 용량 | [이미지 사양](./reference/graphics.md) |
| OS, IME, 렌더링의 조건 및 검증 범위 | [환경별 대응](./reference/platform-support.md) |
| 용도에 맞는 공개 헤더 | [API 색인](./reference/api.md) |
| 동봉물, 실행 시 의존성, 라이선스 | [배포 조건](./reference/distribution.md) |

[문서 목차](./index.md)
