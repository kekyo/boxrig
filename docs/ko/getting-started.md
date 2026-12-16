# 시작하기

[English](../en/getting-started.md) · [العربية](../ar/getting-started.md) · [Español](../es/getting-started.md) · [Français](../fr/getting-started.md) · [हिन्दी](../hi/getting-started.md) · [日本語](../ja/getting-started.md) · 한국어 · [Português](../pt/getting-started.md) · [Русский](../ru/getting-started.md) · [简体中文](../zh-CN/getting-started.md)

Arduino나 ESP-IDF에서 마이컴 화면에 터미널을 표시하는 경우, [LovyanGFX용 도입 절차](./platforms/lovyangfx.md)부터 시작하십시오.

boxrig UI에서 셸을 표시하는 예와, boxrig core에서 문자와 색을 읽어오는 예를 시도해 봅니다. 먼저 [README의 기능과 표시 예](../../README_ko.md#기능)를 보고, 만들고 싶은 애플리케이션에 가까운 구성을 선택해 주세요. C99 프로그램을 빌드할 수 있다는 것을 전제로 하고 있습니다.

## 만들 것을 선택하기

터미널을 창에 내장하려면 boxrig UI에서 시작하십시오. 글꼴 및 입력 처리를 갖춘 컴포넌트를 X11, GTK 3/4, 네이티브 Wayland, Win32 애플리케이션에 배치할 수 있습니다.

독자적인 렌더링 환경이나 화면을 가지지 않는 파싱 처리에는 boxrig core를 사용합니다. 터미널로 전송된 바이트 시퀀스를 해석하여 문자, 색상, 커서 등의 상태를 가져올 수 있습니다.

| 테스트 구성 | 이 페이지에서 확인할 결과 | 구현 학습 가이드 |
| --- | --- | --- |
| boxrig UI | X11 창에서 셸을 조작하기 | [UI용 단계별 가이드](./step-by-step/step-by-step-ui.md) |
| boxrig core | 창을 열지 않고 `H color=1`을 출력하기 | [core용 단계별 가이드](./step-by-step/step-by-step-core.md) |

셸을 조작하려면 표시 외에도 PTY와 같은 통신 채널이 필요합니다. core 생성과 자식 프로세스 시작은 별개의 작업입니다. [구성 요소의 역할](./architecture.md)도 참조하십시오.

## 필요한 환경과 SDK를 준비하기

소스 트리에서 시도하는 경우, Git, GCC, GNU Make, pkg-config를 준비하고, [빌드 절차](./building.md)에 따라 종속 소스를 가져옵니다. 이후의 명령은 리포지토리 루트에서 실행합니다.

```sh
git submodule update --init
make build/libboxrig.a
```

이제 core의 정적 라이브러리를 준비할 수 있습니다. 터미널 파싱에 X11이나 GTK를 링크할 필요는 없습니다. 다만, 현재의 공통 Makefile은 설정을 읽을 때 각 UI 의존성을 pkg-config로 확인합니다. 의존성 부족 메시지가 나타난 경우, [빌드 환경 표](./building.md#소스와-종속성-준비하기)에서 확인하십시오.

SDK를 설치한 경우, 해당 SDK의 공개 헤더와 라이브러리를 사용할 수 있습니다. 현재 제공하는 설치 경로와 pkg-config 이름은 [설치 목록](./building.md#필요한-모듈을-설치합니다)을 참조하십시오. 소스 트리를 사용하지 않고 SDK에서 시험해 보려면, [SDK용 README의 사용 예](../../README_pack.md#your-first-example)로 넘어가십시오. 아래에서는 소스 트리에서 준비한 라이브러리와 실행 예를 사용합니다.

## 최소 사용 예제 실행

### UI에서 셸 표시

X11을 사용할 수 있는 환경에서 다음을 실행하면, 셸을 조작할 수 있는 터미널 창이 열립니다. UI용 단계별 가이드의 모든 단계를 정리한 실행 예입니다.

```sh
make -C docs/ja/step-by-step
./docs/ja/step-by-step/simple_ui_term
```

`simple_ui_term`은 boxrig UI에 의한 표시와 입력에 셸 실행 및 PTY 통신을 결합하고 있습니다. 처음에는 고정 문자열을 표시하는 프로그램부터 만들고 싶은 경우, [첫 번째 버전의 구현](./step-by-step/step-by-step-ui.md#첫-번째-버전의-구현)으로 진행하십시오. X11 이외의 환경에서 표시를 시도하는 경우, [boxrig_term의 실행 방법](./boxrig_term.md#각-환경에서-실행)에서 선택할 수 있습니다.

### core에서 문자와 색상을 가져오기

화면을 열지 않고 색 지정을 포함한 터미널 출력을 해석하는 예입니다. [README의 core의 예](../../README_ko.md#화면-없이-터미널-출력-해석하기)는 함수 본문에서 발췌한 것입니다. `hello_core.c`에 `#include <boxrig/terminal.h>`과 `#include <stdio.h>`를 기술하고, `int main(void) { ... }`의 본문에 예제 코드를 넣습니다. `include/`와 `build/libboxrig.a`를 사용하여 다음과 같이 빌드합니다.

```sh
cc -std=c99 -Wall -Wextra -Wpedantic -Werror \
  -Iinclude hello_core.c build/libboxrig.a -o hello_core
./hello_core
```

실행 결과는 다음과 같습니다.

```text
H color=1
```

이 예제는 빨간색 텍스트 지정을 포함한 `Hello`를 터미널에 출력하고, 왼쪽 위 셀을 읽어들이고 있습니다. 제어 시퀀스 자체는 셀에 나타나지 않으며, 문자 `H`와 팔레트의 색 번호 `1`로서 가져올 수 있습니다.

## 실행 결과 확인하기

core의 예는 종료 코드 0으로 성공을 반환합니다. 색 번호와 문자를 실제로 읽어 판정하기 때문에, 컴파일이 되었다는 사실만을 성공 조건으로 하고 있지는 않습니다.

UI 예제가 화면을 열지 못하는 경우, X11 연결이 사용 가능한지, 필요한 글꼴이 있는지 확인하십시오. Wayland에서는 XWayland를 사용하는 방법도 있지만, 네이티브 Wayland의 내장 방법과는 다릅니다. 대상 환경이 X11이 아니라면, [첨부 데모 실행 방법](./boxrig_term.md)에서 사용할 프론트엔드를 선택하십시오.

## 다음 가이드 선택

| 다음에 수행할 작업 | 읽을 문서 |
| --- | --- |
| 작은 터미널을 단계적으로 만들기 | [UI용 step-by-step](./step-by-step/step-by-step-ui.md) |
| 직접 셀을 렌더링하기 | [core용 step-by-step](./step-by-step/step-by-step-core.md) |
| 어떤 처리를 애플리케이션에서 구현할지 알기 | [기본 개념](./architecture.md) |
| 빌드 구성이나 설치 위치를 변경하기 | [빌드와 설치](./building.md) |
| 특정 기능 사용하기 | [문서 목차](./index.md) |

[문서 목차로 돌아가기](./index.md)
