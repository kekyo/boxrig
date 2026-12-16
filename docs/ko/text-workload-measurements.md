# 문자 처리의 처리량과 보유량

[English](../en/text-workload-measurements.md) · [العربية](../ar/text-workload-measurements.md) · [Español](../es/text-workload-measurements.md) · [Français](../fr/text-workload-measurements.md) · [हिन्दी](../hi/text-workload-measurements.md) · [日本語](../ja/text-workload-measurements.md) · 한국어 · [Português](../pt/text-workload-measurements.md) · [Русский](../ru/text-workload-measurements.md) · [简体中文](../zh-CN/text-workload-measurements.md)

검색, 출현 모니터링, 정규 표현식 인식, 복사·붙여넣기에서 사용되는 처리량과 메모리량을 조사하는 방법을 설명합니다. 측정 드라이버는 긴 스크롤 기록이나 다수의 일치를 포함하는 입력을 생성하고, 방문한 셀 및 바이트, 확보량, 알림 큐의 최대 항목 수를 출력합니다. API 사용법과 짧은 코드 예제는 [문자열 가이드](./text.md)를 참조하십시오.

## 대상 기능

전체 일치 검색의 재개, 출현 모니터링의 초기 스캔 및 변경 알림, 정규 표현식에 의한 인식, 문자열의 복사 및 붙여넣기를 대상으로 합니다. 처리한 셀 및 바이트, 공개 API의 work unit, 확보량을 세고, 처리량과 보유량의 상한을 확인합니다. 일반 테스트의 합격 여부에는 경과 시간을 사용하지 않습니다.

## 실행 방법

리포지토리 루트에서 실행합니다. 빌드 환경은 [빌드 가이드](./building.md)를 참조하십시오.

```sh
make measure-text-workloads
```

각 워크로드를 별도 프로세스로 시작하고, `MEASURE text workload=...`로 시작하는 줄을 표준 출력으로 내보냅니다. 측정용 빌드만 `BOXRIG_MEASURE_TEXT_WORKLOADS`를 정의하며, 일반 라이브러리에는 카운터나 측정 분기를 포함하지 않습니다. 기본 컴파일 설정은 `-O2 -g`이며, ASan/UBSan은 추가하지 않습니다. 입력 생성과 측정 처리는 [measure_text_workloads.c](../../tests/measure_text_workloads.c), 빌드와 실행 대상은 [Makefile](../../Makefile)에서 확인할 수 있습니다.

다수의 기존 일치 항목을 유지한 채 업데이트하는 조건은 빌드 후에 개별적으로 실행할 수 있습니다.

```sh
build/text-measurement/measure_text_workloads recognizer-retained-matches
```

전체 테스트에서는 이 드라이버의 `self-test`를 사용하여 작은 입력으로 카운트와 결과의 일치 여부를 확인합니다. 결과를 저장할 경우, 대상 커밋, 입력, 빌드 설정, 실행 환경도 함께 기록해 주세요.

## 입력 및 지표

| 워크로드 | 입력·목적 |
| --- | --- |
| `maximum-scrollback` | 1열, 스크롤 기록 1,048,576행에서 불일치 검색 |
| `long-soft-wrap` | 262,145개의 `a`로 구성된 1논리행에서 불일치 검색 |
| `many-matches` | 초기 모니터링에서 65,536행의 `hit`를 열거 |
| `continuous-output` | 1 MiB의 초기 데이터를 스캔하기 전에, 256행의 `hit`를 추가 |
| `large-copy-paste` | 1 MiB의 스냅샷을 64 KiB씩 16개 조각으로 전송 |
| `recognizer-long-line` | 1,048,576개의 `a`를 `a+`로 1건으로 인식 |
| `recognizer-many-patterns` | 4,096개의 `a`에 32개의 인식기를 등록 |
| `recognizer-continuous-output` | 동일한 논리 행을 4,096회 `hit`/`miss`로 교대로 변경 |
| `recognizer-off-viewport` | 262,143행의 스크롤 기록 맨 앞에 있는 `target`을 인식 |
| `recognizer-retained-matches` | 기존의 1,024개 일치 항목을 유지한 채 다른 행을 업데이트하고, 일치 항목의 식별자를 확인 |

마지막 조건은 개별 실행용이며, `make measure-text-workloads`은 처음의 9개 조건을 실행합니다. 처음의 9개 조건에서는 이미지나 알림 등 대상에서 제외되는 용량을 0으로 합니다. 이벤트 용량에는 필요 개수와 종단의 여유를 두고, overflow 확인과 보유량 측정을 구분합니다. 이 중 인식기의 4개 조건은 dirty line 용량을 1로 하며, 불일치하는 스크롤 기록 전체를 보유하지 않는 것도 확인합니다.

