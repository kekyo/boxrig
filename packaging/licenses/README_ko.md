# boxrig 및 서드파티 컴포넌트의 라이선스

[English](./README.md) · [العربية](./README_ar.md) · [Español](./README_es.md) · [Français](./README_fr.md) · [हिन्दी](./README_hi.md) · [日本語](./README_ja.md) · 한국어 · [Português](./README_pt.md) · [Русский](./README_ru.md) · [简体中文](./README_zh-CN.md)

boxrig 자체의 코드는 MIT 라이선스입니다. 본문은 `LICENSE`에 있습니다. 포함된 라이브러리나 생성된 데이터에는 각각의 저작권 표시와 배포 조건이 적용됩니다. 재배포하는 결과물에 대응하는 본문과 표시를 유지하십시오. 이 디렉터리에는 동일한 OS용 SDK의 각 구성에서 사용하는 표시를 모아 수록하고 있습니다. 개별 라이브러리만 사용하는 경우, 표에 있는 모든 컴포넌트를 사용하는 것은 아닙니다.

## 공통 내장 코드 및 데이터

| 컴포넌트 | 사용 위치 | 라이선스 본문 |
| --- | --- | --- |
| [utf8proc](https://github.com/JuliaStrings/utf8proc) | core의 유니코드 처리 | `utf8proc-LICENSE.md`. MIT 및 유니코드 데이터 표시를 포함한 전체 텍스트 |
| [libpng](https://github.com/pnggroup/libpng) | core의 PNG 처리 | `libpng-LICENSE`. PNG Reference Library License |
| [zlib](https://github.com/madler/zlib) | core의 압축 처리 | `zlib-LICENSE` |
| [Unicode 18.0.0](https://www.unicode.org/Public/18.0.0/ucd/) | UI 단어 경계 테이블 | `Unicode-LICENSE.txt`. Unicode License V3 |

libpng와 zlib의 바이너리 배포 시 감사 문구는 필수는 아니지만, SDK에는 해당 본문을 수록하고 있습니다. utf8proc에 포함된 Unicode 데이터의 표시와 UI의 Unicode License V3는 둘 다 유지합니다. 이러한 파일의 라이선스를 boxrig의 MIT로 대체하는 것은 아닙니다.

## Linux

Linux용으로는 데모 URL 실행 처리에 사용하는 [cardio](https://github.com/kekyo/cardio)의 `cardio-LICENSE`와, [Wayland 프로토콜](https://gitlab.freedesktop.org/wayland/wayland-protocols)의 `Wayland-protocols-COPYING`, `Wayland-protocols-NOTICES.md`를 포함합니다. 후자에는 생성 코드의 원본이 된 각 XML의 저작권 표시와 이용 조건을 남겨 두었습니다.

GTK 3, GTK 4, Pango, GLib/GObject/GIO, IBus, ATK, glibc 등의 시스템 공유 라이브러리를 사용합니다. 이러한 라이브러리와 그 사용에는 LGPL이 적용됩니다. 본문은 `LGPL-2.1.txt`에 있습니다. Cairo는 LGPL 2.1 또는 MPL 1.1 중에서 선택할 수 있으며, 이 배포에서는 LGPL 2.1을 선택합니다. 참조처는 [GTK](https://docs.gtk.org/gtk4/), [Cairo](https://www.cairographics.org/), [LGPL 2.1](https://www.gnu.org/licenses/old-licenses/lgpl-2.1.html)입니다.

배포하는 실행 파일은 사용자 시스템에 있는 공유 라이브러리에 동적 링크하는 구성을 전제로 합니다. 인터페이스가 호환되는 수정 버전으로 교체하는 것과, 그 동작 확인을 위한 수정 및 리버스 엔지니어링을 방해하지 않습니다. 시스템 라이브러리 자체를 동봉하거나 정적으로 포함하는 경우에는, 해당 소스나 재링크 수단 등의 배포 조건을 별도로 충족해야 합니다.

## Windows와 GCC 런타임

Windows용으로는 MinGW-w64 런타임의 표시를 `MinGW-w64-LICENSE.txt`로 수록합니다. GCC 런타임에 대해서는 `GPL-3.0.txt`와 `GCC-Runtime-Library-Exception.txt`를 수록합니다. Linux용 C++ 제작 데모에서도 GCC 런타임을 사용합니다. [GCC의 예외 조항](https://www.gnu.org/licenses/gcc-exception-3.1.html)을 충족하는 빌드에서는 boxrig 자체의 코드를 MIT 그대로 배포할 수 있습니다. 런타임 라이브러리 자체를 재배포하는 경우에는 해당 라이브러리에 대해 소스 제공 등의 조건을 충족하십시오. [GCC의 설명](https://www.gnu.org/licenses/gcc-exception-3.1-faq.html)을 참조하십시오.

일반적인 Windows 구성은 OS에 포함된 ConPTY를 사용하며, Microsoft의 실행 파일은 포함하지 않습니다. 포함된 ConPTY를 선택한 경우, 실행 파일과 함께 `LICENSE.conpty.txt` 및 `NOTICE.conpty.md`를 보관하십시오. 상위 NOTICE에는 Windows Terminal의 다른 구성을 위한 표시도 포함되어 있습니다. 대상은 [ConPTY 1.24.260710001](https://www.nuget.org/packages/Microsoft.Windows.Console.ConPTY/1.24.260710001)과 이에 대응하는 [Windows Terminal v1.24.11911.0](https://github.com/microsoft/terminal/releases/tag/v1.24.11911.0)입니다.

## 출처 및 소스로부터의 이용

리포지토리의 `packaging/licenses/`로 복사한 상위 소스는 `sources.json`에 취득 원본 URL과 SHA-256을 기록하고 있습니다. MinGW-w64 소스는 11.0.1, GCC 소스는 13.2.0의 상위 배포 패키지에 해당합니다. 서로 다른 툴체인으로 배포 패키지를 만드는 경우, 해당 버전의 조건을 대조하십시오. 종속 코드의 버전은 리포지토리의 서브모듈을 참조하고, 생성 데이터의 버전은 각 데이터의 출처 정보에서 확인할 수 있습니다.

boxrig을 submodule이나 GitHub의 소스 ZIP에서 사용하는 경우에도, 종속 코드와 데이터에 부속된 라이선스를 유지하십시오. 결과물을 재배포할 때는 사용한 구성에 대응하는 표시를 동봉하십시오. SDK의 부분적인 제거 시에도, 다른 모듈에서도 사용하는 라이선스 표시는 남겨 두십시오.
