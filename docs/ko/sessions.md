# 터미널과 통신 채널을 연결하기

[English](../en/sessions.md) · [العربية](../ar/sessions.md) · [Español](../es/sessions.md) · [Français](../fr/sessions.md) · [हिन्दी](../hi/sessions.md) · [日本語](../ja/sessions.md) · 한국어 · [Português](../pt/sessions.md) · [Русский](../ru/sessions.md) · [简体中文](../zh-CN/sessions.md)

셸의 출력을 표시하고 키를 눌러 조작하려면, 셸과 터미널 사이를 통신 채널로 연결합니다. 세션 API를 사용하면, PTY나 자체 통신 채널에서 수신한 데이터를 boxrig core로 전달하고, 키 입력이나 터미널의 응답을 상대방으로 다시 보낼 수 있습니다. 화면 표시에는 boxrig UI를 함께 사용하며, 통신만 사용하는 경우에는 core의 결과를 애플리케이션에서 가져옵니다.

## 세션에서 담당하는 처리

세션은 수신, 파싱, 전송 대기 데이터의 기록을 담당합니다. 창의 이벤트 대기, 모델 동기화, 렌더링은 애플리케이션의 작업입니다. 1회 처리량에는 상한이 있으며, 대량의 출력이 계속되더라도 제어를 이벤트 루프로 반환합니다.

기본값은 수신 보유용 버퍼가 4 KiB이며, 1회의 dispatch에서 읽어들이는 상한은 64 KiB입니다. 용량 부족으로 인해 core가 수신을 중단한 경우, 처리되지 않은 데이터를 보유합니다. 자세한 내용은 [공개 헤더](../../include/boxrig/session.h)를 참조하십시오.

## POSIX PTY에 연결

다음은 생성된 터미널에 `sh`를 연결하는 함수입니다. 터미널의 초기 크기도 24행 80열로 설정하십시오. 성공 시 반환되는PTY와 세션은 호출 측에서 보유하고, 종료 시 해제하십시오.

```c
#include <boxrig/posix.h>

int connect_shell(boxrig_terminal *terminal,
    boxrig_posix_pty **pty_out, boxrig_session **session_out)
{
    char *arguments[] = { "sh", NULL };
    boxrig_session_config config = boxrig_session_config_default();
    *pty_out = NULL;
    *session_out = NULL;

    /* Start the shell and attach its PTY to the existing terminal. */
    if (boxrig_posix_pty_spawn(arguments, "xterm-256color", 24, 80,
            pty_out) != 0) return -1;
    if (boxrig_posix_pty_session_create(terminal, *pty_out, &config,
            session_out) != BOXRIG_SESSION_OK) {
        boxrig_posix_pty_destroy(*pty_out);
        *pty_out = NULL;
        return -1;
    }
    return 0;
}
```

이 함수는 생성된 core에 통신을 연결하는 부분의 발췌입니다. 윈도우와 이벤트 루프를 포함한 실행 예제는 [UI용 단계별 가이드](./step-by-step/step-by-step-ui.md)를 참조하십시오.

이 시점에서는 셸의 출력을 표시하지 않습니다. `boxrig_posix_pty_descriptor()`의 읽기/쓰기 가능 상태를 모니터링하고, 후술하는 dispatch를 호출합니다. 생성 시 전달하는 `TERM`은 자식 프로세스의 환경에 설정됩니다. 라이브러리가 `BOXRIG_TERM`을 읽는 것은 아닙니다.

빌드에는 core, UI를 사용하는 경우에는 UI, session, POSIX 각 라이브러리 및 Pty의 링크 의존성이 필요합니다. [빌드 가이드](./building.md)와 [POSIX의 이용 예](../../examples/boxrig_term/common/posix_application.c)에서 실제 연결을 확인할 수 있습니다.

## POSIX의 시작 결과와 종료 결과를 구분하기

`boxrig_posix_pty_spawn()`가 `0`을 반환한 시점에서 확정되는 것은 자식 프로세스를 생성할 수 있었다는 점입니다. `boxrig_posix_pty_get_spawn_result()`를 사용하여 터미널의 준비 상태와 `exec`의 결과를 가져오십시오. 이 가져오기는 대기하지 않으며, 자식 프로세스도 수집하지 않습니다.

| 실행 상태 | 앱 처리 |
| --- | --- |
| `PENDING` | `boxrig_posix_pty_spawn_descriptor()`의 읽기 가능/절단을 기다리고, 재획득 |
| `SUCCEEDED` | 시작 진단 모니터링을 종료합니다. 이후의 실행/종료는 별도로 모니터링합니다. |
| `FAILED` | `stage`와 `error_number`로 실패를 처리하고, 자식 수집을 완료합니다. |

