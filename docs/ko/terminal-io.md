# 송수신할 문자와 키를 설정합니다

[English](../en/terminal-io.md) · [العربية](../ar/terminal-io.md) · [Español](../es/terminal-io.md) · [Français](../fr/terminal-io.md) · [हिन्दी](../hi/terminal-io.md) · [日本語](../ja/terminal-io.md) · 한국어 · [Português](../pt/terminal-io.md) · [Русский](../ru/terminal-io.md) · [简体中文](../zh-CN/terminal-io.md)

Enter나 붙여넣기 시의 줄바꿈, 수신하는 줄바꿈, 문자 인코딩을 통신 상대에 맞추기 위한 설정입니다. 예를 들어, Enter로 LF를 보내는 기기와의 연결에 사용할 수 있습니다. 줄바꿈과 키의 초기값은 터미널 생성 시에 지정합니다. 외부 문자 인코딩 변환기는 생성 후에 등록합니다. Enter·삭제 키·화살표 키의 설정은 생성 후에도 일괄로 변경할 수 있습니다. 동일한 터미널을 표시하는 여러 뷰는 동일한 송수신 규칙을 사용합니다. UI의 색이나 글꼴과는 독립된 설정입니다.

## 수신과 송신의 차이

수신 시에는 통신 상대방으로부터 도착한 바이트 문자열을 `feed()`에 전달합니다. 송신은 키, 확인 문자, 붙여넣기 등을 송신 큐에 추가하는 작업입니다. 키만 보낸 것만으로는 화면을 다시 그리지 않습니다.

다음은 Enter를 LF, 붙여넣기를 CRLF, 수신된 CRLF를 한 번의 줄 바꿈으로 처리하는 터미널을 생성하는 함수입니다. UI는 사용하지 않으며, 통신 처리를 연결하기 전의 설정 부분을 나타냅니다. 성공 시 반환되는 터미널을 애플리케이션에서 보유하고, 사용 후에는 `boxrig_terminal_destroy()`로 해제합니다.

```c
#include <boxrig/terminal.h>

boxrig_status create_line_terminal(boxrig_terminal **terminal_out)
{
    boxrig_terminal_config config = boxrig_terminal_config_default();
    config.input.enter_newline = BOXRIG_NEWLINE_LF;
    config.paste_newline = BOXRIG_NEWLINE_CRLF;
    config.receive_newline = BOXRIG_RECEIVE_NEWLINE_CRLF;
    return boxrig_terminal_create(&config, terminal_out);
}
```

설정은 생성 시 복사되며, RIS나 DECSTR로 재설정해도 유지됩니다. 생성 후에 현재 보유한 `config`를 덮어쓰더라도 터미널에는 반영되지 않습니다.

## Enter 및 붙여넣기 줄 바꿈

| 설정 | 기본값 | 선택 가능한 동작 |
| --- | --- | --- |
| `input.enter_newline` | `BOXRIG_NEWLINE_TERMINAL` | 터미널의 모드 20을 따르거나, CR/LF/CRLF로 고정 |
| `paste_newline` | `BOXRIG_NEWLINE_LF` | 붙여넣기 본문의 LF를 CR/LF/CRLF로 변환 |

Enter의 TERMINAL 설정에서는 mode 20이 비활성이면 CR, 활성이면 CRLF입니다. 고정 설정은 mode 20에 따라 변경되지 않습니다. Kitty의 키 보고 및 application keypad의 Enter는 각각 해당 프로토콜을 따릅니다.

붙여넣기에서는 TERMINAL 지정을 받지 않습니다. 표준 UI는 클립보드 내의 CR과 CRLF를 LF로 정규화하며, core가 전송 대상의 개행 문자열로 변환합니다. bracketed paste의 시작·종료 열에는 이 변환을 수행하지 않습니다. `send_text()`에도 붙여넣기 설정은 적용되지 않습니다.

## 수신 CR/LF

지정된 값의 접두사는 `BOXRIG_RECEIVE_NEWLINE_`입니다.

