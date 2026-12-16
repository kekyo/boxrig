# boxrig 문서

[English](../en/index.md) · [العربية](../ar/index.md) · [Español](../es/index.md) · [Français](../fr/index.md) · [हिन्दी](../hi/index.md) · [日本語](../ja/index.md) · 한국어 · [Português](../pt/index.md) · [Русский](../ru/index.md) · [简体中文](../zh-CN/index.md)

boxrig은 애플리케이션에 터미널 기능을 추가하는 C99 라이브러리입니다. [README](../../README_ko.md)에서 주요 기능과 실행 화면, UI와 core를 사용하는 짧은 코드 예제를 볼 수 있습니다. 이 목차에서 기능별 가이드와 환경별 통합 방법, 세부 지원 사양을 찾아보세요.

## 처음 사용하기

기존 창에 터미널을 추가하려면 boxrig UI를 사용하세요. 직접 화면을 그리거나 화면 없이 데이터를 처리하려면 boxrig core를 사용하세요. [시작하기](./getting-started.md)에서 실행 결과를 확인한 뒤 단계별 가이드를 따라 작은 애플리케이션을 만들 수 있습니다.

| 문서 | 내용 |
| --- | --- |
| [README](../../README_ko.md) | boxrig의 주요 기능과 짧은 코드 예제 |
| [시작하기](./getting-started.md) | 구성 선택과 예제 실행 |
| [빌드 및 설치](./building.md) | 소스, 의존성, SDK, 링크 준비 |
| [core 기능과 크기 조절](./core-features.md) | 빌드할 때 선택할 수 있는 기능, 구성별 코드 크기와 메모리 사용량 |
| [기본 개념](./architecture.md) | core, UI, 통신 계층과 애플리케이션의 역할 |

## 기능 추가하기

화면 없이 boxrig core만 사용해도 텍스트를 가져오거나 검색하고 송수신 방식을 설정할 수 있습니다. 글꼴, 배경, IME, 선택 영역 표시는 boxrig UI가 처리합니다. 각 가이드는 기능과 코드 예제를 먼저 소개한 뒤 설정과 사용 조건을 설명합니다.

| 문서 | 내용 |
| --- | --- |
| [송수신 설정](./terminal-io.md) | 줄 바꿈, 키의 전송할 바이트 시퀀스, 문자 인코딩 |
| [외부 문자 인코딩 변환기 사용](./encoding-hooks.md) | 변환 범위 선택, C99 등록 예, 로그, 생 바이트, 연결 중 전환 |
| [문자열의 획득·선택·검색](./text.md) | 본문 획득, 정확 일치 검색, 모니터링, 인식 |
| [임의 문자열의 정규 표현식 대조](./regex.md) | 터미널을 사용하지 않는 UTF-8 대조, 진단, 분할 실행 |
| [입력과 IME](./input-ime.md) | 조합 중인 텍스트, 후보, 앱 소유 문서 편집 |
| [폰트와 배치](./fonts-and-layout.md) | 폰트, 문자 크기, DPI, 행과 열 수 |
| [호스트 연동](./host-integration.md) | 제목, 클립보드, 알림, 외부 이미지 |
| [배경](./background.md) | 배경색, 이미지, 투명도, OS의 배경 효과 |
| [표시색 보정](./color-filters.md) | 뷰별 색상 변경 |
| [커서와 선택 영역](./decorations.md) | 모양과 외관 설정 |
| [깜박임](./blinking.md) | 문자와 커서의 깜박임 |
| [스크롤바](./scrollbars.md) | 표준 바와 앱 측 바 |

## 애플리케이션과 통합하기

[UI 단계별 가이드](./step-by-step/step-by-step-ui.md)에서는 고정 문자열을 표시하는 것부터 시작해 터미널을 만듭니다. 렌더링도 직접 구현하려면 [core 단계별 가이드](./step-by-step/step-by-step-core.md)를 참고하세요.

[boxrig_term](./boxrig_term.md)은 환경별 화면 표시, 입력, 셸과의 통신을 한데 모은 터미널 예제입니다. 직접 실행해 화면과 동작을 확인하고 소스 코드에서 애플리케이션과 연결하는 방법을 살펴보세요.

| 문서 | 내용 |
| --- | --- |
| [통신 세션](./sessions.md) | PTY 또는 자체 통신 채널의 송수신, 대기, 종료 |
| [X11](./platforms/x11.md) | 상위 창 및 이벤트 루프와의 연결 |
| [GTK 3/4](./platforms/gtk.md) | 위젯 배치 및 프레임 처리 |
| [네이티브 Wayland](./platforms/wayland.md) | 하위 서피스, 이벤트 대기, 상위 커밋 |
| [Win32](./platforms/win32.md) | 하위 창, 메시지, DPI |
| [LovyanGFX의 터미널](./platforms/lovyangfx.md) | Arduino 및 ESP-IDF에서의 도입, Compact 버전과 VT 버전의 선택, 글리프 및 입출력 설정 |
| [ESP-WROVER-KIT와 notcurses-demo](./platforms/wrover-notcurses.md) | Linux와 ESP32 간에 데이터를 양방향으로 중계하고, 터미널의 응답을 PC 버전과 비교 |
| [렌더링 방식](./renderers.md) | 표준 렌더링, OpenGL, 독자적인 렌더링 대상 |
| [Direct3D 11 컴포넌트](./d3d11-component.md) | GPU에서 렌더링하는 Win32 하위 창 |
| [Direct3D 11 렌더러](./d3d11-renderer.md) | 애플리케이션이 소유한 텍스처에 출력 |

## 지원 사양 확인하기

[지원 현황](./compatibility.md)에서 제어 시퀀스와 환경별 지원 범위를 확인하세요. [boxrig_emitter](./boxrig_emitter.md)는 테스트용 제어 시퀀스를 출력하는 도구입니다.

| 문서 | 내용 |
| --- | --- |
| [제어 시퀀스](./reference/terminal-sequences.md) | 수신하는 제어 시퀀스, 조회, 입력 프로토콜 |
| [이미지 사양](./reference/graphics.md) | Kitty graphics의 전송, 배치, 용량, 응답 |
| [환경별 대응](./reference/platform-support.md) | OS, 렌더링, IME, 알림 등의 조건과 검증 범위 |
| [API 색인](./reference/api.md) | 용도별로 선택하는 공개 헤더 |
| [배포 조건](./reference/distribution.md) | SDK의 구성, 실행 시 의존성, 동봉물 및 라이선스 |
| [배포 패키지용 README](../../README_pack.md) | SDK에서 첫 번째 예제를 실행하는 방법 |

## boxrig 개발 및 검증

| 문서 | 내용 |
| --- | --- |
| [테스트 절차](./development/testing.md) | 전체, 기능별, SDK, GUI 및 실기기 확인 |
| [내부 설계](./development/internals.md) | 모듈, 상태, 전송 순서, 렌더링 리소스 관리 |
| [문자 처리 측정](./text-workload-measurements.md) | 검색·감시·인식·복사의 처리량과 보유량 |
| [검색 변환의 시제품 평가](./search-capability-prototype.md) | Unicode 변환의 채택 여부와 공개 기능과의 차이 |
