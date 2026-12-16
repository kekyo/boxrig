# 검색 변환의 시제품 평가

[English](../en/search-capability-prototype.md) · [العربية](../ar/search-capability-prototype.md) · [Español](../es/search-capability-prototype.md) · [Français](../fr/search-capability-prototype.md) · [हिन्दी](../hi/search-capability-prototype.md) · [日本語](../ja/search-capability-prototype.md) · 한국어 · [Português](../pt/search-capability-prototype.md) · [Русский](../ru/search-capability-prototype.md) · [简体中文](../zh-CN/search-capability-prototype.md)

문자열 검색에 대소문자 변환이나 Unicode 정규화를 추가하는 시제품에 대해, 평가 결과와 채택 여부를 기록하고 있습니다. 먼저 채택 여부를 표시하고, 그 다음 변환, 원래 문자 위치와의 대응, 처리량, 정규 표현식 순으로 근거를 설명합니다. 현재 이용 가능한 검색 및 인식 API는 [문자열 가이드](./text.md)를 참조하십시오.

## 평가의 목적과 합격 여부

유니코드의 대소문자 변환, 정규화, 정규 표현식을 처리량과 메모리량을 제한한 검색에 추가할 수 있는지 평가한 기록입니다. 현재의 완전 일치 검색은 UTF-8의 바이트 일치를 사용하며, case folding이나 정규화의 플래그를 가지고 있지 않습니다.

시제품에서는 변환 후의 일치와 원래 문자 범위로의 복원을 확인했습니다. 다만, 하나의 변환을 정수 단위의 처리량으로 중단·재개하고, 외부 라이브러리 내의 확보도 상한 내에 두는 조건을 충족하지 못했기 때문에, 완전 일치 검색으로의 추가는 채택하지 않았습니다.

## 시제품과 공개 기능의 차이

시제품은 [search_transform_prototype.c](../../tests/search_transform_prototype.c)에 있으며, 제품 라이브러리로 링크되지 않습니다. 고정된 utf8proc 2.12.0과 Unicode 18.0.0을 사용하고, 총 1,112,064개의 Unicode 스칼라 변환도 테스트합니다.

나중에 추가된 정규 표현식 인식은 별도의 공개 기능입니다. 범위를 제한한 언어와 처리량을 갖는 NFA를 사용하며, 완전 일치 검색의 flag를 늘리는 방식은 아닙니다. 현재의 이용 방법은 [문자열의 획득·선택·검색](./text.md)을 참조하십시오.

## 대소문자 변환 및 정규화

| 평가한 변환 | 의미 | 포함하지 않을 것 |
| --- | --- | --- |
| 기본 대소문자 통합 | Unicode 기본 대소문자 동일시 | 로케일 고유 변환, 정규화 |
| NFC | 캐노니컬 분해 및 결합 | 호환성 매핑 |
| 캐노니컬 대소문자 무시 | 기본 대소문자 통합 및 캐노니컬 결합 | 로케일 고유 변환 |