| 값 | CR 결과 | LF 결과 |
| --- | --- | --- |
| `TERMINAL`, 기본값 | 같은 줄의 시작 | 다음 줄. mode 20이 활성화되어 있으면 시작으로 이동 |
| `STANDARD` | 같은 줄의 시작 | 다음 줄의 같은 열 |
| `LF` | 같은 줄의 시작 | 다음 줄의 시작 |
| `CR` | 다음 줄의 시작 | 다음 줄의 같은 열 |
| `CRLF` | 다음 줄의 시작 | 다음 줄의 시작. 단, 바로 앞의 CR과의 조합은 한 번만 |

CRLF 설정에서는 CR과 LF가 별개의 `feed()`로 나뉘더라도 인접해 있으면 한 번입니다. 사이에 NUL이나 ESC를 포함하는 다른 바이트가 있으면 두 번이 됩니다. VT, FF, IND, NEL 또는 제어 문자열의 내용에는 이 설정을 적용하지 않습니다.

[줄 바꿈 실행 예제](../../examples/core/newline.c)는 `make example-newline`로 만들 수 있습니다. `build/examples/newline`에서 전송할 바이트 시퀀스와 수신 후의 커서 위치를 확인할 수 있습니다. PTY를 거치지 않으므로, OS의 줄 바꿈 변환과 구별하여 관찰할 수 있습니다.

## 키의 전송할 바이트 시퀀스를 변경합니다

`input.key_mappings`에는 상하좌우 키와 모디파이어에 대한 길이가 지정된 바이트 문자열을 지정할 수 있습니다. 테이블과 바이트 문자열은 생성 시와 설정 교환 시에 복사됩니다. 길이 0은 해당 키를 보내지 않는 설정이며, NUL을 포함하는 문자열도 유효합니다.

해당하는 modifier 조합과 완전히 일치하는 경우에 사용하며, Caps Lock와 Num Lock는 대조에서 제외합니다. 중복되는 설정은 무효입니다. 상한은 64개 항목이며, 각각 4096바이트, 총 65536바이트입니다.

