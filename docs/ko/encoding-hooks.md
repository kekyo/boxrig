# 터미널에 문자 인코딩 변환기를 연결하기

[English](../en/encoding-hooks.md) · [العربية](../ar/encoding-hooks.md) · [Español](../es/encoding-hooks.md) · [Français](../fr/encoding-hooks.md) · [हिन्दी](../hi/encoding-hooks.md) · [日本語](../ja/encoding-hooks.md) · 한국어 · [Português](../pt/encoding-hooks.md) · [Русский](../ru/encoding-hooks.md) · [简体中文](../zh-CN/encoding-hooks.md)

boxrig은 화면이나 검색에서 처리하는 본문과 `boxrig_terminal_send_text()`에 전달하는 문자열에 UTF-8을 사용합니다. UTF-8을 사용하는 통신 상대와는 기본 설정으로 다국어 텍스트를 송수신할 수 있습니다. 통신 상대가 다른 문자 인코딩을 사용할 때는 해당 문자 인코딩에 맞는 변환기를 터미널별로 등록하십시오.

## 변환할 범위 선택

터미널이 수신하는 데이터에는 화면에 표시할 문자와 커서 이동 등을 지시하는 제어 시퀀스가 포함됩니다. 제어 시퀀스의 시작에 사용하는 이스케이프 바이트는 `ESC`(`0x1b`)로 표기합니다.

| 통신 상대 형식 | 설정 | 변환기로 전달되는 데이터 |
| --- | --- | --- |
| UTF-8, 또는 접속 계층에서 UTF-8로 변환됨 | 훅을 등록하지 않음 | `boxrig_terminal_feed()`에 UTF-8을 전달합니다. 수신이 미완성 문자로 끝나면, 입력 종료 시 `�` (U+FFFD)를 표시합니다 |
| 본문과 제목에는 다른 문자 인코딩을 사용하고, 터미널의 제어 시퀀스는 ASCII 그대로 전송 | `BOXRIG_ENCODING_FIELDS` | 수신 본문과 제목을 각각 UTF-8로 변환합니다. 전송할 텍스트나 붙여넣기 본문은 상대방의 문자 인코딩으로 변환합니다 |
| 제어 시퀀스도 인코딩하거나, 문자 집합 전환에 ESC를 사용 | `BOXRIG_ENCODING_STREAM` | 제어 시퀀스를 포함한 수신 스트림 전체를 먼저 UTF-8로 변환합니다. 송신 시에는 터미널이 생성하는 키 시퀀스, 붙여넣기 구분자, 조회 응답도 변환합니다 |

필드 단위로는 화면 본문과 제목(`OSC 0/1/2`)에 인쇄 가능한 UTF-8을 반환해 주세요. 예를 들어 ISO-8859-1 본문의 `E9`는 `é`의 UTF-8 표현인 `C3 A9`로 변환하고, 작업 디렉터리 알림(`OSC 7`)의 UTF-8 URI나 Kitty 이미지 데이터는 원래 바이트 문자열 그대로 처리할 수 있습니다. 제목 처리에는 확장 VT가 필요합니다.

스트림 단위에서는 터미널이 제어 시퀀스를 해석하기 전에 복호화합니다. 예를 들어 UTF-16LE로 도착한 `1B 00 5B 00`을 복호화한 결과는 제어 시퀀스의 시작을 나타내는 `ESC [`입니다.

