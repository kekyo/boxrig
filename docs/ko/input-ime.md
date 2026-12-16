# 입력과 IME를 연결하기

[English](../en/input-ime.md) · [العربية](../ar/input-ime.md) · [Español](../es/input-ime.md) · [Français](../fr/input-ime.md) · [हिन्दी](../hi/input-ime.md) · [日本語](../ja/input-ime.md) · 한국어 · [Português](../pt/input-ime.md) · [Русский](../ru/input-ime.md) · [简体中文](../zh-CN/input-ime.md)

boxrig UI의 표준 컴포넌트를 사용하면 키나 마우스로 터미널을 조작하고, IME의 조합 중인 텍스트나 후보를 표시할 수 있습니다. OS로부터의 입력 수신은 컴포넌트가 담당하며, boxrig core가 입력을 터미널의 모드에 맞는 전송할 바이트 시퀀스로 변환합니다. 애플리케이션은 세션 등에서 그 전송할 바이트 시퀀스를 통신 상대방에게 전달합니다.

고유한 입력 경로를 만드는 경우, 일반 키 입력, 확정된 문자열, 붙여넣기를 구별하여 연결합니다. 일반 터미널 입력을 설명한 후, 애플리케이션이 본문을 소유하는 편집 문서로의 연결을 설명합니다.

## 키, 마우스, 붙여넣기 수신

독자적으로 받은 키는 `boxrig_key_event`, 마우스는 `boxrig_mouse_event`로서 core에 전달합니다. 다음은 확정된 `日本語`을 생성된 터미널의 전송 큐에 추가하는 함수입니다. 독자적인 입력 수신부터 호출하는 예이며, 표준 컴포넌트가 이미 처리한 입력에 중첩하여 호출할 필요는 없습니다.

```c
#include <boxrig/terminal.h>

boxrig_status commit_text(boxrig_terminal *terminal)
{
    const char text[] = "日本語";
    return boxrig_terminal_send_text(terminal, text, sizeof(text) - 1);
}
```

성공하면 전송 큐에 추가됩니다. 화면에 `日本語`이 직접 표시되는 것이 아니라, 통신 상대가 받아 응답한 내용이 화면에 반영됩니다. `WOULD_BLOCK`인 경우에는 전송을 진행한 후, 동일한 확정 입력을 한 번만 재시도하십시오.

붙여넣기는 BEGIN, CHUNK, END 단계를 사용합니다. 각 chunk는 완전한 UTF-8 문자를 포함해야 합니다. 네이티브 복사·붙여넣기와 송수신 줄바꿈 설정은 [송수신 설정](./terminal-io.md)에 정리해 두었습니다.

## 조합 중인 텍스트와 후보를 표시합니다

조합 중인 텍스트는 컴포지션으로서 표시 위에 겹쳐 표시합니다. 이는 터미널의 셀에 입력하면 통신 상대방의 출력과 구별할 수 없게 되기 때문입니다. 표준 컴포넌트는 IME에 맞춰 커서 표시와 후보 위치도 조정합니다. fcitx 4의 터미널 내 후보에서는 조합 중인 텍스트도 후보와 같은 패널에 표시합니다.

후보 표시 방침은 AUTO, SYSTEM, CLIENT입니다. CLIENT를 원하더라도 입력 경로가 후보를 제공할 수 없으면 앱 내 표시는 이용할 수 없습니다. 원하는 설정과 실제 candidate owner, 이유를 진단에서 확인합니다.

## 입력 경로 선택

| 환경 | 주요 입력 경로 | 확인할 정보 |
| --- | --- | --- |
| 네이티브 X11 | XIM | 연결 상태, 입력 소유자, 후보 소유자 |
| GTK 3/X11, GTK 3/4/Wayland | GtkIMContext, 직접 IBus, 직접 fcitx 5/4 | `get_ime_state()`의 route, reason, direct |
| GTK 4/X11 | GtkIMContext | 선택된 GTK 모듈 |
| 네이티브 Wayland | 컴포지터의 text-input, 직접 IBus, 직접 fcitx 5/4 | context의 입력 경로와 direct, 컴포넌트 후보 진단 |
| Win32 | IMM, 편집 문서용 TSF 연결 | 입력 능력, 재변환 및 편집 가능 여부 |

GTK와 네이티브 Wayland의 기본 정책은 AUTO입니다. GTK에서는 명시된 `GTK_IM_MODULE`과 GTK가 이미 선택한 fcitx 모듈을 우선시하고, 입력을 GTK에 위임합니다. GTK가 처리할 수 있는 Wayland 환경도 위임 대상입니다. 직접 연결이 필요한 경우에는 IBus와 fcitx 5/4를 감지합니다. 네이티브 X11은 계속해서 XIM을 사용합니다.

네이티브 Wayland의 AUTO는 후보 정책이 CLIENT가 아니고 text-input-v3 version 2를 사용할 수 있는 경우, 컴포지터를 통한 입력을 우선시합니다. CLIENT를 명시한 경우에는 직접 연결을 탐색합니다. 입력 경로를 WAYLAND으로 고정한 경우에는 해당 지정을 유지합니다.