진단 FD는 PTY가 소유하며, 폐기될 때까지 동일한 FD를 유지합니다. 직접 읽기, close, 플래그 변경은 수행하지 말고, 상태가 확정되면 대기 등록을 해제하십시오. 성공 판정에는 [close-on-exec을 지정한 pipe](https://www.man7.org/linux/man-pages/man2/pipe.2.html)의 종료를 사용합니다. 실행 성공은 애플리케이션이 준비를 완료했거나 그 이후에도 동작하고 있음을 보장하지 않습니다.

부모 프로세스의 준비 단계에서 발생한 오류도 구조체로 받으려면 `boxrig_posix_pty_spawn_with_diagnostic()`을 사용하세요. 반환값이 `-1`이면 `errno`와 호출자가 제공한 진단 구조체에 원인을 기록하며 PTY와 자식 프로세스를 반환하지 않습니다. `0`이면 초기 진단은 `PENDING`입니다. 이후 결과는 반환된 PTY에서 얻을 수 있습니다. 부모 프로세스는 준비 작업을 동기적으로 처리하며 환경 변수와 PATH 검색에 필요한 메모리도 fork 전에 준비합니다.
자식의 TERM은 부모의 TERM을 변경하지 않고 설정되며, PATH 탐색과 shebang이 없는 실행 가능 스크립트의 처리는 `execvp()`에 해당합니다. 프로세스의 환경 변수를 다른 스레드에서 변경하는 경우, 이 시작 호출과 변경 처리를 직렬화하십시오.

존재하지 않는 명령을 실행하면 진단 결과에 `FAILED`, `EXEC`, `ENOENT`가 기록됩니다. 실행에 성공한 뒤 코드 127로 종료하는 명령의 경우 `SUCCEEDED`가 기록됩니다. 두 경우 모두 자식 프로세스의 종료 코드가 127이므로 종료 코드만으로는 구분할 수 없습니다. 자식 프로세스 회수는 `boxrig_posix_pty_wait()` 또는 애플리케이션의 `waitpid()` 중 한 곳에서만 처리하세요. 회수 후에도 최종 진단을 확인할 수 있습니다. PTY를 해제하면 마스터와 진단용 파일 디스크립터가 닫힙니다.

## Win32 PTY에 연결

Windows에서는 [PTY API](../../include/boxrig/win32/pty.h)로 가상 콘솔을 생성한 후 `boxrig_win32_pty_session_create()`에 전달합니다. [실행 가능한 예](../../examples/win32/pty.c)에는 생성 실패 진단, 자식 프로세스, 송수신, 종료까지가 포함됩니다.

Win32 세션에는 전용의 `boxrig_win32_pty_session_dispatch()`가 있습니다. 대기에는 `boxrig_win32_pty_session_activity_handle()`를 사용하여, 창 메시지와 함께 대기합니다. 읽기/쓰기용 워커는 라이브러리가 관리하지만, 터미널 상태의 업데이트는 dispatch를 호출하는 스레드에서 수행합니다.

OS 동봉 및 번들 버전의 ConPTY 선택은 PTY 설정입니다. 진단에는 선택한 방식, 시도 단계, 실패 이유가 남습니다. 생성에 성공했는지 여부를 Windows 버전만으로 추측하지 마십시오.

시작 진단과 종료 결과는 별도로 보관합니다. `boxrig_win32_pty_spawn_with_config()`가 반환하는 진단에는 실패 단계, Win32 오류, ConPTY가 반환한 HRESULT, fallback의 경과가 포함됩니다. 성공은 `CreateProcessW()`가 성공할 때까지만을 의미하며, 애플리케이션이 사용 가능해졌다는 것이나 그 이후에도 실행 중이라는 것은 보장하지 않습니다.
[Microsoft의 생성 결과에 관한 계약](https://learn.microsoft.com/en-us/windows/win32/api/processthreadsapi/nf-processthreadsapi-createprocessw)도 참조하십시오.

종료 모니터링에는 `boxrig_win32_pty_process_handle()`로 획득한 빌린 HANDLE을 사용합니다. Cardio의 `from_win32_handle()` 등으로 signaled를 확인한 후, `GetExitCodeProcess()`의 종료 코드를 획득하십시오. 일반 종료 127은 시작 실패가 아닙니다. 종료 코드 259도 signaled인 경우 실제 종료 결과입니다.
259를 `STILL_ACTIVE`와 비교하는 것만으로는 종료 후에도 계속 대기할 수 있습니다. 이는 [Microsoft의 종료 값 설명](https://learn.microsoft.com/en-us/windows/win32/api/processthreadsapi/nf-processthreadsapi-getexitcodeprocess)에 있는 주의 사항입니다. 대기를 완료하거나 취소한 후에야 Pty를 해제하고, 빌린 HANDLE을 직접 닫지 마십시오.

시작과 종료를 나누어 확인하는 드라이버는 [POSIX](../../tests/test_posix_spawn.c)와 [Win32](../../tests/win32/test_pty_spawn.cpp)에 있습니다. 이러한 C API에서는 시작과 실패 시의 마무리 처리가 동기 처리입니다.

## GUI에서 시작 및 중지 수행

[C++20 시작 드라이버](../../examples/pty_spawn/main.cpp)는 Start와 Cancel을 사용하여 자식 프로세스를 조작하는 실행 예입니다. 시작 실패, 자식 종료, 중지 후의 리소스 회수를 개별적으로 확인할 수 있습니다. 자식의 출력은 읽어 바이트 수를 표시하며, 터미널 화면이나 대화형 입력은 제공하지 않습니다.

```sh
make example-pty-spawn
build/examples/pty_spawn /bin/sh -c 'read value'
# 1회 실행하고, 종료 결과를 표시한 후 닫습니다.
build/examples/pty_spawn --once /bin/sh -c 'exit 127'
```

Linux 버전은 GTK3를 사용하며, 자식의 종료를 [pidfd](https://man7.org/linux/man-pages/man2/pidfd_open.2.html)로 기다립니다. Linux 5.3 이상과 `sys/pidfd.h`를 제공하는 libc가 필요합니다. MinGW의 amd64/i686 버전은 `make example-pty-spawn-win32`로 생성합니다. Windows에서는 명령줄 전체를 1개의 인수로 전달합니다. 예를 들어 `pty_spawn.exe --once "cmd.exe /d /c exit 259"`입니다. 이 GUI는 시스템 버전 ConPTY를 사용합니다.

[작업 소유자](../../examples/pty_spawn/operation.h)는 동시에 1건만 실행을 수락하며, 리소스 회수 중인 다음 요청을 거부합니다. Cancel은 취소 요청이며, 정지 완료가 아닙니다. 시작된 동기 OS 함수가 반환될 때까지 기다린 후, 필요하면 생성된 자식을 종료하고, I/O 및PTY 리소스를 회수한 다음 `finished`를 알립니다. 취소 전의 늦은 `ready` 알림은 세대 대조에서 제외됩니다. 창을 닫아도 dispatcher를 종료할 수 있는 것은 회수 완료 후입니다.

동기 처리에는 [Cardio의 `promises::start_new()`](../../deps/cardio/README.md)를 사용합니다. Win32에서 출력을 수집하는 경우, 다른 읽기 작업이 동기 파이프를 계속 읽는 동안 ConPTY를 닫습니다. 출력을 폐기하는 경우에는,PTY의 destroy가 출력 파이프를 먼저 닫는 순서입니다. 이 구분은 오래된 Windows에서 `ClosePseudoConsole()`가 출력의 배출을 기다리는 경우에도 필요합니다.
[Microsoft의 종료 처리 설명](https://learn.microsoft.com/en-us/windows/console/closepseudoconsole)을 참조하십시오.

## 고유한 통신 채널에 연결하기

소켓 등을 사용하는 경우, 비블로킹 읽기/쓰기 처리를 `boxrig_session_transport`의 `read`와 `write`에 등록합니다. 반환값과 전송량의 의미는 다음과 같습니다.

| 결과 | 전송량 | 애플리케이션 측 의미 |
| --- | --- | --- |
| `BOXRIG_TRANSPORT_OK` | 1바이트 이상 | 실제로 전송할 수 있었던 범위만 반환 |
| `BOXRIG_TRANSPORT_WOULD_BLOCK` | 0 | 다음 읽기/쓰기 가능 알림까지 대기 |
| `BOXRIG_TRANSPORT_CLOSED` | 0 | 상대방이 해당 방향을 닫았음 |
| `BOXRIG_TRANSPORT_ERROR` | 0 | 계속할 수 없는 통신 오류 |

콜백 내에서 대기하지 마십시오. `resize`는 선택 사항입니다. `destroy`를 등록하면 세션은 통신 채널의 context를 소유하며, 파기 시 한 번 호출합니다. 등록하지 않는 경우에는 차용이 되므로, context를 세션보다 더 오래 살아있게 합니다.

## 대기 및 송수신 진행

1. `boxrig_session_interests()`로부터 읽기, 쓰기, 즉시 디스패치 요청을 가져옵니다.
2. `INTEREST_DISPATCH`이 있는 동안에는 대기 상태로 들어가기 전에 dispatch합니다. 보유 중인 데이터는 `READY_NONE`일 때도 재처리됩니다.
3. 그 외에는 통신 채널과 창의 이벤트, 깜박임 등의 기한을 맞춰 대기합니다.
4. 실제 준비 상태를 `boxrig_session_dispatch()`에 전달합니다. `core_blocked`이면, 전송 큐나 호스트 요청을 처리하여 여유 공간을 확보합니다.
5. 터미널을 업데이트한 후 `boxrig_ui_model_synchronize()`를 호출하여 컴포넌트를 렌더링합니다.

`INTEREST_DISPATCH`의 재처리만으로 용량이 회복된다고는 할 수 없습니다. 호스트 요청이나 전송을 진행하지 않고 같은 처리를 반복하면 진전이 없는 루프가 됩니다. Win32에서도 이 순서는 같지만, 준비 상태의 인수를 전달하는 대신 전용 dispatch를 사용합니다.

## 크기 조정 및 종료

확정된 행과 열 수는 `boxrig_session_resize()`에서, Win32에서는 `boxrig_win32_pty_session_resize()`에서 통신 상대와 터미널 양쪽에 반영합니다. 외부 PTY의 크기 변경 후 core 측의 할당에 실패하더라도 외부의 변경은 취소할 수 없습니다. 리사이즈 오류는 세션을 계속할 수 없는 것으로 처리합니다.

`peer_closed`는 통신 채널의 폐쇄뿐만 아니라, 보유 중인 수신 및 입력 종단 처리가 완료되었음을 나타냅니다. POSIX에서는 필요에 따라 자식 프로세스를 wait한 후에 Pty를 해제합니다. 세션의 폐기만으로는 대여 중인 Pty를 해제하지 않습니다.

Win32의 세션 폐기는 워커를 중지하고 가상 콘솔을 닫지만, 대여 중인PTY 객체 자체는 별도로 폐기합니다. 어느 환경에서든 세션을 터미널과PTY보다 먼저 폐기하십시오. UI 측의 수명은 [기본 개념](./architecture.md#소유권-및-종료)에 정리되어 있습니다.

## 실행 중인 터미널을 다른 프로세스로 이동

체크포인트는 터미널의 화면과 스크롤 기록, 입력 모드, 수신 중인 문자·제어 시퀀스, 미전송 바이트 시퀀스, 확정된 Kitty 이미지를 포함하는 데이터입니다. 앱은 이 데이터를 신뢰할 수 있는 이동 대상으로 보내고, 동일한 통신 상대와의 조작을 재개할 수 있습니다. 표시용 모델, 위젯, 렌더링 캐시는 이동 대상에서 생성합니다. 일반적인 읽기/쓰기에서는 체크포인트 API를 호출할 필요가 없습니다.[터미널 API](../../include/boxrig/terminal.h)

원본 위치와 대상 위치에서는 `BOXRIG_FEATURE_CHECKPOINT=1`을 사용하고, 화면, 파서, 스크롤 기록 압축, 이미지, 문자 모니터링·인식 설정을 일치시키십시오. 구 형식이나 이러한 설정이 다른 데이터를 불러올 때의 반환 값은 `BOXRIG_STATUS_INVALID_ARGUMENT`입니다. 외부 문자 인코딩 변환기는 저장 전에 수신과 송신을 확정하고 출력을 모두 보낸 후 해제하며, 대상 위치에서 다시 등록하십시오.[문자 인코딩 변환기 전환](./encoding-hooks.md#연결-중-문자-인코딩-전환)

1. 이전 소유자의 이벤트 루프에서 키 입력, 리사이즈, 타이머, 새로운 읽기를 중지합니다. 세션에 처리되지 않은 수신 데이터가 있으면 호스트로부터의 요청에 대한 응답과 전송 대기 중인 쓰기를 마친 후, `BOXRIG_SESSION_READY_NONE`로 디스패치합니다. 모니터링 및 인식 이벤트를 처리하고, 등록되어 있던 규칙을 해제합니다.
2. `boxrig_session_export_checkpoint()`를 호출하여 데이터, 길이, 수신 종료 플래그를 받습니다. `BOXRIG_STATUS_BUSY`이면 이전 소유자를 재개할 수 있습니다. 미완료된 클립보드 요청, 분할 중인 이미지나 알림 등은 이전 소유자에서 처리를 마친 후 재시도합니다. 통신 채널을 자체적으로 관리하는 경우에는 앱 측의 송수신 대기 데이터도 처리하고, `boxrig_terminal_export_checkpoint()`를 사용할 수 있습니다.
3. 이동 대상에서 동일한 용량 상한을 지정하고 `boxrig_terminal_import_checkpoint()`를 호출합니다. 통신 채널과 수신 종료 플래그를 `boxrig_session_create_resumed()`에 전달하면, 미송신분부터 기록을 계속할 수 있습니다. 입력이 이미 종료되어 있으면 다시 읽어오지도 않습니다. 송신 측은 전송 버퍼를 `boxrig_checkpoint_free()`로 해제합니다.
4. 이동 대상에서 원래의 행과 열 수를 가진 뷰를 생성합니다. 글꼴 너비를 측정하는 콜백, 단조 시계, 선택 영역 및 모니터링 규칙은 앱이 설정합니다. 선택에는 저장된 `boxrig_text_range`를 사용할 수 있습니다. 본문 모니터링을 새 항목부터 다시 시작하는 경우 `BOXRIG_TEXT_MONITOR_FUTURE_ONLY`을 지정합니다. 인식기의 첫 스캔에서는 기존 본문도 대상이 되므로, 알림에 부작용이 있는 경우 앱에서 처리된 영역과 대조하십시오.
5. 이동 대상의 준비가 끝나면 소유자를 전환하며, 새 소유자만 통신과 입력을 재개합니다. 확정 전에 실패한 경우에는 기존 소유자에게 모니터링 규칙을 다시 등록하여 타이머와 통신을 재개할 수 있습니다. 확정 후 응답을 잃은 경우에는 앱에서 세션 ID와 소유 세대를 확인한 후 조작을 재개하십시오. 이동 대상의 행과 열 수가 변경되는 경우에는 여기에서 통신 상대에게 알립니다.

Linux의 로컬PTY에서는 Unix 도메인 소켓을 통해 마스터 FD를 넘길 수 있습니다. 양도 후에는 새로운 소유자가 FD를 직접 읽고 쓰며, 셸을 시작한 프로세스가 종료 시 한 번만 회수합니다. SSH 라이브러리의 연결이나 Windows의 ConPTY 양도에는 애플리케이션별 절차가 필요합니다. SSH 통신을 원래 프로세스에서 계속하는 구성에서는, 양도 후의 입출력에도 프로세스 간 통신이 더해집니다. [Linux의 FD 전송](https://man7.org/linux/man-pages/man7/unix.7.html)·[자식 프로세스의 회수](https://man7.org/linux/man-pages/man2/waitpid.2.html)

`make test-pty-handoff`에서는 다른 프로세스로 옮긴 셸의 조작 및 크기 조정, 원래 프로세스로의 재양도, 전환 전에 이동 대상이 종료된 경우의 복귀를 시도할 수 있습니다. 로컬PTY에서의 입력 지연과 대량 출력은 `make measure-checkpoint-pty`, 전송부터 첫 번째 렌더링까지의 시간은 `make measure-checkpoint-draw`로 측정할 수 있습니다. [PTY 양도 실행 예](../../examples/pty_handoff/main.c)

Core i9-12900KS의 Linux 기기에서 직접 연결, FD 이관 후의 직접 연결, 상시 중계 순으로 각각 5회씩 측정했습니다. 1바이트의 입력을 400회 전송했을 때, 왕복 시간의 95퍼센타일은 순서대로 9.9, 8.2, 18.8µs였습니다. 8MiB의 출력을 터미널이 처리한 속도는 1.193, 1.186, 1.191MiB/s입니다. 모두 5회의 중앙값입니다. 24행 80열의 터미널에서 스크롤 기록 1만 행과 768KiB의 이미지를 전송하고, 이동 목적지에서 PangoCairo의 첫 렌더링을 마쳐 응답을 받을 때까지의 중앙값은 44.7ms였습니다. 실행 중인 셸을 다루는 Linux 애플리케이션에서는 직접 FD 이관을 사용할 수 있습니다. SSH나 실제 데스크톱에 표시될 때까지의 시간은 사용하는 애플리케이션에서 측정하십시오.

[문서 목차](./index.md)