NFKC, 악센트 제거, `UTF8PROC_IGNORE`은 대상에서 제외됩니다. 예를 들어 NFC는 `①`와 `1`을 동일시하지 않습니다. default case fold에서 `İ`는 `i`와 결합 dot이 되어, ASCII의 `i`만과는 일치하지 않습니다. 의미와 소유권은 [고정판 헤더](https://github.com/JuliaStrings/utf8proc/blob/v2.12.0/utf8proc.h)와 [공식 C API](https://juliastrings.github.io/utf8proc/doc/utf8proc_8h.html)를 대조하고 있습니다.

## 원래 문자 위치와의 대응

원래의 기록 요소 경계와 동일한 위치까지 변환한 후의 바이트 경계를 두 개의 배열에 보관합니다. 일치의 시작과 종료가 모두 대응표에 있는 경우에만 원래 범위를 반환합니다.

| 원본 문자열 | 검색 문자열·변환 | 결과 |
| --- | --- | --- |
| `Straße` | `STRASSE`, 케이스 폴드 | 일치. 원본 0~7바이트 |
| `ß` | `ss`, 케이스 폴드 | 일치. 원본 0~2바이트 |
| `ß` | `s`, 케이스 폴드 | 변환 중간에 종료되므로 불일치 |
| `Cafe`＋U+0301 | `Café`, NFC | 일치. 원본 0~6바이트 |
| `E`＋U+0301 | `é`, 캐노니컬 케이스리스 | 일치. 원본 0~3바이트 |

이러한 범위에는 터미널이 포함되지 않습니다. 제품에 채택하려면, 각 문자에 대한 변환을 연결한 결과와 문서 전체의 변환이 일치하는지를 고정 Unicode 버전의 NormalizationTest와 전체 경계에서 확인해야 합니다. 대표 예제의 성공만으로는 공개 계약을 확정하지 않습니다.

## 처리량과 메모리 조건

원본과 변환 후의 UTF-8은 각각 65,536바이트이며, 한 번의 변환에 전달하는 기록 요소는 4,096바이트, 경계는 최대 65,537개입니다. 보유량의 상한은 `65,537 + 2 × 65,537 × sizeof(size_t)`이며, 64비트라면 1,114,129바이트, 32비트라면 589,833바이트입니다. 실패 시에는 중간의 객체를 반환하지 않습니다.

모든 스칼라를 개별적으로 변환했을 때의 최대 출력은, case fold가 U+0390의 2→6바이트, NFC와 canonical caseless가 U+1D160의 4→12바이트였습니다. 이는 고정 데이터 버전의 실측값이며, 향후 버전의 상한으로 고정하지는 않습니다.

`utf8proc_map()`는 내부에서 필요한 양을 확보하며, caller의 allocator나 확보 전의 hard limit를 받지 않습니다. 한 번의 처리 중간 상태를 반환하는 재개 API도 없습니다. 이 [공개 API의 조건](https://github.com/JuliaStrings/utf8proc/blob/v2.12.0/utf8proc.h)으로 인해, 현재 검색과 동일한 처리량·확보 계약을 구현할 수 없습니다.

재검토할 경우, 스칼라 변환, 캐노니컬 오더링, 합성을 정수 단위로 재개할 수 있는 커서와, 컬러 소유의 고정 용량 스토리지, 원래 경계에 대한 대응을 먼저 설계합니다. 문자열의 변환 결과만 추가하면 되는 변경이 아닙니다.

## 정규 표현식

POSIX의 [regexec](https://pubs.opengroup.org/onlinepubs/9799919799/functions/regexec.html)는 표준 API에 길이가 지정된 subject, 중단 및 재개, stack/heap과 처리량의 상한이 없으며, Win32와의 공통 구현도 되지 않기 때문에 채택하지 않았습니다.

[PCRE2](https://www.pcre.org/current/doc/html/pcre2api.html)에는 길이가 지정된 subject, match·depth·heap limit, callout에 의한 중단이 있습니다. 그러나 중단된 상태에서 계속되는 cursor가 아니라, 재호출 시 탐색을 다시 수행합니다. JIT에서는 제한의 의미도 달라집니다. 전체 본문의 상한이 지정된 복사본을 전달하는 방법은, 전체 스크롤 기록의 복사본을 피하는 검색 조건과 일치하지 않습니다.

현재의 인식 기능에는 boxrig 고유의 Thompson NFA를 사용하고 있습니다. state, 처리량, 논리 행, 결과, snapshot의 상한과 pull event를 공개하고 있습니다. 후방·절곡이 포함된 대화형 regex search, capture, backreference, lookaround, 정규화, case folding은 추가하지 않았습니다.

## 재검증 방법과 출처

`make test`에는 프로토타입의 기능, 메모리 할당, 모든 유니코드 스칼라 값에 대한 검사가 포함됩니다. 각 테스트의 구성은 [Makefile](../../Makefile)과 [프로토타입 테스트](../../tests/test_search_transform_prototype.c)에서 확인할 수 있습니다. 테스트를 위해 배포용 코드에 프로토타입을 링크할 필요는 없습니다.

정규 표현식의 외부 조건은 [PCRE2의 제한](https://www.pcre.org/current/doc/html/pcre2limits.html) 및 [build·resource limits](https://www.pcre.org/current/doc/html/pcre2build.html)를, 채택한 인식기의 처리량은 [문자 처리의 측정](./text-workload-measurements.md)을 참조하십시오.

[문서 목차](./index.md)