직접 연결 AUTO에서는 해당 호스트에 적용되는 GTK 모듈, `XMODIFIERS`, 명시 주소의 순서로 선택 단서를 사용합니다. 명시 주소는 IBus의 `IBUS_ADDRESS`와 4계의 `FCITX_DBUS_ADDRESS`입니다. native Wayland는 `GTK_IM_MODULE`를 참조하지 않습니다. `fcitx`라는 모듈명이나 `@im=fcitx`는 4계와 5계 모두를 나타내므로, 실행 중인 서비스를 확인하여 세대를 선택합니다.

단서가 없고 여러 개의 독립된 서비스가 실행 중인 경우, 첫 번째 우선순위는 fcitx 5, IBus, fcitx 4입니다. 동일한 제공자의 호환 서비스는 중복으로 산정하지 않으며, 5 계열의 직접 연결을 우선시합니다. 선택 후 다른 서비스가 나타나더라도, 연결 중인 방식을 유지합니다. 검출을 위해 데몬을 시작하지는 않습니다.

애플리케이션은 GTK의 `BOXRIG_GTK_IME_FCITX5`/`BOXRIG_GTK_IME_FCITX4` 및 네이티브 Wayland의 `BOXRIG_WAYLAND_IME_FCITX5`/`BOXRIG_WAYLAND_IME_FCITX4`로 세대를 명시할 수 있습니다. IBus도 명시 지정의 대상입니다. 지정한 직접 연결 대상을 사용할 수 없는 경우, 다른 직접 연결 대상으로 전환하지 않고 프레임워크의 입력 경로를 사용합니다. GTK 4/X11의 명시 지정도 GTK의 해당 모듈로 위임됩니다. 렌더링 방식과 IME 방침은 별도로 선택합니다.