지정된 시퀀스는 legacy 키 입력에 적용되며, application cursor mode보다 우선합니다. 완성된 시퀀스는 Alt의 ESC를 추가하지 않고 전송합니다. 필드 단위 변환에서는 등록된 바이트 시퀀스를 그대로 전송하고, 스트림 단위에서는 다른 제어 시퀀스와 함께 전송 후크를 통과시킵니다. [변환할 범위를 선택하기](./encoding-hooks.md#변환할-범위-선택) Kitty의 키 보고를 선택한 이벤트는 Kitty 형식을 유지합니다. [키 설정 예제](../../examples/core/key_mapping.c)를 `make example-key-mapping`로 만들면, 위쪽 키의 기본 시퀀스와 `55 00`로 변경된 시퀀스를 비교할 수 있습니다.

## 백스페이스와 Delete

두 키의 동작은 `input.backspace_binding`와 `input.delete_binding`에서 개별적으로 지정하십시오. 값의 접두사는 `BOXRIG_ERASE_`입니다.

| 값 | Backspace | Delete |
| --- | --- | --- |
| `AUTO`, 기본값 | DEL, `0x7f` | `ESC [ 3 ~` |
| `ASCII_BACKSPACE` | BS, `0x08` | BS, `0x08` |
| `ASCII_DELETE` | DEL, `0x7f` | DEL, `0x7f` |
| `DELETE_SEQUENCE` | `ESC [ 3 ~` | `ESC [ 3 ~` |
| `TTY` | 통신 채널의 삭제 문자. 취득하지 않았으면 Auto | 통신 채널의 삭제 문자. 취득하지 않았으면 Auto |

BS/DEL은 Ctrl로 서로 반전되며, Alt에서는 ESC를 앞에 붙입니다. 삭제 시퀀스는 `CSI 3 ; modifier ~`로 수식을 나타내며, Alt의 ESC를 중첩하지 않습니다. keypad Delete에도 동일한 설정을 적용합니다. press와 repeat를 전송하고, legacy의 release는 전송하지 않습니다. Kitty가 처리한 이벤트와 application keypad의 기존 규칙은 해당 프로토콜을 따릅니다.

## 실행 중에 설정을 변경하는

`boxrig_terminal_config.input`는 `boxrig_input_config` 타입입니다. 동일한 타입을 `boxrig_terminal_set_input_config()`에 전달하면 Enter 키, 양방향 삭제 키, 화살표 키의 설정을 일괄 교체할 수 있습니다. 기본값은 `boxrig_input_config_default()`로 가져오십시오.

```c
boxrig_input_config input = boxrig_input_config_default();
input.enter_newline = BOXRIG_NEWLINE_LF;
input.backspace_binding = BOXRIG_ERASE_ASCII_BACKSPACE;
input.delete_binding = BOXRIG_ERASE_DELETE_SEQUENCE;
boxrig_status status = boxrig_terminal_set_input_config(terminal, &input);
```

설정 교환에서는 화면, 스크롤 기록, 선택, 터미널 모드를 유지합니다. 이미 큐에 들어간 전송할 바이트 시퀀스도 변경하지 않습니다. 잘못된 값, 용량 초과, 복사 시 메모리 부족인 경우에는 이전 설정을 유지합니다. `boxrig_terminal_get_input_config()`에서는 현재 설정과 빌린 화살표 설정 표를 가져올 수 있습니다. 이 표를 사용할 수 있는 것은 다음 교환 성공 또는 터미널 폐기까지입니다. 가져온 설정을 그대로 setter에 전달할 수도 있습니다.

UI에서의 변경에는 프론트엔드의 `set_input_config()`를 사용하십시오. GTK3·GTK4에서는 `boxrig_gtkN_terminal_widget_set_input_config()`, X11·Wayland·Win32에서는 `boxrig_PLATFORM_terminal_component_set_input_config()`입니다. X11과 Win32의 input adapter에도 동일한 설정 API가 있습니다.
대상 컴포넌트의 키 입력, 보류 이벤트, IME, 붙여넣기 등이 남아 있는 동안에는 `BOXRIG_UI_BUSY`이 됩니다. 기존 이벤트 처리를 진행한 후, 입력 시퀀스가 끝난 다음에 다시 시도하십시오. 각 프론트엔드를 소유한 이벤트 스레드에서 호출해야 합니다. 동일한 터미널을 여러 컴포넌트에서 공유하는 경우, 모든 입력 시퀀스가 종료되었는지 호스트 측에서 확인하십시오.

[키 설정 예제](../../examples/core/key_mapping.c)에서는 실행 중에 화살표 키, Enter 키, 양방향 삭제 키를 변경한 전송할 바이트 시퀀스도 확인할 수 있습니다.

## TTY의 소거 문자 사용

`BOXRIG_ERASE_TTY`은 통신 채널에서 가져온 현재 지우기 문자를 사용하는 설정입니다. 가져온 상태는 `boxrig_tty_erase.available`이며, 값은 `byte`로 표현합니다. core는 OS에 문의하지 않으므로, 통신 채널을 소유한 호스트가 `boxrig_terminal_set_tty_erase()`로 전달해 주십시오. 마지막으로 전달한 상태는 `boxrig_terminal_get_tty_erase()`로 가져올 수 있습니다.
초기 상태는 미획득이며, 해당 키의 Auto로 돌아갑니다.

POSIX에서는 `boxrig_posix_get_tty_erase(fd, &erase)`을 사용하십시오. 대상 키를 보내기 직전에 호출하며, 성공이든 실패든 결과를 core로 전달합니다. 이 API는 [tcgetattr()](https://pubs.opengroup.org/onlinepubs/9799919799/functions/tcgetattr.html)로 현재의 `VERASE`를 가져옵니다. 실패 시에는 미취득 상태로 돌아가며, 반환값과 `errno`로 이유를 확인할 수 있습니다. 시작 시의 값을 고정하지 않으므로, 자식 프로세스가 나중에 수행한 `stty erase`도 다음 키에 반영됩니다.
동봉된 GTK3·GTK4·X11·Wayland 드라이버에도 이 처리를 포함하고 있습니다.

NUL과 `_POSIX_VDISABLE`도 이미 획득한 1바이트로 전송합니다. Ctrl로 반전되는 것은 BS와 DEL뿐입니다. 다른 값은 Ctrl로도 변경하지 않으며, Alt에서는 ESC를 앞에 붙입니다. TTY 정보는 설정 교환이나 화면 리셋 시 손실되지 않으며, 키를 계속 누르고 있는 동안에도 업데이트할 수 있습니다. 연결이 끊기거나 전환될 때는 호스트가 `available = false`을 전달하며, 이전 통신 채널의 값을 폐기하십시오.

SSH·Telnet·시리얼 등에서는 연결 계층이 값을 파악할 수 있는 경우에만 전달합니다. Win32 PTY에는 가져오기 API가 없으므로, 가져오지 않은 채 Auto를 사용합니다. POSIX 드라이버에서의 값 변경과 수신 바이트를 확인하는 명령은 `make test-tty-erase`입니다.

## 문자 인코딩과 생바이트

기본 문자 인코딩은 UTF-8입니다. 표준 디코더에서는 미완성된 수신 문자가 입력 종료 시 U+FFFD가 됩니다.

다른 문자 인코딩을 사용할 때는 터미널 생성 후 `boxrig_terminal_set_encoding_hooks()`로 변환기를 등록하십시오. `BOXRIG_ENCODING_FIELDS`로 변환하는 것은 본문과 제목이며, URI나 이미지 데이터는 원래 인코딩을 그대로 사용합니다. 제어 시퀀스도 통신 상대의 문자 인코딩으로 표현하는 경우 등, 연결 전체의 변환에는 `BOXRIG_ENCODING_STREAM`를 사용합니다.

변환기는 수신·타이틀·송신 상태를 앱 측에 보유합니다. 콜백은 `boxrig_encoding_reserve()`로 출력 대상을 확보한 후 상태를 진행하고, 실제로 기록한 바이트 수를 반환합니다. `received`에서 제어 시퀀스를 포함한 변환 후 수신 바이트를 관찰할 수 있습니다. 연결 중에 교환할 때는 세션의 보류 입력을 처리하고, `boxrig_terminal_finish_input()`와 `boxrig_terminal_finish_encoding_output()`를 호출한 뒤 남은 출력을 보낸 다음 다시 등록합니다. 체크포인트 저장 전에도 같은 절차로 등록을 해제합니다.

UTF-8 전용 빌드에서는 `CPPFLAGS=-DBOXRIG_FEATURE_ENCODING_HOOKS=0`를 지정합니다. 변환기를 내장할 때는 C99의 등록 예, 분할 입력 및 송신 대기, 연결 중인 교환 절차를 참조하십시오.[터미널에 문자 인코딩 변환기를 연결하는](./encoding-hooks.md)

`send_text()`에는 완전한 UTF-8을 전달합니다. 잘못되었거나 불완전한 문자열은 추가하지 않고 오류를 반환합니다. 변환된 시퀀스나 사용자 정의 제어 시퀀스에는 `send_bytes()`를 사용하십시오. 필드 단위 변환에서는 조회 응답과 이미지 데이터를 그대로 전송합니다. 스트림 단위에서는 터미널이 생성하는 제어 시퀀스도 전송 후크를 통과합니다.

[문자 인코딩 예제](../../examples/core/encoding.c)는 `make example-encoding`로 만들 수 있습니다. 이 예제에서는 UTF-8 문자열 `日本語`를 1바이트씩 전달하고, 셀과 전송 큐의 내용을 확인합니다.

## 용량 부족 및 수신 종료

전송의 `WOULD_BLOCK`은 전송 큐에 여유 공간이 생기면 재시도할 수 있는 상태입니다. `LIMIT_EXCEEDED`은 한 조작이 상한을 초과하고 있습니다. 줄 바꿈이나 문자 인코딩을 변환한 후의 길이로 판정하며, 한 조작의 일부만 추가하는 일은 없습니다.

수신 시에는 `feed()`가 소비한 바이트 수를 확인하고, 남은 바이트를 보유합니다. 미완성 문자나 제어 시퀀스는 다음 호출로 이어갑니다. 수신이 끝나면 `finish_input()`를 호출하여 끝부분의 미완성 문자를 처리하십시오. 단순히 폐기하기만 하면 끝부분의 문자는 화면에 추가되지 않습니다.

[세션](./sessions.md)을 사용하는 경우, 통신 채널이 닫힌 후 남은 수신 및 종료 처리를 진행한 다음 `peer_closed`를 알립니다.

[문서 목차](./index.md)
