# boxrig

애플리케이션에 터미널 기능을 추가하는 C99 라이브러리입니다.

![boxrig](./images/boxrig-128.png)

[![Project Status: Active – The project has reached a stable, usable state and is being actively developed.](https://www.repostatus.org/badges/latest/active.svg)](https://www.repostatus.org/#active)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

---

[English](./README.md) · [العربية](./README_ar.md) · [Español](./README_es.md) · [Français](./README_fr.md) · [हिन्दी](./README_hi.md) · [日本語](./README_ja.md) · 한국어 · [Português](./README_pt.md) · [Русский](./README_ru.md) · [简体中文](./README_zh-CN.md)

> [일본어 원문](./README_ja.md)을 기계 번역한 문서로, 일부 내용이 부정확할 수 있습니다. 오류를 발견하면 풀 리퀘스트로 알려 주세요.

## boxrig 소개

boxrig을 사용하면 셸이나 명령의 출력을 화면에 표시하고 키보드와 마우스로 조작할 수 있는 터미널 애플리케이션을 만들 수 있습니다.

글자 꾸미기, 스크롤, 이미지 표시, 입력기(IME) 연동, 텍스트 선택 등은 boxrig이 처리합니다. 로컬 셸에 연결하거나 원격 서버에 접속하는 터미널을 만들 수 있고, 텍스트 터미널 에뮬레이터도 구현할 수 있습니다.

`xterm`의 터미널 기능을 여러 환경에서 재사용할 수 있는 라이브러리로 만든 것과 비슷합니다. 최신 확장 이스케이프 시퀀스를 처리하고 터미널 UI 요소를 제공하며, 다양한 환경에 맞춰 사용할 수 있는 API를 갖추고 있습니다.

공개 API는 C99로 작성되어 있으며 C++이나 외부 함수 인터페이스(FFI)를 통해 호출할 수 있습니다.

## 기능

- UTF-8, 결합 문자, 이모지, 양방향 텍스트, 대체 글꼴을 활용한 다국어 표시
- 16색, 256색, RGB 색상, 글자 꾸미기, 커서, 스크롤 및 화면 전환
- Kitty graphics를 통한 터미널 내 이미지 표시
- 키보드 및 마우스 입력, 붙여넣기
- 텍스트 선택, 복사, 검색, 특정 문자열의 출현 감시, 인식 결과 강조 표시
- IBus, fcitx 5/4, Win32 IME를 통한 문자 입력 및 조합 중인 텍스트 표시
- 글꼴, 표시 색상, 배경, 투명도, 스크롤바 설정
- X11, Wayland, GTK 3/4, Windows(Win32) 지원
- [LovyanGFX](https://github.com/lovyan03/LovyanGFX) 백엔드를 통한 Arduino 및 ESP-IDF 지원
- OpenGL(GL3, EGL) 및 Direct2D/Direct3D 하드웨어 가속

다음은 예제 터미널 `boxrig_term`의 실행 화면입니다. 기능별 지원 범위는 [지원 현황](./docs/ko/compatibility.md)을 참고하세요.

boxrig에서 실행한 셸

![셸 표시 예시](./images/shell.png)

Kitty graphics를 통한 터미널 내 이미지 표시

![Kitty graphics를 통한 이미지 표시](./images/kitty-image-static.png)

투명한 배경

[elder-terms](https://github.com/kekyo/elder-terms/)에서 터미널 배경에 이미지를 겹치고 투명도를 적용한 예입니다.

![투명한 배경 예시](./images/transparent-background.png)

[scheme-cd-ripper cover-art](https://github.com/kekyo/scheme-cd-ripper/)가 Kitty graphics로 표시한 앨범 표지

![scheme-cd-ripper cover-art](./images/scheme-cd-ripper.png)

boxrig 개발팀이 만든 [elder-terms](https://github.com/kekyo/elder-terms/)는 boxrig의 다양한 기능을 활용하는 터미널입니다. 실제 애플리케이션에서 어떤 기능을 구현할 수 있는지 직접 확인해 보세요.

임베디드 기기에서 시험해 보려면 [ESP-WROVER-KIT](https://documentation.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp-wrover-kit/user_guide.html) 데모를 사용하세요.

![ESP-WROVER-KIT](./images/boxrig-wifi-with-kitty-graphics-compact.webp)

## 구현 예시

boxrig은 boxrig core와 boxrig UI라는 두 라이브러리로 구성됩니다.

- boxrig core는 바이트 시퀀스를 분석하고 해석해 문자, 속성, 화면과 스크롤 기록의 상태를 관리합니다. 윈도 시스템이나 입출력 장치에 의존하지 않아 자체 렌더링 환경에서도 사용할 수 있습니다. 문자열을 가져오거나 검색할 수 있고 입력을 전송용 바이트 시퀀스로 변환할 수도 있습니다. 실제 렌더링, 장치 입력, 통신은 애플리케이션에서 연결합니다.
- boxrig UI는 boxrig core를 바탕으로 특정 입출력 장치에 화면을 그리거나 입력을 받는 라이브러리입니다. API를 사용하면 적은 코드로 X11 위젯이나 Win32 컨트롤을 제어해 애플리케이션에 터미널을 쉽게 추가할 수 있습니다.

다음은 애플리케이션에서 발췌한 boxrig UI와 boxrig core 사용 예시입니다.

### 애플리케이션에 터미널 추가하기

X11에서는 터미널, UI 모델, 자식 창이 있는 컴포넌트를 차례로 만듭니다.

다음 예제는 X11 연결 `display`와 부모 창 `window`가 준비된 상태에서 boxrig UI를 사용합니다.

```c
    // boxrig UI 설정 가져오기
    boxrig_terminal_config config = boxrig_terminal_config_default();
    boxrig_x11_terminal_component_config ui_config =
        boxrig_x11_terminal_component_config_default();

    boxrig_terminal *terminal = NULL;
    boxrig_ui_model *model = NULL;
    boxrig_x11_terminal_component *component = NULL;
    ui_config.view.blink.text_enabled = false;
    ui_config.view.blink.cursor_enabled = false;

    // boxrig UI 초기화
    if (boxrig_terminal_create(&config, &terminal) != BOXRIG_STATUS_OK ||
        boxrig_ui_model_create(terminal, &model) != BOXRIG_UI_OK ||
        boxrig_x11_terminal_component_create_child(
            display, window, model, &ui_config, &component) != BOXRIG_UI_OK) {
        goto cleanup;
    }
```

컴포넌트를 부모 창 안에 배치하고 이벤트 처리 루프에 연결합니다. 문자를 표시하려면 수신한 데이터를 터미널에 전달하고 변경 사항을 동기화한 뒤 화면에 그립니다.

다음 코드는 “Hello boxrig UI!”를 빨간색으로 표시합니다.

```c
    // 글자색을 빨간색으로 지정하는 이스케이프 시퀀스가 포함된 문자열
    const uint8_t text[] = "\033[31mHello boxrig UI!\033[0m";

    size_t consumed = 0;
    boxrig_ui_component_frame_result frame;

    // 문자열을 boxrig에 전달하고 boxrig UI로 그리기
    if (boxrig_terminal_feed(terminal, text, sizeof(text) - 1, &consumed)
            != BOXRIG_STATUS_OK || consumed != sizeof(text) - 1 ||
        boxrig_ui_model_synchronize(model) != BOXRIG_UI_OK ||
        boxrig_x11_terminal_component_frame(component, &frame) != BOXRIG_UI_OK) {
        goto cleanup;
    }
```

종료할 때는 다른 객체를 참조하는 객체부터 해제합니다. 그런 다음 부모 창과 X11 연결을 닫습니다.

```c
cleanup:
    // 리소스 해제
    boxrig_x11_terminal_component_destroy(component);
    boxrig_ui_model_destroy(model);
    boxrig_terminal_destroy(terminal);
```

전체 예제는 [boxrig UI 단계별 가이드](./docs/ko/step-by-step/step-by-step-ui.md#첫-번째-버전의-구현)를 참고하세요.

### 화면 없이 터미널 출력 해석하기

boxrig core만으로도 제어 시퀀스를 해석한 뒤의 문자와 속성을 가져올 수 있습니다. 다음 코드는 글자색을 빨간색으로 지정한 문자열을 전달하고 첫 번째 셀에서 문자 `H`와 색상 번호 `1`을 읽습니다.

```c
    // boxrig 설정 가져오기
    boxrig_terminal_config config = boxrig_terminal_config_default();

    // 글자색을 빨간색으로 지정하는 이스케이프 시퀀스가 포함된 문자열
    const uint8_t text[] = "\033[31mHello\033[0m";

    boxrig_terminal *terminal = NULL;
    size_t consumed = 0;
    boxrig_cell_view cell;
    int result = 1;

    // boxrig core 초기화
    if (boxrig_terminal_create(&config, &terminal) != BOXRIG_STATUS_OK)
        return 1;

    // boxrig에 문자열을 전달하고 렌더링에 필요한 정보 가져오기
    if (boxrig_terminal_feed(terminal, text, sizeof(text) - 1, &consumed)
            != BOXRIG_STATUS_OK || consumed != sizeof(text) - 1 ||
        boxrig_terminal_get_cell(terminal, 0, 0, &cell) != BOXRIG_STATUS_OK)
        goto cleanup;

    // 읽어 온 정보를 표시하고 색상 확인하기
    if (cell.foreground.kind != BOXRIG_COLOR_INDEXED)
        goto cleanup;
    printf("%.*s color=%u\n", (int)cell.text_length, cell.text,
        (unsigned int)cell.foreground.index);
    result = cell.text_length == 1 && cell.text[0] == 'H' &&
        cell.foreground.index == 1 ? 0 : 1;
cleanup:
    // 리소스 해제
    boxrig_terminal_destroy(terminal);
    return result;
```

이 예제는 읽어 온 정보를 그대로 출력합니다. boxrig core를 사용할 때는 애플리케이션이 직접 터미널 화면을 그립니다. 예제처럼 글자색이 빨간색으로 지정된 것을 확인했다면 실행 환경이 제공하는 기능으로 해당 글자를 빨간색으로 그리면 됩니다.

전체 예제는 [boxrig core로 터미널 만들기](./docs/ko/step-by-step/step-by-step-core.md)를 참고하세요.

## 용도별 라이브러리 선택

| 목적 | 사용할 라이브러리와 구성 요소 |
| --- | --- |
| 기존 창에 터미널 추가 | boxrig UI와 X11, GTK 3/4, 네이티브 Wayland 또는 Win32용 컴포넌트 |
| 마이크로컨트롤러 화면에 터미널 표시 | [LovyanGFX용 boxrig UI](./docs/ko/platforms/lovyangfx.md). Arduino IDE, PlatformIO, ESP-IDF에서 같은 라이브러리를 사용하며 빌드할 때 기능을 선택할 수 있습니다. |
| 렌더링 직접 구현 | boxrig core. 필요에 따라 공통 UI나 렌더링 API 추가 |
| 셸이나 다른 프로세스와 통신 | 세션과 POSIX PTY 또는 Win32 PTY |
| OpenGL 또는 Direct3D 11 사용 | 해당 기술을 지원하는 렌더링 라이브러리 |

창, 이벤트 루프, 통신 상대는 애플리케이션에서 준비합니다. 각 구성 요소의 역할은 [기본 개념](./docs/ko/architecture.md)을 참고하세요. 운영체제 요구 사항은 사용하는 계층에 따라 다릅니다. 예를 들어 Windows에서 PTY를 사용하려면 Windows 10 버전 1809 이상이 필요합니다. 자세한 내용은 [지원 현황](./docs/ko/compatibility.md)에서 확인하세요.

Windows 애플리케이션과 함께 배포할 파일은 정적 링크와 DLL 중 어떤 방식을 사용하는지, 어떤 ConPTY를 선택하는지에 따라 달라집니다. [배포 조건](./docs/ko/reference/distribution.md)을 참고하세요.

---

## 시작하기

[시작하기 가이드](./docs/ko/getting-started.md)에서 환경과 사용 방법을 선택하세요. 소스에서 직접 빌드하려면 [빌드 및 설치](./docs/ko/building.md)로 이동하세요.

직접 애플리케이션을 만들며 배우려면 목적에 맞는 가이드를 선택하세요.

- [boxrig UI로 터미널 추가하기](./docs/ko/step-by-step/step-by-step-ui.md)
- [boxrig core로 터미널 만들기](./docs/ko/step-by-step/step-by-step-core.md)
- [기본 제공 터미널 예제 실행하기](./docs/ko/boxrig_term.md)
- [제어 시퀀스를 출력해 테스트하기](./docs/ko/boxrig_emitter.md)

## 자세한 사용법

[문서 목차](./docs/ko/index.md)에서 터미널을 추가하는 방법과 기능별 사용법, 지원 사양을 찾을 수 있습니다. 처음이라면 시작하기 가이드를 읽고 필요한 기능의 페이지로 이동하세요.

애플리케이션에 필요한 기능을 선택해 core의 코드 크기와 터미널별 메모리 사용량을 조절할 수 있습니다. UTF-8 이외의 인코딩을 사용하는 연결에는 터미널별로 변환기를 등록할 수 있습니다. [core 기능 선택과 크기](./docs/ko/core-features.md) 및 [문자 인코딩 변환기 사용법](./docs/ko/encoding-hooks.md)을 참고하세요.

---

## 라이선스

boxrig은 [MIT 라이선스](./LICENSE)로 배포됩니다. 함께 사용하는 라이브러리와 배포 패키지에 포함된 파일에는 각각의 라이선스가 적용됩니다. [타사 라이선스 안내](./packaging/licenses/README_ko.md)를 확인하세요.