| 출력 항목 | 의미 |
| --- | --- |
| `fragments`, `projected_bytes` | 스크롤 기록 및 표시 중인 물리적 행 조각 수, 대상이 되는 논리 본문의 UTF-8 바이트 수 |
| `visited_cells`, `visited_bytes` | 해시, 투영, 검색·감시에서 실제로 방문한 양 |
| `work_units`, `dispatches` | 공개 budget에서 소비한 양, budget 4,096에서의 호출 횟수 |
| `recognizers`, `events`, `matches` | 등록한 인식기, 추출한 이벤트, 일치 건수 |
| `input_bytes`, `paste_chunks` | 처리 대상의 입력 바이트 수, 붙여넣기로 전송한 조각 수 |
| `allocations`, `allocation_peak_bytes` | 측정 구간에서의 할당 횟수, 해당 구간에서 시작된 할당의 동시 생존량 최댓값 |
| `peak_rss_kib` | 입력 구성을 포함한 프로세스 생존 기간의 최대 RSS |
| `event_queue_high_water`, `staging_queue_high_water` | 모니터링의 게시·보류 큐에 동시에 보유한 이벤트의 최대 개수 |
| `recognizer_event_queue_high_water` | 인식 이벤트 큐의 최대 보유 항목 수 |
| `recognizer_prepare_steps`, `recognizer_unbudgeted_prepare_steps` | 인식의 줄 끝·UTF-8·경계·준비 처리의 스텝 수, 그중 budget에 계상하지 않은 수 |
| `recognizer_cursor_creations` | NFA의 상태 영역을 새로 확보한 횟수 |
| `recognizer_match_identity_comparisons` | 유지된 일치 항목과 식별자를 대조한 횟수 |

조건마다 측정하는 항목이 다르며, 값이 설정되지 않은 항목은 0이 됩니다. 예를 들어 `recognizer-retained-matches`는 식별자 유지 및 비교 횟수를 확인하는 조건으로, RSS는 측정하지 않습니다.

## 처리량과 보유량 읽는 방법

전체 일치 검색은 추가 인덱스를 가지지 않고, budget이 부여된 선형 스캔을 계속합니다. 긴 1개 논리 행도 여러 번에 나누어 처리할 수 있으며, 소비량의 합계와 재개 횟수는 `work_units`와 `dispatches`로 확인할 수 있습니다. 모니터링에서는 변경되지 않는 초기 스냅샷을 스캔하고, 그 기간 동안의 향후 이벤트를 고정 용량으로 유지합니다. 내용의 해시는 변경된 행에 대해 재계산합니다.

인식기는 줄 끝 탐색 및 UTF-8 준비 처리도 budget에 계상하고, NFA의 상태 영역을 재사용합니다. `recognizer_unbudgeted_prepare_steps`는 준비 처리에 계상 누락이 없는지 확인하는 지표입니다. `recognizer-retained-matches`에서는 업데이트하지 않은 줄의 일치 식별자가 유지되는 것도 확인합니다.

복사 시에는 필요한 범위의 데이터를 가진 스냅샷을 생성하고, 붙여넣기 시에는 기존의 트랜잭션으로 분할하여 전송합니다. 이 조건에서 `work_units`가 0이라고 해도, 복사나 전송이 없었다는 의미는 아닙니다. 검색 재개 처리가 소비하는 단위와, 복사·붙여넣기의 바이트 수 및 조각 수는 구분하여 읽어 주십시오.

확보량은 linker wrapper에서 집계합니다. 초기 데이터를 구축한 이후부터 측정하는 조건에서는 해당 데이터의 확보량을 `allocation_peak_bytes`에 포함하지 않습니다. RSS는 초기 데이터도 포함하므로, 둘은 측정 범위가 다릅니다.

## 한계 및 관련 API

이 측정으로 확인할 수 있는 것은 지정된 입력과 용량 설정에서의 처리량, 보유량, 결과의 일관성입니다. RSS는 OS나 allocator에도 의존합니다. 일반적인 작업 시간이나 다른 터미널과의 속도 비교로 바꾸어 해석하지 마십시오.

예산 및 용량 지정, 결과 가져오기는 [문자열 가이드](./text.md), 현재의 관리 방법은 [내부 설계](./development/internals.md)를 참조하십시오. Unicode 변환의 시제품과 공개 기능의 차이는 [검색 변환의 시제품 평가](./search-capability-prototype.md)에서 설명하고 있습니다.

[문서 목차](./index.md)
