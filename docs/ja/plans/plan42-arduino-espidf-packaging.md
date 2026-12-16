# Plan 42　boxrig 1.0.0のArduino・ESP-IDF向けソースを一本化し、タグから各版を自動配布する

## 目的と配布先

利用者が同じboxrigの配布物を使い、プロジェクトごとに端末の機能を選べるようにする。小型のログ表示にはCompact、双方向のUnicode端末にはVTを使う。VTに画像を重ねる場合はKitty graphicsを有効にする。どの構成も公開ヘッダーは`<boxrig.h>`とし、使わない機能はマイコンのプログラムから省く。

開発は引き続き[kekyo/boxrig](https://github.com/kekyo/boxrig)で行う。開発元の`main`に含まれるコミットにバージョンタグを付けてpushすると、GitHub Actionsで配布物を生成し、検査後に次の2か所へ自動で公開する。

| 公開先 | 公開する内容 |
| --- | --- |
| [kekyo/boxrigのGitHub Releases](https://github.com/kekyo/boxrig/releases) | 従来のLinux版9点、Windows版2点にArduino・ESP-IDF向けの統合版ZIPを加えた計12点 |
| 配布リポジトリ[kekyo/boxrig-artifacts](https://github.com/kekyo/boxrig-artifacts) | 統合版ZIPを展開したソース一式。開発元と同名のタグを付け、Arduino Library ManagerとESP-IDFから参照できるようにする |

GitHub Releasesは開発元だけで作成する。ライブラリ名は`boxrig`のままとし、Arduinoへの初回登録とPlatformIO Registryへの公開は手順8で別に行う。

この計画でいう「現行」は、調査時の開発元の`7e59e51`、手元の1.0.0用パッケージ、公開済みの20版を指す。実装後の利用方法は[LovyanGFX向けの手順](../platforms/lovyangfx.md)、公開前の検証結果は末尾に記す。

| 利用環境 | 利用者がboxrigを指定する場所 | 機能を選ぶ場所 |
| --- | --- | --- |
| Arduino IDEとESP32 | ライブラリマネージャーで`boxrig`を検索 | スケッチと同じフォルダーの`build_opt.h` |
| PlatformIOのArduino環境 | `platformio.ini`の`lib_deps` | 同じ環境の`build_flags` |
| ESP-IDF単独 | アプリケーションの`main/idf_component.yml`に配布先とGitタグを記載 | `idf.py menuconfig`または`sdkconfig.defaults` |
| PlatformIOのESP-IDF環境 | アプリケーションのコンポーネントに同じ`idf_component.yml`を置く | ESP-IDFのプロジェクト設定を使う |

## 現行の配布物と統合する理由

[Plan 40](./plan40-lovyangfx-ui.md)でCompactとVTを分け、[Plan 41](./plan41-lovyangfx-kitty-graphics.md)で画像対応のVTを追加した。3つのZIPにはCとC++のソースが入っている。プリビルドした`.a`や`.o`は含まず、現在もスケッチのビルド時にライブラリをコンパイルする。

| 現在のライブラリ名 | 1.0.0用ZIPのファイル名と実測サイズ | 公開ヘッダー | 構成ごとの収録内容 |
| --- | --- | --- | --- |
| `boxrig` | `boxrig-1.0.0-arduino.zip` 113,853バイト | `boxrig.h` | Compact用の処理と8×13画素のフォント |
| `boxrig-vt` | `boxrig-1.0.0-arduino-vt.zip` 368,752バイト | `boxrig_vt.h` | Unicode VT用の処理、4×8画素のフォント、utf8proc |
| `boxrig-graphics` | `boxrig-1.0.0-arduino-graphics.zip` 1,094,597バイト | `boxrig_graphics.h` | VT版に画像処理、libpng、zlibを追加 |

[Arduino用の生成規則](https://github.com/kekyo/boxrig/blob/7e59e513b26fc3cea52194a81878be4bfa9ffb9b/packaging/arduino/rules.mk)でソースとフォントを選び、[設定の生成処理](https://github.com/kekyo/boxrig/blob/7e59e513b26fc3cea52194a81878be4bfa9ffb9b/tools/codegen/src/generate-config.ts)で各機能の値を配布時に固定している。異なる値を指定すると、配布した`boxrig/config.h`でコンパイルエラーになる。[画像対応版の設定](https://github.com/kekyo/boxrig/blob/7e59e513b26fc3cea52194a81878be4bfa9ffb9b/packaging/arduino/graphics_options.h)でも画像の合成を常に有効にしている。現在の配布物では利用者がコンパイラにマクロを渡すだけで構成を切り替えることはできない。

[現在の利用手順](https://github.com/kekyo/boxrig/blob/7e59e513b26fc3cea52194a81878be4bfa9ffb9b/docs/ja/platforms/lovyangfx.md)では、Arduino IDEから選んだZIPを読み込む。PlatformIOでは同じZIPを`file://boxrig.zip`で参照する。各ZIPに[library.properties](https://github.com/kekyo/boxrig/blob/7e59e513b26fc3cea52194a81878be4bfa9ffb9b/packaging/arduino/library.properties.in)と[library.json](https://github.com/kekyo/boxrig/blob/7e59e513b26fc3cea52194a81878be4bfa9ffb9b/packaging/arduino/library.json.in)があり、どちらも描画ライブラリのLovyanGFX 1.3.1以上に依存している。

当初は3構成のまま公開する案も検討した。[Arduino Library Manager](https://github.com/arduino/library-registry/blob/main/FAQ.md)は、登録したリポジトリのタグごとにルートの`library.properties`を読む。GitHub Releasesに添付したZIPを指定する仕組みはなく、Gitサブモジュールの中身も配布されない。開発元のルートには`library.properties`がなく、依存コードの一部はサブモジュールである。

3構成を別名で登録する案では、Arduino用の配布リポジトリが3つ必要になる。PlatformIOにも3件を公開することになる。構成を選ぶ時点を利用者のビルド時に移せば、機能を追加しても配布先とライブラリ名を増やさずに済む。ダウンロード量はCompact単体より増えるため、ZIPの容量とマイコンのフラッシュ・RAM使用量を分けて測る。

## 開発元のGitHub Releasesに添付するファイル

2026年12月16日に[公開済みのリリース一覧](https://api.github.com/repos/kekyo/boxrig/releases?per_page=100)を取得し、[0.1.0](https://github.com/kekyo/boxrig/releases/tag/0.1.0)から[0.20.0](https://github.com/kekyo/boxrig/releases/tag/0.20.0)までの20版、計220ファイルを照合した。各版ともLinux版9点とWindows版2点で、版番号を除くファイル名はすべて一致した。1.0.0からは次の12点を添付する。`<version>`には開発元のタグと一致する版番号を使う。

| 対象 | ファイル名 | `<arch>`に入るCPU名 | 点数 |
| --- | --- | --- | --- |
| Debian 13 | `boxrig-<version>-linux-debian-trixie-<arch>.tar.gz` | `x86_64`、`i686`、`arm64`、`armv7l`、`riscv64` | 5 |
| Ubuntu 24.04 | `boxrig-<version>-linux-ubuntu-24.04-<arch>.tar.gz` | `x86_64`、`arm64` | 2 |
| Ubuntu 26.04 | `boxrig-<version>-linux-ubuntu-26.04-<arch>.tar.gz` | `x86_64`、`arm64` | 2 |
| Windows | `boxrig-<version>-win32-<arch>.zip` | `amd64`、`i686` | 2 |
| Arduino・ESP-IDF | `boxrig-<version>-arduino.zip` | 全構成共通 | 1 |

従来と同じく、対象ブランチは`main`、タグは`1.0.0`のように先頭に`v`を付けない形式とする。タイトル、本文、各添付ファイルのラベルは空欄とし、リリースノートを自動生成せずに正式版として公開する。

[GitHubが自動で用意するソースコード](https://docs.github.com/en/repositories/releasing-projects-on-github/about-releases)のZIPとtar.gzはアップロードの対象外とする。従来の画面表示はこの2点を含めて13点、統合後は14点になる。Arduino IDEから手動で導入する場合は、添付した`boxrig-<version>-arduino.zip`を選ぶ。

## 統合版の構成

### 1つの配布物から各環境でビルドする

[build_package.sh](../../../build_package.sh)で`artifacts/boxrig-<version>-arduino.zip`を1つ生成する。ZIPを展開したときの最上位フォルダーを`boxrig/`とする。配布リポジトリにはこのフォルダーの中身をルートに置く。GitHub Releasesへの添付とPlatformIOへの公開には、検査した同じZIPを使う。

| 配布リポジトリのルートからの位置 | 用途 |
| --- | --- |
| `library.properties`、`library.json` | ArduinoとPlatformIO向けの名前、バージョン、ヘッダー、依存関係 |
| `idf_component.yml`、`CMakeLists.txt`、`Kconfig` | ESP-IDF向けの依存関係、ビルド対象、機能選択 |
| `src/boxrig.h`、`src/boxrig/` | 共通の入り口、端末の公開API、各ソースが参照する設定 |
| `src/core/`、`src/lovyangfx/` | 端末処理と描画処理。構成によって選ぶソースのコンパイル条件もここに置く |
| `extras/` | 条件付きで読み込む実装、utf8proc、libpng、zlibと各ライセンス |
| `examples/` | Compact、VT、画像表示、スクロールと選択を試す例と各例の設定 |
| `LICENSE`、`README_ja.md`、`README.md` | boxrigのライセンスと日英の利用手順 |

バージョンは従来どおり`screw-up`の`format`で取得する。[メタデータ生成処理](../../../tools/codegen/src/generate-arduino-metadata.ts)では構成別の名前を廃止し、ライブラリ名を`boxrig`、ヘッダーを`boxrig.h`にそろえる。ZIP名、各形式のバージョン、配布用のGitタグには同じ値を使う。配布先だけでソースを修正しない。

### 利用者が選ぶ機能

| Arduino用のマクロ案 | ESP-IDF用の設定案 | 有効にしたときの動作 |
| --- | --- | --- |
| `BOXRIG_VT` | `CONFIG_BOXRIG_VT` | Unicode、拡張VT制御、代替画面、端末応答を使う |
| `BOXRIG_KITTY_GRAPHICS` | `CONFIG_BOXRIG_KITTY_GRAPHICS` | VTでKitty graphicsの受信、復号、合成を使う |
| `BOXRIG_LGFX_SCROLLBACK` | `CONFIG_BOXRIG_LGFX_SCROLLBACK` | VTで履歴の移動とスクロールバーを使う |
| `BOXRIG_LGFX_SELECTION` | `CONFIG_BOXRIG_LGFX_SELECTION` | VTで範囲選択とコピーを使う |

既定値はすべて無効とする。Arduinoでは各値を0か1で指定する。スクロールバックと選択はVTで個別にも同時にも使える。画像をビルドに含めた場合も、端末ごとの画像の保持量や復号に使うメモリーの上限は従来どおり`BoxrigConfig`で指定する。

| VT | Kitty graphics | ビルド結果 | コンパイルする同梱ライブラリ |
| --- | --- | --- | --- |
| 0 | 0 | Compact。ASCII、16色、カーソル操作 | なし |
| 1 | 0 | VT。画像照会への応答なし | utf8proc |
| 1 | 1 | 画像対応のVT | utf8proc、libpng、zlib |
| 0 | 1 | Arduinoでは`#error`で理由を表示。ESP-IDFの設定画面では選択不可 | 該当なし |

公開設定から[端末処理の機能定義](../../../include/boxrig/config.h)と[描画側の設定](../../../src/lovyangfx/boxrig_options.h)を一緒に決める。Compactでは`BOXRIG_FEATURE_COMPACT_CELLS`と`BOXRIG_FEATURE_LOG_CURSOR`を有効にする。VTではUnicode用のセルを使い、拡張VTと代替画面を有効にする。画像の設定は`BOXRIG_FEATURE_KITTY_GRAPHICS`と`BOXRIG_LGFX_KITTY_GRAPHICS`の両方に反映する。

組み込み版で省いてきた文字コード変換フック、テキスト監視・認識、履歴圧縮、チェックポイントは引き続き無効にする。LinuxとWindowsのSDKでは、ビルド済みのライブラリと設定を一致させるために既存の固定処理を残す。

### ソースの選択と設定の不一致

[Arduinoのライブラリ仕様](https://docs.arduino.cc/arduino-cli/library-specification/)では、`src/`以下のソースを再帰的にコンパイルする。[compact.c](../../../src/core/compact.c)と[terminal.c](../../../src/core/terminal.c)は、どちらも`boxrig_terminal_create`などを定義する。両方を無条件でビルドすると実装が重複する。

[utf8procの既存の取り込み方](https://github.com/kekyo/boxrig/blob/7e59e513b26fc3cea52194a81878be4bfa9ffb9b/packaging/arduino/utf8proc.c)を応用する。構成によって使い分ける実装を`src/`の外に置き、共通設定を読んでから対応する実装を1つだけ取り込む短いソースを生成する。既存の生成処理に合わせて`funcity`を使い、外部ライブラリのソースは変更しない。ESP-IDFではCMakeから必要な実装を直接選べる。同じ実装を2度コンパイルしないようにする。

[Arduinoのビルド手順](https://docs.arduino.cc/arduino-cli/sketch-build-process/)では、スケッチから生成したC++ファイルとライブラリの各C・C++ファイルを別々にコンパイルする。`.ino`だけに書いた`#define`は、ほかのファイルには伝わらない。[Boxrig、BoxrigConfig、BoxrigLimits](../../../src/lovyangfx/boxrig.h)や[boxrig_terminal](../../../src/core/terminal_internal.h)のメモリー配置は機能によって変わる。

既存の描画側では、機能ごとにC++の名前空間を変えて一部の設定不一致をリンク時に検出している。[配布物の試験](../../../tests/check_arduino_package.sh)にはスケッチだけで範囲選択を有効にする例がある。統合後はCompactとVTの切り替えも含め、異なる設定で作ったオブジェクトを誤って組み合わせたときに検出できるかを検証する。

## 環境ごとの設定と依存関係

### Arduino IDEでスケッチごとに選ぶ

ESP32ではスケッチの隣に`build_opt.h`を置く。[Arduino ESP32 2.0.17のビルド定義](https://github.com/espressif/arduino-esp32/blob/2.0.17/platform.txt#L170-L191)と[3.3.7の定義](https://github.com/espressif/arduino-esp32/blob/3.3.7/platform.txt#L129-L154)を確認した。どちらもこのファイルをCとC++のコンパイラに渡す。拡張子は`.h`だが、中にはコンパイラの引数を書く。

Compactなら設定ファイルは不要。VTだけなら次の1行目を使い、画像も使う場合は2行目を加える。

```text
-DBOXRIG_VT=1
-DBOXRIG_KITTY_GRAPHICS=1
```

スクロールと選択の例では、VTの指定に`-DBOXRIG_LGFX_SCROLLBACK=1`と`-DBOXRIG_LGFX_SELECTION=1`を加える。各スケッチ例にも必要な設定を同梱する。設定を書き換えたときやファイルを取り除いたときに、前回のビルド結果が残らないかを確かめる。

`build_opt.h`への対応はボードの開発環境によって異なる。ほかに次の2案を検討した。

| 方法 | 利点と制約 |
| --- | --- |
| スケッチに`boxrig_config.h`を置き、共通設定から`__has_include`で読み込む | プロジェクトに`#define`を保存できる。[3.3.7](https://github.com/espressif/arduino-esp32/blob/3.3.7/platform.txt#L51)ではスケッチのパスを検索する。[2.0.17](https://github.com/espressif/arduino-esp32/blob/2.0.17/platform.txt)には同じ指定が見当たらず、共通の手順にはできない |
| インストールしたライブラリ内の設定を編集する | [既存の設定ヘッダー](../../../src/lovyangfx/boxrig_options.h)と同じ方法。ほかのプロジェクトにも影響し、更新時に再設定が必要になるため補助手段とする |

### PlatformIOでArduinoを使う

公開後は[lib_deps](https://docs.platformio.org/en/latest/projectconf/sections/env/options/library/lib_deps.html)に所有者とライブラリ名を指定する。ライブラリにも適用する定義は[build_flags](https://docs.platformio.org/en/latest/projectconf/sections/env/options/build/build_flags.html)にまとめる。画像対応の例を示す。`kekyo`はPlatformIOの所有者名の仮定で、公開前にアカウントを確認する。

```ini
[env:console]
platform = espressif32
framework = arduino
board = esp-wrover-kit
lib_deps = kekyo/boxrig@^1.0.0
build_flags =
    -DBOXRIG_VT=1
    -DBOXRIG_KITTY_GRAPHICS=1
```

LovyanGFXの下限は1.3.1に保つ。`library.properties`には`depends=LovyanGFX (>=1.3.1)`、`library.json`の依存関係には`"lovyan03/LovyanGFX": ">=1.3.1"`と記載する。Arduino IDEでは依存ライブラリもインストールする選択肢が表示される。[Arduino CLI](https://docs.arduino.cc/arduino-cli/library-specification/)と[PlatformIO](https://docs.piolabs.com/reference/library-json/dependencies)では自動取得を確認する。

### ESP-IDF単独で使う

現行の[ESP-IDF用コンポーネント](https://github.com/kekyo/boxrig/blob/7e59e513b26fc3cea52194a81878be4bfa9ffb9b/packaging/espidf/boxrig/CMakeLists.txt)は既にArduinoなしで動作する。[公開ヘッダー](../../../src/lovyangfx/boxrig.h)では`Arduino.h`と`Print`の継承をArduino環境に限っている。[LCDの動作例](https://github.com/kekyo/boxrig/blob/7e59e513b26fc3cea52194a81878be4bfa9ffb9b/examples/esp_wrover_idf/main/main.cpp)でも、Arduinoが有効ならビルドを中止する。描画先にはどの環境でも利用者が初期化したLovyanGFXの画面を渡す。

現在はCMakeから3階層上にある開発元のソースを参照する。利用者は`EXTRA_COMPONENT_DIRS`でboxrigとLovyanGFXの場所を指定し、`project.cmake`の読み込み前に機能を選ぶ。統合版では配布物の中でソースの参照を完結させる。

[IDF Component Manager](https://docs.espressif.com/projects/esp-idf/en/v6.0/esp32/api-guides/tools/idf-component-manager.html)は、各コンポーネントの`idf_component.yml`を読み、依存先を再帰的に取得する。利用者がアプリケーションの`main/idf_component.yml`に書く依存先はboxrigだけとする。

```yaml
dependencies:
  boxrig:
    git: https://github.com/kekyo/boxrig-artifacts.git
    version: "1.0.0"
```

配布リポジトリ直下の`idf_component.yml`には、[boxrig自身の版](https://docs.espressif.com/projects/idf-component-manager/en/latest/reference/manifest_file.html#version)と依存関係を記載する。公開ヘッダーからLovyanGFXの型を参照するため、[`require: public`](https://docs.espressif.com/projects/idf-component-manager/en/latest/reference/manifest_file.html#component-dependencies)で呼び出し側にもヘッダーを公開する。

```yaml
version: "1.0.0"
dependencies:
  LovyanGFX:
    git: https://github.com/lovyan03/LovyanGFX.git
    version: "1.3.1"
    require: public
```

Git依存の`version`にはタグを指定する。新たにマニフェストを置いた既存プロジェクトでは`idf.py reconfigure`を実行する。解決した依存関係は`dependencies.lock`に記録され、ソースは`managed_components/`に配置される。[LovyanGFX 1.3.1のCMake定義](https://github.com/lovyan03/LovyanGFX/blob/1.3.1/boards.cmake/esp-idf.cmake)にはESP-IDF 6系のLCD、GPIO、SPIなどの依存先も記載されている。

ESP-IDFでは[Kconfigとプロジェクト設定](https://docs.espressif.com/projects/esp-idf/en/v6.0/esp32/api-guides/kconfig/project-configuration-guide.html)を利用する。`idf.py menuconfig`でVTを選んだときだけ、画像、スクロール、選択の設定を表示する。画像対応をプロジェクトの初期値にする場合は`sdkconfig.defaults`に次の2行を記載する。

```ini
CONFIG_BOXRIG_VT=y
CONFIG_BOXRIG_KITTY_GRAPHICS=y
```

[ESP-IDFのビルド仕様](https://docs.espressif.com/projects/esp-idf/en/stable/esp32/api-guides/build-system.html)では設定の読み込みに先立ってコンポーネントの依存関係を決める。LovyanGFXには常に依存し、設定に応じてCMakeでソースの一覧と公開するコンパイル定義を変える。

### PlatformIOでESP-IDFを使う

現行の[PlatformIOの設定](https://github.com/kekyo/boxrig/blob/7e59e513b26fc3cea52194a81878be4bfa9ffb9b/examples/esp_wrover_idf/platformio.ini)では`lib_deps`でLovyanGFXを取得し、`lib_ignore`で二重のビルドを防ぐ。[プロジェクトのCMake定義](https://github.com/kekyo/boxrig/blob/7e59e513b26fc3cea52194a81878be4bfa9ffb9b/examples/esp_wrover_idf/CMakeLists.txt)には`.pio/libdeps/`以下のパスも記載している。

配布物を使う例では[PlatformIOのESP-IDF環境](https://docs.platformio.org/en/latest/frameworks/espidf.html)でソースフォルダーを`main`に指定する。ESP-IDF単独の場合と同じマニフェストを使い、LovyanGFXの取得をComponent Managerに任せる。PlatformIOの`library.json`はArduino用とする。

```ini
[platformio]
src_dir = main

[env:console]
platform = espressif32
framework = espidf
board = esp-wrover-kit
```

調査環境は[PlatformIO Espressif32 7.0.0](https://github.com/platformio/platform-espressif32/blob/v7.0.0/builder/frameworks/espidf.py)とESP-IDF 6.0.0。PlatformIO環境のComponent Managerは2.5.2、ESP-IDF単独の環境では3.0.0だった。両方の実装にGitから取得したコンポーネントの依存先を読む処理がある。配布用リポジトリからLovyanGFXまで取得する一連の動作は、両環境で個別に確認する。

### ESP Component Registryへの登録を見送る理由

IDF Component ManagerはGitを参照できる。一方、[ESP Component Registryへのアップロード条件](https://docs.espressif.com/projects/idf-component-manager/en/latest/reference/manifest_file.html#component-dependencies)では、Gitやローカルディレクトリへの依存を含むコンポーネントは対象外となる。調査時点で[LovyanGFX本体](https://components.espressif.com/components?q=lovyangfx)と[utf8proc](https://components.espressif.com/components?q=utf8proc)の登録は確認できなかった。

1.0.0ではGitタグから配布する。レジストリでの名前検索やバージョン範囲の指定は使えないが、依存先を自動取得できる。将来、LovyanGFXをレジストリから取得できるようになったら、[Espressifの公開手順](https://docs.espressif.com/projects/idf-component-manager/en/latest/publish/tutorial_to_package_and_upload.html)に沿って登録を再検討する。

[espressif/libpng](https://components.espressif.com/components/espressif/libpng)と[espressif/zlib](https://components.espressif.com/components/espressif/zlib)は登録済みで、前者から後者を取得できる。boxrigでは[整数演算による色処理の設定](../../../packaging/embedded/pnglibconf.h)を使い、[画像処理](../../../src/core/graphics_protocol.c)からzlibも直接呼び出す。1.0.0では検証済みのソースと設定をArduinoと共有する。将来、アプリケーション側の依存との重複を解消するために切り替える場合は、復号した画素とメモリー使用量を比較する。

## 実施手順と完了条件

コードを変更する手順では、先に利用者の操作を再現する試験を追加する。変更前の失敗と変更後の成功を確かめ、ビルドして動作を確認できる単位でコミットする。手順1〜6で配布物を仕上げ、手順7では外部に公開せずに自動配布を試す。手順8で初めて公開し、実際の配布先からの導入を確認する。

### 手順1　新しくクローンしたリポジトリで現行の3構成を再現する

[Arduino単独の生成処理](https://github.com/kekyo/boxrig/blob/7e59e513b26fc3cea52194a81878be4bfa9ffb9b/build_package.sh#L73-L79)で初期化するサブモジュールは現在`deps/utf8proc`だけだが、[画像版の生成](https://github.com/kekyo/boxrig/blob/7e59e513b26fc3cea52194a81878be4bfa9ffb9b/packaging/arduino/rules.mk#L43-L48)には`deps/libpng`と`deps/zlib`も必要になる。[スクリプトの試験](../../../tests/check_package_scripts.sh)を見直し、サブモジュールをまだ取得していない状態で`./build_package.sh --target arduino`を試す。

完了条件は、Linux版やWindows版を先に作らずに3構成を生成でき、[展開した配布物だけを使う試験](../../../tests/check_arduino_package.sh)でログ表示、VT応答、PNGの描画を確認できること。統合後との比較用に、各構成で同じボードとツールチェーンを使ったときのフラッシュと静的RAMの使用量を記録する。

### 手順2　1つの配布物でCompactとVTを切り替える

現行のZIPと比較できるよう、まず一時ディレクトリに統合版のZIPを生成する。共通ヘッダーと設定の変換を用意し、Compact用とVT用の実装を選ぶ。PC上の模擬LCDで同じ配布物を使い、設定なしのログ表示と`BOXRIG_VT=1`の端末応答を試す。

完了条件は、320×240画素でCompactが40桁18行、VTが80桁30行になること。VTでは行頭に`A字`を書いてカーソル位置を問い合わせると、1行4桁目と応答する。Compactにはutf8procを組み込まず、両構成とも画像処理を含めない。利用側とライブラリの設定を意図的に食い違わせた例はビルド時に検出する。

### 手順3　画像、スクロールバック、範囲選択を組み合わせる

同じ配布物に画像処理、libpng、zlibを加える。VTでスクロールバックと選択を個別に有効にした場合と、両方を有効にした場合を試す。画像を有効にした場合も同じ操作を確認する。

完了条件は、画像を有効にしたVTでPNGとzlib圧縮したデータを復号し、期待する画素を表示できること。履歴の移動、選択範囲の強調、コピーと解除も確認する。画像を無効にしたVTは画像照会に応答せず、Compactで画像を要求すると理由を示してビルドが失敗する。リンク結果と手順1の測定値を比べ、不要な実装が残っていないか、容量が増えた場合はその理由を記録する。

### 手順4　Arduino IDEとPlatformIOで配布物を試す

[BoxrigWrover](../../../examples/BoxrigWrover/BoxrigWrover.ino)、[BoxrigVT](../../../examples/BoxrigVT/BoxrigVT.ino)、[BoxrigGraphics](../../../examples/BoxrigGraphics/BoxrigGraphics.ino)、[BoxrigScroll](../../../examples/BoxrigScroll/BoxrigScroll.ino)を共通ヘッダーにそろえる。[利用側のビルド試験](../../../tests/check_arduino_consumers.sh)で、スケッチに同梱する設定とPlatformIOの環境別設定を試す。C++だけにフラグを追加する既存の試験では、Cの端末処理との一致を確認できないため、両方に設定を渡す。

完了条件は、開発元の外で同じZIPから4例をビルドでき、ESP32のArduino IDEでもインストール先を編集せずに各例を開いて使えること。設定をCompact、VT、画像対応、Compactの順に変え、作り直した場合と同じ結果になるかを確かめる。キャッシュの影響があれば再現条件と必要な操作を記録する。ESP32-S3とESP8266は[既存の検証範囲](../platforms/lovyangfx.md#検証した環境)に合わせ、Compactのメモリー画面を使う例のビルドを確認する。

### 手順5　ESP-IDFからGit経由で導入する

配布物にCMake定義、マニフェスト、Kconfigを追加する。展開した内容を一時的なローカルGitリポジトリにコミットしてタグを付ける。公開前は利用例のboxrigのGit参照先だけをこのリポジトリに変更する。開発元の相対パスや導入済みのLovyanGFXに依存しない空のプロジェクトで試す。

完了条件は、ESP-IDF単独とPlatformIOの`framework = espidf`の両方で、利用者がboxrigだけを指定すればLovyanGFX 1.3.1まで取得できること。`dependencies.lock`で取得したリビジョンを確認し、同じ指定で再ビルドできることも確かめる。

両環境でCompact、VT、画像対応をビルドし、Arduinoをリンクせずに`<boxrig.h>`から描画できることを確認する。既存の[ESP-WROVER-KIT用プロジェクト](../../../examples/esp_wrover_idf/)でも`lcd`、`uart`、`wifi`、`graphics-wifi`を確認する。依存先を二重に取得せずに済むことを確かめてから、配布物を使う例から`lib_deps`、`lib_ignore`、開発元や`.pio/libdeps/`への参照を外す。

### 手順6　正式な出力を1つに切り替えて公開の準備を終える

単独生成と全対象の生成で同じ統合版を出力する。旧構成別のZIP、専用の公開ヘッダー、不要になった生成処理を廃止する。廃止を確認する一時試験は変更前に失敗を確認し、変更後に成功した時点でいったんコミットする。その後に一時試験を取り除き、1つの配布物から各機能を使う試験を残す。

[利用手順](../platforms/lovyangfx.md)、[ビルド手順](../building.md)、[README](../../../README_ja.md)を日本語から更新し、英語版にも反映する。標準の導入方法と手動でZIPを使う方法を区別する。ボードごとの設定方法、検証した範囲、依存関係の取得方法も記載する。

[Arduinoの公開インデックス](https://downloads.arduino.cc/libraries/library_index.json.gz)と[PlatformIOの検索結果](https://registry.platformio.org/search?q=boxrig)を調べた時点では、現行の3名称に一致する登録はなかった。LovyanGFX 1.3.1は[Arduino](https://docs.arduino.cc/libraries/lovyangfx/)と[PlatformIO](https://registry.platformio.org/libraries/lovyan03/LovyanGFX)の両方で確認した。公開直前に名前の重複と依存先を再確認する。

[Arduinoの仕様](https://docs.arduino.cc/arduino-cli/library-specification/)に合わせて、現在は氏名だけを記載している`maintainer`に追加する公開用メールアドレスを確認する。現行の`architectures=*`と`"platforms": "*"`を維持するかは、対応を表明する範囲と実機・ビルドで確認した範囲を照らして決める。

展開したライブラリのルートで[Arduino Lint](https://arduino.github.io/arduino-lint/latest/commands/arduino-lint/)の`arduino-lint --library-manager submit`を実行する。[登録要件](https://github.com/arduino/library-registry/blob/main/FAQ.md)に従い、名前の重複は大文字と小文字を区別せずに調べる。シンボリックリンク、`.exe`、`.development`を含めない。[pio pkg pack](https://docs.platformio.org/en/latest/core/userguide/pkg/cmd_pack.html)でZIPから再梱包し、`extras/`の実装や各ライセンスを含むことを確認する。再梱包した内容でも画像対応の例をビルドする。

[現在の配布物の試験](../../../tests/check_arduino_package.sh)は実行のたびにZIPを生成する。CIで検査したファイルをそのまま公開するため、各試験で生成済みのZIPを指定できるようにする。パッケージの生成や試験だけでは外部に公開しない。

完了条件は、各形式の名前とバージョンが一致し、登録を妨げるエラーがなく、手順2〜5の動作を正式な配布物で再現できること。[既存のMakefileの試験定義](../../../tests/packages.mk#L317-L324)では`make test-arduino-consumers`は全体試験に含まれない。`make test-arduino-package`、`make test-arduino-consumers`、`make test`の結果を記録する。警告や失敗は原因を調べて対処する。

### 手順7　GitHub Actionsでタグから配布する仕組みを作る

開発元の[CodeQL](../../../.github/workflows/codeql.yml)と[Cppcheck](../../../.github/workflows/cppcheck.yml)はコードの検査を行う。配布には別のワークフローを用意する。まずタグの判定を試し、次に12点の生成と検査を確認する。最後に公開処理を組み込み、実際の公開先に書き込まずに再実行まで試す。

#### 開発元のタグと`main`の履歴を照合する

開発元の既存タグは`0.20.0`のように数字3組をピリオドで区切っている。[GitHub Actionsのタグ指定](https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax#onpushbranchestagsbranches-ignoretags-ignore)で`on.push.tags`を使い、`kekyo/boxrig`でこの形式のタグを新規作成したときだけ配布する。[pushイベント](https://docs.github.com/en/webhooks/webhook-events-and-payloads#push)の`created`が真で、`deleted`と`forced`がともに偽であることを確認する。

タグのpushだけでは、どのブランチにそのコミットが含まれるかは分からない。[actions/checkout](https://github.com/actions/checkout#fetch-all-history-for-all-tags-and-branches)に`fetch-depth: 0`を指定して全履歴を取得する。軽量タグでも注釈付きタグでも[`^{commit}`](https://git-scm.com/docs/gitrevisions)でコミットを特定し、イベントの対象と一致することを確認する。

ここでいう「`main`上」とは、判定時の`origin/main`から履歴をたどって到達できることを指す。[`git merge-base --is-ancestor "$commit" refs/remotes/origin/main`](https://git-scm.com/docs/git-merge-base)が0を返せばそのコミットをビルドし、1なら配布を見送る。履歴を取得できないなど、判定できない場合はエラーにする。`main`が先に進んでいてもタグが指す版を使う。

#### 同じコミットから12点を生成して検査する

タグの判定とビルドは`contents: read`で実行する。既存のワークフローと同様に、使用するアクションをコミットIDで固定し、チェックアウトに`persist-credentials: false`を指定する。各ジョブで同じコミットを取得し、[`screw-up format`](https://github.com/kekyo/screw-up#format-command)の結果がタグ名と一致することを確認する。

Linux版は[`./build_package.sh --list-targets`](../../../packaging/common.sh)の各行を1ジョブに割り当てる。[ビルド手順](../building.md#配布用パッケージを生成する)に沿ってPodmanを用意し、異なるCPU向けにはQEMUとbinfmtも準備する。[prereq.sh](../../../prereq.sh)と`./build_package.sh --target linux`に同じ`--distro`、`--release`、`--arch`を渡す。各ジョブで[アーカイブを展開したSDKの利用試験](../../../tests/shared/check_release_archive.sh)まで実行する。

Windows版はMinGW-w64を用意し、`./build_package.sh --target win32`で2点をまとめて生成する。[現在のSDK試験](../../../tests/check_packages.sh)から生成済みのWindows版ZIPを検査する部分を分け、両方のSDKを展開して利用側のプログラムをビルドする。

統合版は`./build_package.sh --target arduino`で生成する。ZIP名、`library.properties`、`library.json`、`idf_component.yml`の版を照合し、手順5のGit経由の導入試験と手順6の配布物の検査に同じZIPを使う。

検査に合格したファイルは、元のコミットID、版、各ファイルのSHA-256とともに[Actionsの成果物](https://docs.github.com/en/actions/tutorials/store-and-share-data)として保存する。全ジョブの成功後、添付予定の12点が過不足なくそろったことをファイル名で確認する。`artifacts/`に残っていても、`--target native`で作ったホスト用SDK、旧構成のZIP、検査用のファイルは添付しない。

#### 開発元にリリースの下書きを作る

公開は、開発元の下書き作成、配布先のタグ作成、開発元の下書き公開の順に進める。版ごとの処理が重ならないよう、[ワークフローの実行順](https://docs.github.com/en/actions/how-tos/write-workflows/choose-when-workflows-run/control-workflow-concurrency)を共通のグループで管理し、`queue: max`で先行する版の完了を待つ。公開処理では開発元のタグが指すコミットと各ファイルのSHA-256を再確認し、再ビルドしない。

開発元の[リリースを操作するジョブ](https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax#permissions)にだけ、`GITHUB_TOKEN`の`contents: write`を与える。GitHub CLIの操作先はすべて`--repo kekyo/boxrig`で明示する。[`gh release create`](https://cli.github.com/manual/gh_release_create)に`--verify-tag --draft`を指定し、既存のタグに下書きを作る。検査済みの12点を添付し、[添付ファイルの一覧](https://docs.github.com/en/rest/releases/assets)で名前、アップロードの完了、SHA-256を確認できたら配布先の更新に進む。

#### 配布リポジトリにソースと同名タグを反映する

[`GITHUB_TOKEN`](https://docs.github.com/en/actions/concepts/security/github_token)で書き込めるのはワークフローを置いたリポジトリに限られる。`kekyo/boxrig-artifacts`だけにGitHub Appをインストールし、配布ジョブで[書き込み用の短期トークン](https://github.com/actions/create-github-app-token)を発行する。権限は配布先の内容の読み書きに絞る。

[GitHub Actionsの環境](https://docs.github.com/en/actions/how-tos/deploy/configure-and-manage-deployments/manage-environments)に秘密鍵を保存し、バージョンタグからの配布ジョブだけに渡す。開発元では[タグのルール](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/available-rules-for-rulesets)で作成者を制限し、公開用タグの移動や削除を防ぐ。

統合版ZIPの`boxrig/`の中身だけを配布先のルートに置き、前の版にしかないファイルを取り除く。配布先の`main`に履歴を残し、コミットメッセージには開発元のタグ名とコミットIDを記録する。配布用コミットに同名のタグを付け、[`git push --atomic`](https://git-scm.com/docs/git-push)で配布先の`main`とタグを一度に更新する。一方でも拒否されたら両方とも更新しない。

#### 開発元の下書きを公開し、失敗した場合は続きから実行する

配布先のタグから取り出したファイル一式が統合版ZIPの`boxrig/`の中身と一致したら、開発元で[`gh release edit`](https://cli.github.com/manual/gh_release_edit)の`--draft=false`を使って正式版を公開する。Gitのpushと[GitHub Releasesの公開](https://cli.github.com/manual/gh_release_create)は別の操作で、片方だけ成功する場合がある。公開済みのタグは動かさず、失敗したジョブから再開する。

再実行には初回の検査を通ったファイルを使う。再ビルドすると圧縮時の日時などが変わり、同じソースでもSHA-256が変わることがある。まず同じ版の[下書きと公開済みリリース](https://docs.github.com/en/rest/releases/releases)を調べる。下書きには[不足分だけを添付](https://cli.github.com/manual/gh_release_upload)し、同名のファイルはSHA-256が一致すれば再利用する。

[アップロード中に通信が失敗した場合](https://docs.github.com/en/rest/releases/assets#upload-a-release-asset)、状態が`starter`の空ファイルが残ることがある。対象の下書きに限り、添付予定の名前でこの状態のまま0バイトのファイルだけを削除して再送する。公開済みのファイルは削除しない。

配布先に同名タグがあれば、記録した開発元のコミットIDと配布内容を照合する。両方とも一致すれば配布先の更新を省く。既に公開済みで全件一致する場合は、何も変更せず成功とする。内容が異なる場合は上書きせずに停止する。

#### 公開前の試験と完了条件

開発元と配布先を模した一時Gitリポジトリを用意する。リリース操作はテスト用の応答に切り替え、下書き、添付一覧、公開状態の変化を記録する。実際の秘密鍵や書き込み権限は使わない。

| 試す操作や状態 | 期待する結果 |
| --- | --- |
| `main`の先端に軽量タグを付ける。別の試験では、`main`が先に進んだ状態で注釈付きタグを処理する | どちらもタグが指すコミットから12点を生成する。配布先の同名タグで統合版を取得できてから開発元のリリースが公開される |
| 空の配布先に初版を公開し、次の版でファイルを1つ廃止する | 各タグから当時の統合版を復元できる。新版に廃止したファイルやSDKは含まれない |
| 通常のpush、PR、未マージのコミットへのタグ付け、`v1.0.0`、`1.0.0-rc.1`、タグの移動や削除 | 公開ジョブは起動せず、どちらの公開先も変わらない |
| 版の不一致、ビルドや検査の失敗、添付予定のファイルの欠落や重複、ジョブ間でのSHA-256の不一致 | 下書きの作成前に失敗し、配布先も変わらない |
| 添付途中で失敗し、下書きに`starter`の空ファイルが残る | 配布先は変わらない。再実行では未完了分だけを送信し、検査済みの12点がそろう |
| 配布先での認証失敗、タグだけの更新拒否 | リリースは下書きのままで、配布先の`main`とタグは変わらない。再実行で配布先の更新から再開できる |
| 配布先の更新後にリリース公開だけ失敗する | 再実行で配布コミットやタグを増やさず、同じ下書きを公開できる |
| 公開済みの版を再実行する。別の試験では同名タグや添付ファイルの中身を変えておく | 一致すれば変更なしで成功し、不一致なら上書きせずに失敗する。過去の版の再実行で配布先の`main`を戻さない |

完了条件は、上記の試験に合格し、実際に生成した12点を使って手順5の導入試験と各SDKの利用試験を再現できること。CIの実行記録から、開発元のタグ、コミットID、各添付ファイルのSHA-256、配布先のコミットIDを照合できるようにする。

### 手順8　初回公開と導入確認

#### GitHubとESP-IDF

[配布ワークフロー](../../../.github/workflows/release.yml)を初めて実行する前に、次の設定を行う。

1. 公開リポジトリ`kekyo/boxrig-artifacts`を空の状態で用意する。配布用のGitHub Appに`Contents`の読み書きを許可し、このリポジトリだけにインストールする。
2. 開発元の`kekyo/boxrig`でActionsの環境`boxrig-artifacts`を作成する。環境変数`BOXRIG_ARTIFACTS_APP_CLIENT_ID`にAppのクライアントIDを、環境のシークレット`BOXRIG_ARTIFACTS_APP_PRIVATE_KEY`に秘密鍵の全文を設定する。
3. 環境へのデプロイをバージョンタグに限り、開発元のタグの作成者、変更と削除を手順7のルールで制限する。配布先ではAppから`main`とタグへの書き込みを許可する。

リリース対象のコミットが開発元の`main`に入った後、そのコミットに`1.0.0`タグを付けて開発元にpushする。配布先のタグはCIが作成する。公開途中で失敗した場合は、原因を解消してからActionsの「Re-run failed jobs」で失敗したジョブから再開する。成功済みのビルドで作ったファイルを再利用するため、タグの付け直しや全ジョブの再実行は避ける。

[開発元のGitHub Releases](https://github.com/kekyo/boxrig/releases)で`1.0.0`が正式版として公開され、従来と同じ形式の11点と`boxrig-1.0.0-arduino.zip`がそろっていることを確認する。公開された12点を取得してCIの記録とSHA-256を照合する。統合版ZIPを使ってArduino IDEから手動で導入する例も試す。

配布先の`1.0.0`タグと公開したZIPを比較し、ルートの`library.properties`と`idf_component.yml`を含む全ファイルの一致を確認する。ESP-IDFの2環境でローカルの参照先を`https://github.com/kekyo/boxrig-artifacts.git`に戻し、手順5を再現する。

#### Arduino Library Manager

配布先に`1.0.0`タグができたら、[arduino/library-registryの登録手順](https://github.com/arduino/library-registry#adding-a-library-to-library-manager)に従い、同リポジトリをforkする。`repositories.txt`に`https://github.com/kekyo/boxrig-artifacts`の1行を追加してPRを提出し、Botの指摘に対応する。マージ後はIDEで検索して依存先と一緒に導入する。[Arduino CLI](https://docs.arduino.cc/arduino-cli/commands-reference/arduino-cli_lib_install)からも`arduino-cli lib install boxrig@1.0.0`を試す。

#### PlatformIO Registry

公開用アカウントで[pio account login](https://docs.platformio.org/en/latest/core/userguide/account/cmd_login.html)を実行する。[PlatformIOでは一度公開した名前と版を削除後も再利用できない](https://docs.platformio.org/en/latest/core/userguide/pkg/cmd_publish.html)。公開コマンドを試験には使わない。GitHub Releasesから取得して照合した統合版ZIPを`artifacts/`に置く。所有者と版を確認し、`pio pkg publish artifacts/boxrig-1.0.0-arduino.zip`で公開する。コマンド中の1.0.0は今回の例で、公開処理でも生成時の版を使う。

公開後はローカルZIPの指定を外し、公開した所有者名と版を`lib_deps`に指定する。空のプロジェクトでLovyanGFXも取得してビルドできることを確かめる。

#### 公開の完了条件

開発元にタグを1回pushすれば、`kekyo/boxrig`のGitHub Releasesに12点がそろい、`kekyo/boxrig-artifacts`の同名タグから統合版ZIPと同じソースを取得できること。さらに、4つの利用環境で開発元をチェックアウトせずに、公開した版から3構成を選べることを公開の完了条件とする。

Arduinoへの初回登録は[公式の案内](https://github.com/arduino/library-registry#adding-a-library-to-library-manager)でPRのマージから反映まで最大1日が目安となる。申請中、登録済み、導入確認済みのどこまで進んだかを区別して記録する。

## 次回以降のリリース

Arduinoへの登録後は、開発元のActionsのリポジトリ変数`BOXRIG_ARDUINO_REGISTERED`を`true`に設定する。これでArduino Lintが`--library-manager submit`から`--library-manager update`に切り替わる。以後も開発元の`main`に含まれるコミットに新しいバージョンタグを付けてpushし、手順7のCIで配布する。[Arduinoのインデックス更新](https://github.com/arduino/library-registry/blob/main/FAQ.md)は毎時タグを確認するため、更新のたびに登録PRを出す必要はない。

PlatformIOでは版ごとにZIPを公開する。ESP-IDFの利用例ではGitタグの指定を更新し、依存関係の解決結果とビルドを確かめる。検証したバージョン、使用量の比較、未確認の環境はこの計画に追記する。

## 公開前の検証結果

### 統合前後の使用量

PlatformIO Core 6.2.0、Arduino ESP32 2.0.17、LovyanGFX 1.3.1でESP-WROVER-KIT向けに同じスケッチをビルドした。旧版では構成ごとのZIP、統合版では1つのZIPから機能を選んだ。フラッシュと静的RAMの使用量はどの例も変わらなかった。数値の単位はバイト。

| スケッチ | フラッシュ（旧版） | フラッシュ（統合版） | 静的RAM（旧版） | 静的RAM（統合版） |
| --- | ---: | ---: | ---: | ---: |
| `BoxrigWrover` | 361,521 | 361,521 | 23,416 | 23,416 |
| `BoxrigVT` | 709,289 | 709,289 | 23,496 | 23,496 |
| `BoxrigGraphics` | 810,317 | 810,317 | 23,504 | 23,504 |

試験用タグから生成した統合版ZIPは1,130,123バイトだった。`make test-arduino-package`では、各構成の画面サイズ、VT応答、PNGとzlibの復号結果、スクロールバックと選択を確認した。利用者とライブラリの設定が異なるとビルドに失敗することも確認した。

### 組み込み環境での導入

`make test-arduino-consumers`で4つのスケッチをArduino CLI 1.6.0とPlatformIOでビルドした。Arduino CLIではEspressifのESP32ボードパッケージ3.3.7を使い、ZIPをインストールした環境でも`BoxrigGraphics`をビルドできた。同じスケッチで`build_opt.h`を変更し、Compact、VT、画像対応、Compactの順で切り替えても前の設定は残らなかった。メモリー上の描画例はArduino CLIでESP32-S3向け、PlatformIOでESP8266向けにビルドした。

Arduino Lint 1.3.0の登録前の検査はエラー、警告ともに0件だった。PlatformIOでは`pio pkg pack`で再梱包したファイルからも画像対応版をビルドできた。`architectures=*`と`platforms: "*"`は従来どおりとし、公開用の連絡先には開発元のコミットで使われている`k@kekyo.net`を設定した。

ESP-IDF 6.0の公式コンテナとPlatformIOのESP-IDF環境で、同じZIPを展開した一時Gitリポジトリから3構成をビルドした。アプリケーションが指定した依存先はboxrigだけで、LovyanGFX 1.3.1も取得できた。再ビルド後も`dependencies.lock`は変わらなかった。既存の`lcd`、`uart`、`wifi`、`graphics-wifi`の4構成もビルドできた。

### 配布処理

隔離したクローンで`7732efb`に試験用の注釈付きタグを付け、Linux版9点、Windows版2点、統合版ZIP1点を生成した。Linux版は9点とも展開先を移してSDKの利用試験に合格した。Windows版は単独ビルドの前に`npm ci --prefix tools/codegen`が必要だったため、CIにこの準備を加えた。`make test-packages`でWindowsの両構成の利用側プログラムをコンパイルし、Wineで実行できた。既存の20リリースと照合したところ、従来の11点は版番号を除いてファイル名がすべて一致した。

`make test-release`では、Gitの一時リポジトリとGitHub CLIのテスト用応答を使い、タグの判定、添付ファイルの照合、送信失敗後の再開、配布先でのタグ拒否と公開済みの版の再実行を確認した。ワークフローはGitHubの`@actions/workflow-parser` 0.3.62で検査した。actionlint 1.7.12が未対応の`queue: max`は、GitHubのパーサーと[公式の設定例](https://docs.github.com/en/actions/how-tos/write-workflows/choose-when-workflows-run/control-workflow-concurrency)で確認した。

実際に生成した12点を使って、下書き作成から公開までをローカルでもう一度試した。各ファイルのSHA-256を照合し、配布先のタグから取り出した全ファイルとZIPの`boxrig/`以下が一致することを確認した。同じ版を再実行しても、リリースへの書き込みや配布コミットの追加はなかった。

[GitHub CLI 2.103.3の公開処理](https://github.com/cli/cli/blob/v2.103.3/pkg/cmd/release/edit/edit.go#L115-L124)では、`gh release edit`の`--verify-tag`は`--tag`の指定があるときにタグを照合する。公開時には両方のオプションを渡す。公開直前にタグが削除された場合も試し、下書きのまま停止することを確認した。

### 全体テスト

`make test`で実行したWin32の点滅試験は、Wine上で[絵文字に重なるカーソルの濃さ](../../../tests/blink_renderer_fixture.c#L625)が判定条件を満たさなかった。変更前の`7e59e51`でも同じ画素の測定値は456で、合格条件の400未満に達しなかった。そこで[既存のWindows実機試験](../../../tests/p2/win32/src/win32-cursor-fixture.test.ts)を使い、Windows 11でamd64とi686の点滅、アニメーションを実行した。4件とも成功した。

点滅試験の残りの項目は最初の実行で成功していたため、`make -j1 -k -o test-native-blink test`でほかの試験を実行し、終了コード0を確認した。ログの`SKIP`は33件で、Wine上のConPTYやDirect3D 11、GPUを使った画面の記録、OpenGL ES、別途指定する新しいGTKの試験が該当する。公開直前にタグが消える場合の検査を加えた後、`make test-release`と12点を使ったローカルの公開試験も再実行し、両方とも成功した。

ESP32やESP8266への書き込み、Arduino IDEの画面操作、GitHub Actionsでの本番公開と公開先からの導入、各レジストリへの登録は今回の試験に含めていない。