복호된 문자의 처리 방식은 앱이 선택한 셀 형식에 따라 결정됩니다. 예를 들어 `é`를 Unicode 셀에 쓰면 그대로 유지되며, ASCII·16색 셀에서의 표시는 1열의 `?`입니다. [셀 형식과 터미널 제어 선택 방법](./core-features.md#필요한-기능에서-구성을-선택하세요)

## C99로 변환기를 등록하기

다음은 전송 대상이 7비트 ASCII를 사용하는 경우의 예입니다. UTF-8의 `café`를 전송하면 통신 상대에게는 `caf?`가 도착합니다. 수신 본문·제목에서는 인쇄 가능한 ASCII 이외의 문자는 `?`로 치환합니다.

```c
#include <boxrig/terminal.h>

#if BOXRIG_FEATURE_ENCODING_HOOKS
static size_t ascii_field(boxrig_encoding_channel channel, const uint8_t *input,
    size_t length, uint8_t *output)
{
    size_t count = 0;
    for (size_t i = 0; i < length; ++i) {
        uint8_t byte = input[i];
        if (channel == BOXRIG_ENCODING_SEND && (byte & 0xc0u) == 0x80u)
            continue; /* One output byte per UTF-8 scalar. */
        if (output) {
            bool ascii = byte < 0x80 &&
                (channel == BOXRIG_ENCODING_SEND || (byte >= 0x20 && byte != 0x7f));
            output[count] = ascii ? byte : (uint8_t)'?';
        }
        ++count;
    }
    return count;
}

static boxrig_status convert_ascii(void *context, boxrig_encoding_channel channel,
    const uint8_t *input, size_t length, bool finish,
    boxrig_encoding_buffer *buffer, size_t *written)
{
    (void)context;
    if (finish) return BOXRIG_STATUS_OK; /* ASCII has no pending shift or input. */
    size_t needed = ascii_field(channel, input, length, NULL);
    uint8_t *output;
    boxrig_status status = boxrig_encoding_reserve(buffer, needed, &output);
    if (status != BOXRIG_STATUS_OK) return status;
    *written = ascii_field(channel, input, length, output);
    return BOXRIG_STATUS_OK;
}

boxrig_status attach_ascii(boxrig_terminal *terminal)
{
    const boxrig_encoding_hooks hooks = {
        .mode = BOXRIG_ENCODING_FIELDS, .convert = convert_ascii
    };
    return boxrig_terminal_set_encoding_hooks(terminal, &hooks);
}
#endif
```

터미널을 생성한 후, 첫 입력/출력 전에 `attach_ascii(terminal)`을 호출하십시오. 등록된 내용은 boxrig이 복사합니다. 상태를 가지는 변환기에서는 `hooks.context`에 앱이 소유한 상태를 전달하고, 등록의 교환·해제가 성공할 때까지 또는 터미널을 폐기할 때까지 유지하십시오. `BOXRIG_FEATURE_ENCODING_HOOKS=0`인 SDK에서는 훅의 타입과 함수를 생략하므로, 이용 측에서도 예와 같이 `#if`로 감싸야 합니다. [공개 API와 콜백의 타입](../../include/boxrig/terminal.h)

## 분할 입력 및 송신 대기 처리

수신 본문(`BOXRIG_ENCODING_RECEIVE`), 제목(`BOXRIG_ENCODING_TITLE`), 송신(`BOXRIG_ENCODING_SEND`)은 독립된 변환 상태를 사용합니다. 스트림 단위의 수신은 제목도 `RECEIVE`로 처리합니다. 수신의 구분은 통신 채널에 따라 달라집니다. 여러 바이트로 표현되는 문자의 일부만 도착하면 변환기에 보유하고, 출력 0바이트로 성공을 반환할 수 있습니다.

`convert`가 성공하면, 해당 호출의 입력은 전량 수신된 것으로 간주합니다. 출력 대상은 `boxrig_encoding_reserve()`로 한 번 확보하고, 실제로 기록한 바이트 수를 `*written`로 반환하십시오. 초기값은 0입니다. 상태를 가지는 변환기는 필요한 양을 확보한 후 변환 상태를 진행합니다. 오류를 반환할 때는 호출 전의 상태를 유지하십시오. 입출력 포인터는 콜백 동안에만 유효합니다. C++ 예외는 콜백 내에서 처리하십시오. 동일한 터미널에 대한 작업은 콜백에서 돌아온 후에 수행하십시오.

| 호출 결과 | 앱 측 처리 |
| --- | --- |
| `feed()`가 입력을 일부만 소비 | `consumed_out`바이트만 진행하고, 전송 대기 또는 호스트 요청을 처리한 후 남은 수신 바이트를 다시 전달 |
| 전송 또는 종료 처리가 `BOXRIG_STATUS_WOULD_BLOCK` | `boxrig_terminal_output_peek()`로 꺼내 통신 채널로 쓰고, 수락된 바이트 수만큼 `boxrig_terminal_output_consume()`로 소비한다. 대기 중인 호스트 요청이 있으면 응답하고, 동일한 작업을 재시도 |
| 전송 시의 `BOXRIG_STATUS_LIMIT_EXCEEDED` | 한 번의 예약이 설정 상한을 초과하고 있습니다. 전송 문자열을 문자 경계로 나누거나, 생성 시의 `output_capacity`를 조정하십시오. |

원시 수신 로그는 통신 채널에서 읽어들인 시점에 한 번만 기록합니다. 변환 후의 로그나 수신 매크로에서는 임의의 `hooks.received`를 사용할 수 있습니다. 파서가 수신한 바이트를 제어 시퀀스를 포함하여 순차적으로 알립니다. 따라서 재시도 시 중복되지 않습니다. X/Y/ZMODEM 등의 바이너리 수신은 통신 채널에서 식별한 뒤 전송 처리로 넘깁니다. 송신 시에는 어느 변환 방식이든 `boxrig_terminal_send_bytes()`가 지정된 바이트를 그대로 송신 큐에 추가합니다.

## 연결 중 문자 인코딩 전환

1. 새로운 읽기 및 전송 작업을 일시적으로 중단합니다. 기존 문자 인코딩으로 수신된 데이터를 처리하고, 이미 시작된 붙여넣기를 완료합니다. 통신 세션에 대기 중인 입력이 있는 경우, 큐의 여유 공간이나 호스트 응답을 준비하여 `BOXRIG_SESSION_READY_NONE`로 처리를 진행합니다.
2. `boxrig_terminal_finish_input()`를 호출합니다. 변환기에는 `finish=true`, `input=NULL`, `length=0`이 전달됩니다. 미완성 문자는 변환기의 정책에 따라 처리합니다. 예를 들어 문자 중간에서 입력이 끝났을 때는 남은 바이트에 대해 `�` (U+FFFD)를 반환할 수 있습니다. 종료된 채널은 다음 입력을 초기 상태로 받아들입니다.
3. `boxrig_terminal_finish_encoding_output()`로 송신 측을 확정하고, 필요한 터미널 시프트 문자열도 통신 채널에 기록합니다. `WOULD_BLOCK`이면 위 표의 절차에 따라 재시도하고, 기존 변환기의 출력을 모두 전송하십시오.
4. `boxrig_terminal_set_encoding_hooks()`에 다음 등록을 전달합니다. `NULL`이면 표준 UTF-8로 돌아갑니다. `BOXRIG_STATUS_BUSY`이면 기존 등록을 유지한 채 대기 처리를 마치고 재시도하십시오. 교체에 성공하면 동일한 화면과 스크롤 기록의 이어지는 부분을 새로운 문자 인코딩으로 표시할 수 있습니다.

체크포인트를 저장하기 전에도 같은 절차로 등록을 해제하세요. 애플리케이션이 관리하는 변환 상태는 저장되지 않습니다. 변환기가 등록된 상태에서 내보내기를 시도하면 `BOXRIG_STATUS_BUSY`가 반환됩니다. 복원 후에는 변환기를 다시 등록한 뒤 통신을 재개하세요. [터미널과 세션 인계](./sessions.md#실행-중인-터미널을-다른-프로세스로-이동)를 참고하세요.

## 기존 연결 마이그레이션

이전의 `boxrig_terminal_config.encoding`와 `BOXRIG_ENCODING_SHIFT_JIS`을 사용하던 앱은, 연결에 맞는 변환기를 준비하여 등록합니다. 이미 연결 계층에서 변환하고 있는 앱을 훅으로 옮기는 경우, 수신 시에는 통신 채널에서 도착한 바이트를 직접 `feed()`로 전달하고, 송신 시에는 큐에서 가져온 바이트를 그대로 출력하십시오. 붙여넣기의 속도 제한은, 변환 후 통신 채널에 쓴 바이트 수로 계산합니다.

elder-terms의 `TerminalTextStream`을 실제로 등록하는 C++의 결합 예가 있습니다. CP932로 `日`과 미완의 선두 바이트를 받고, UTF-8로 전환하여 `語`를 받으면, 화면과 변환 후 로그에 남는 것은 `日�語`입니다. 생 로그에는 원래의 수신 바이트가 남습니다. 이 예에서는 ISO-2022-JP의 분할 수신, UTF-16LE의 문의 응답, 2바이트씩 보내는 붙여넣기, 0~255의 전체 바이트 값 전송도 확인할 수 있습니다. [boxrig 측의 연결 예](../../tests/test_elder_terms_encoding.cpp)·[elder-terms의 변환기](https://github.com/kekyo/elder-terms/blob/254bddc8816b38f2e74a8baa22c971492053fcf1/elder-terms-terminal/src/terminal-sessions/terminal-text-stream.cpp)

```sh
make test-elder-terms-encoding ELDER_TERMS_DIR=../elder-terms
```

이전 SDK 생성 절차에서 `data/encoding/whatwg/LICENSE`를 지정했던 경우, SDK의 입력 목록, 설치 대상, 배포 패키지 검사에서 해당 참조를 제거하십시오. 이 파일은 폐지된 Shift_JIS 변환표에 첨부되어 있던 것입니다. [이전 SDK 준비 절차의 예](https://github.com/kekyo/elder-terms/blob/254bddc8816b38f2e74a8baa22c971492053fcf1/scripts/prepare-boxrig.mts#L189)

[송수신 설정](./terminal-io.md)·[문서 목차](./index.md)