fcitx 4는 `DISPLAY`의 표시 번호에 해당하는 연결 대상을 사용합니다. `DISPLAY`가 없는 경우는 0입니다. `FCITX_DBUS_ADDRESS`을 설정하면 해당 주소를 우선시하며, 잘못되었거나 연결할 수 없더라도 다른 주소로 전환하지 않습니다. 지정이 없으면 fcitx 4가 저장한 연결 정보와 세션 버스를 확인합니다. 다른 로그인 세션의 환경 변수를 가져오지 마십시오. [fcitx 4의 연결 정보](https://github.com/fcitx/fcitx/blob/4.2.9.9/src/lib/fcitx-gclient/fcitxconnection.c)

진단의 `direct`에는 선택한 방식, 연결 상태, 선택 이유, 설정 충돌, 여러 후보, 호환 서비스 유무 및 요청·오류·컨텍스트 항목 수가 포함됩니다. `CONNECTING`은 감지 또는 연결 중이며, `UNAVAILABLE`은 대상 서비스를 사용할 수 없는 상태입니다. `DISABLED`이면 프레임워크에 위임하고 있습니다. `READY`일 때도 각 입력 대상의 컨텍스트 생성이 완료될 때까지 입력이 대기할 수 있습니다. 설정 이름만으로 사용 중인 경로를 판단하지 말고, route와 `direct.backend`를 확인하십시오.

fcitx 5의 클라이언트 후보는 수신된 페이지의 후보와 상하 보조 문자열을 표시합니다. 페이지 내 후보 수, 선택 위치 및 이전/다음 페이지의 유무를 처리하며, 총 후보 수나 절대 페이지 번호는 추측하지 않습니다.

fcitx 4에서는 조합 중인 텍스트와 커서, 후보, 상하 보조 정보를 하나의 문자열 패널에 표시합니다. 후보를 키보드로 선택하여 페이지 이동, 확정, 취소를 조작할 수 있습니다. 알림에 포함되지 않는 개별 후보의 선택 강조나 단어 구성 요소 장식은 재현하지 않습니다. 후보의 문자열은 분할하지 않고 표시하며, 진단의 후보 수는 0입니다. 고유의 렌더링 대상은 `boxrig_ui_candidate_snapshot`의 `STRING_PANEL` 형식과 `panel_text`, `panel_preedit`, `panel_cursor`를 사용합니다. 커서 위치는 UTF-8의 바이트 단위입니다. [4계열의 후보 알림](https://github.com/fcitx/fcitx/blob/4.2.9.9/src/lib/fcitx-gclient/fcitxclient.c#L1097), [후보 API](../../include/boxrig/ui/candidates.h)

4계열의 Wayland 직접 연결에서는 후보인 AUTO가 렌더링 가능한 클라이언트 패널을 선택합니다. SYSTEM을 명시한 경우의 위치는 시스템 측 UI에 의존하며, 모든 환경에서의 배치를 보장하지 않습니다. GTK 3/X11의 SYSTEM 표시에서는 장식이 있는 조합 중인 텍스트와 시스템 후보를 사용할 수 있습니다. [4계열의 상대 좌표 처리](https://github.com/fcitx/fcitx/blob/4.2.9.9/src/ui/kimpanel/kimpanel.c#L488)

두 세대 모두, 유효한 후보 알림을 수신할 때까지 소유자를 NONE, 이유를 UNCONFIRMED로 보고합니다. SYSTEM은 시스템 표시로의 위임을 나타내며, 팝업이 실제로 표시되었음을 보장하는 값은 아닙니다. fcitx 5의 4계열 호환 경로에는 문자열 패널을 제공하지 않는 구현이 있으므로, 일반적으로 AUTO 또는 5계열의 명시적 지정을 사용하십시오. [5계열의 4계열 호환 구현](https://github.com/fcitx/fcitx5/blob/5.1.12/src/frontend/fcitx4frontend/fcitx4frontend.cpp#L235)

연결 대상이 중단되면 조합 중인 텍스트와 후보를 삭제하며, 재연결하더라도 이전 표시나 전송된 키를 재사용하지 않습니다. 4계열의 포커스 상실 시 확정은 서버 설정을 따릅니다. 패널에 포함된 조작 안내를 확정 본문으로 보내지 않습니다.

X11에서 fcitx 5 클라이언트 후보를 사용하려면, 데몬 측의 `FCITX_X11_USE_CLIENT_SIDE_UI=True` 설정이 필요할 수 있습니다. Wayland에서도 컴포지터나 패널 환경에 따라 기능이 조정됩니다. 후보가 표시되지 않는 경우, 설정과 후보 소유자에 대한 진단을 확인하십시오. [fcitx 5의 후보 표시 기능 조정](https://github.com/fcitx/fcitx5/blob/5.1.7/src/frontend/dbusfrontend/dbusfrontend.cpp), [공식 Wayland 설정 가이드](https://fcitx-im.org/wiki/Using_Fcitx_5_on_Wayland)

## 애플리케이션의 편집 문서를 전달합니다

터미널의 표시 내용은 통신 상대방이 관리하므로, IME에서 요청한 삭제나 치환을 그대로 터미널 셀의 변경으로 대체하지 않습니다. 앱이 본문을 소유하는 에디터 용도에서는, 뷰의 editable document에 본문의 일부, 커서, 선택 영역, 문서 ID 및 revision을 공개합니다.

`boxrig_ui_editable_document_publish_context()`는 주변 문자열을 복사합니다. 위치는 UTF-8의 절대 바이트 위치이며, cursor와 anchor는 문자 경계에 배치합니다. 조합 중인 텍스트는 본문에 포함하지 않습니다. 본문을 변경하지 않고 선택만 변경하는 경우에도, 입력 상태의 generation은 별도로 업데이트됩니다.

작은 실행 예제는 [step-by-step 편집 문서](./step-by-step/step-by-step-ui.md)에 있습니다. [공개 헤더](../../include/boxrig/ui/editable.h)에는 용량, 경계, 실패 시 이전 상태를 유지하는 조건이 기재되어 있습니다.

## 확정 및 재변환 처리

동기 편집에서는 앱 소유자 콜백이 요청된 치환을 한 번만 적용하고 새로운 revision을 수락합니다. 실패할 경우 본문은 변경하지 않습니다. 콜백 내에서 I/O 대기, 중첩된 이벤트 루프, 뷰 변경 또는 폐기를 수행하지 마십시오.

재변환에서는 대상 문서 ID, revision, 선택 영역을 고정한 후 요청을 진행합니다. 반환된 치환 요청을 앱이 추출하여 적용, 거부, 이전 요청 중 하나로 완료합니다. 중간에 본문이나 입력 상태가 변경된 요청은 현재 문서에 적용하지 마십시오.

일반 터미널로의 전송과 편집 문서의 치환은, 어느 쪽에 확정을 전달하는지가 다릅니다. 하나의 확정을 양쪽 모두에 전달하지 않도록 해야 합니다.

Win32에서는 주변 문서의 공개나 선택 영역의 재변환을 연결하더라도, 일반적인 IME 확정은PTY로 보냅니다. 공통의 동기 편집 콜백을 등록했을 뿐이라면, 이 확정 대상은 전환되지 않습니다. 각 입력 경로의 차이는 [IME 대응표](./reference/platform-support.md#ime알림클립보드접근성)에서 확인하십시오.

## 환경별 제약 조건 확인

주변 문자열을 가져올 수 있는 것, 동기 편집이 가능한 것, 재변환할 수 있는 것은 각각 별개의 능력입니다. 네이티브 API, IME, 입력 경로, 앱 측 편집 소유자가 모두 갖춰져 있는지 확인하십시오.

대응 조건의 입구는 [호환성](./compatibility.md#ime의-주변-문자열-및-동기-편집)이며, 실행 시 선택 방법은 [부속 터미널](./boxrig_term.md)입니다. 처리 대기 중인 입력이나 클립보드를 유지한 채 종료하는 경우에는 [수명과 종료](./architecture.md#소유권-및-종료)에 따라 알림 대상을 분리합니다.

[문서 목차](./index.md)
