# Plan 42　boxrig 1.0.0のArduino・ESP-IDF向けソース配布を一本化する

## 目的と配布先

利用者が同じboxrigの配布物を使い、プロジェクトごとに端末の機能を選べるようにする。小型のログ表示にはCompact、双方向のUnicode端末にはVTを使う。VTに画像を重ねる場合はKitty graphicsを有効にする。どの構成も公開ヘッダーは`<boxrig.h>`とし、使わない機能はマイコンのプログラムから省く。

開発は引き続き[kekyo/boxrig](https://github.com/kekyo/boxrig)で行う。Arduino IDE向けの公開先には[kekyo/boxrig-arduino](https://github.com/kekyo/boxrig-arduino/)を使う。2026年12月16日時点で配布リポジトリは未作成。ESP-IDFでも同じリポジトリのタグを参照する案を採る。

以下は開発元の`7e59e51`と、手元の1.0.0用ZIPを調べた結果に基づく計画である。統合版のビルド、Git経由の依存関係の取得、各サービスへの公開はこれから行う。設定名と利用例は実装前の案として記す。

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

[Arduino用の生成規則](../../../packaging/arduino/rules.mk)でソースとフォントを選び、[設定の生成処理](../../../tools/codegen/src/generate-config.ts)で各機能の値を配布時に固定している。異なる値を指定すると、配布した`boxrig/config.h`でコンパイルエラーになる。[画像対応版の設定](../../../packaging/arduino/graphics_options.h)でも画像の合成を常に有効にしている。現在の配布物では利用者がコンパイラにマクロを渡すだけで構成を切り替えることはできない。

[現在の利用手順](../platforms/lovyangfx.md)では、Arduino IDEから選んだZIPを読み込む。PlatformIOでは同じZIPを`file://boxrig.zip`で参照する。各ZIPに[library.properties](../../../packaging/arduino/library.properties.in)と[library.json](../../../packaging/arduino/library.json.in)があり、どちらも描画ライブラリのLovyanGFX 1.3.1以上に依存している。

当初は3構成のまま公開する案も検討した。[Arduino Library Manager](https://github.com/arduino/library-registry/blob/main/FAQ.md)は、登録したリポジトリのタグごとにルートの`library.properties`を読む。GitHub Releasesに添付したZIPを指定する仕組みはなく、Gitサブモジュールの中身も配布されない。開発元のルートには`library.properties`がなく、依存コードの一部はサブモジュールである。

3つを別名で登録すれば、Arduino用に`boxrig-arduino`、`boxrig-arduino-vt`、`boxrig-arduino-graphics`の各リポジトリが必要になる。PlatformIOにも3件を公開することになる。構成を選ぶ時点を利用者のビルド時に移せば、機能を追加しても配布先とライブラリ名を増やさずに済む。ダウンロード量はCompact単体より増えるため、ZIPの容量とマイコンのフラッシュ・RAM使用量を分けて測る。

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

[utf8procの既存の取り込み方](../../../packaging/arduino/utf8proc.c)を応用する。構成によって使い分ける実装を`src/`の外に置き、共通設定を読んでから対応する実装を1つだけ取り込む短いソースを生成する。既存の生成処理に合わせて`funcity`を使い、外部ライブラリのソースは変更しない。ESP-IDFではCMakeから必要な実装を直接選べる。同じ実装を2度コンパイルしないようにする。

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

現行の[ESP-IDF用コンポーネント](../../../packaging/espidf/boxrig/CMakeLists.txt)は既にArduinoなしで動作する。[公開ヘッダー](../../../src/lovyangfx/boxrig.h)では`Arduino.h`と`Print`の継承をArduino環境に限っている。[LCDの動作例](../../../examples/esp_wrover_idf/main/main.cpp)でも、Arduinoが有効ならビルドを中止する。描画先にはどの環境でも利用者が初期化したLovyanGFXの画面を渡す。

現在はCMakeから3階層上にある開発元のソースを参照する。利用者は`EXTRA_COMPONENT_DIRS`でboxrigとLovyanGFXの場所を指定し、`project.cmake`の読み込み前に機能を選ぶ。統合版では配布物の中でソースの参照を完結させる。

[IDF Component Manager](https://docs.espressif.com/projects/esp-idf/en/v6.0/esp32/api-guides/tools/idf-component-manager.html)は、各コンポーネントの`idf_component.yml`を読み、依存先を再帰的に取得する。利用者がアプリケーションの`main/idf_component.yml`に書く依存先はboxrigだけとする。

```yaml
dependencies:
  boxrig:
    git: https://github.com/kekyo/boxrig-arduino.git
    version: "1.0.0"
```

配布リポジトリ直下の`idf_component.yml`には、次の依存関係を記載する。公開ヘッダーからLovyanGFXの型を参照するため、[`require: public`](https://docs.espressif.com/projects/idf-component-manager/en/latest/reference/manifest_file.html#component-dependencies)で呼び出し側にもヘッダーを公開する。

```yaml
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

現行の[PlatformIOの設定](../../../examples/esp_wrover_idf/platformio.ini)では`lib_deps`でLovyanGFXを取得し、`lib_ignore`で二重のビルドを防ぐ。[プロジェクトのCMake定義](../../../examples/esp_wrover_idf/CMakeLists.txt)には`.pio/libdeps/`以下のパスも記載している。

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

コードを変更する手順では、先に利用者の操作を再現する試験を追加する。変更前の失敗と変更後の成功を確かめ、ビルドして動作を確認できる単位でコミットする。手順1〜6は公開前に完了できる。手順7で外部に公開し、実際の配布先からの導入を確認する。

### 手順1　新しくクローンしたリポジトリで現行の3構成を再現する

[Arduino単独の生成処理](../../../build_package.sh#L73-L79)で初期化するサブモジュールは現在`deps/utf8proc`だけだが、[画像版の生成](../../../packaging/arduino/rules.mk#L43-L48)には`deps/libpng`と`deps/zlib`も必要になる。[スクリプトの試験](../../../tests/check_package_scripts.sh)を見直し、サブモジュールをまだ取得していない状態で`./build_package.sh --target arduino`を試す。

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

公開用のスクリプトはパッケージの生成と切り離す。公開先に反映する内容を手順5の一時リポジトリで確認し、生成や試験の実行だけでは外部に公開しない。

完了条件は、各形式の名前とバージョンが一致し、登録を妨げるエラーがなく、手順2〜5の動作を正式な配布物で再現できること。[既存のMakefileの試験定義](../../../tests/packages.mk#L317-L324)では`make test-arduino-consumers`は全体試験に含まれない。`make test-arduino-package`、`make test-arduino-consumers`、`make test`の結果を記録する。警告や失敗は原因を調べて対処する。

### 手順7　初回公開と導入確認

#### GitHubとESP-IDF

初回リリースまでに公開リポジトリ`kekyo/boxrig-arduino`を作成する。手順6を終えたZIP内の`boxrig/`の中身をコミットし、リリース時に`1.0.0`タグをpushする。開発元のGitHub Releasesにも同じZIPを添付する。ESP-IDFの2環境でローカルの参照先を公開URLに戻し、手順5を再現する。

#### Arduino Library Manager

[arduino/library-registryの登録手順](https://github.com/arduino/library-registry#adding-a-library-to-library-manager)に従い、同リポジトリをforkする。`repositories.txt`に`https://github.com/kekyo/boxrig-arduino`の1行を追加してPRを提出し、Botの指摘に対応する。マージ後はIDEで検索して依存先と一緒に導入する。[Arduino CLI](https://docs.arduino.cc/arduino-cli/commands-reference/arduino-cli_lib_install)からも`arduino-cli lib install boxrig@1.0.0`を試す。

#### PlatformIO Registry

公開用アカウントで[pio account login](https://docs.platformio.org/en/latest/core/userguide/account/cmd_login.html)を実行する。[PlatformIOでは一度公開した名前と版を削除後も再利用できない](https://docs.platformio.org/en/latest/core/userguide/pkg/cmd_publish.html)。公開コマンドを試験には使わない。所有者と版を照合し、`pio pkg publish artifacts/boxrig-1.0.0-arduino.zip`で公開する。コマンド中の1.0.0は今回の例で、公開処理でも生成時の版を使う。

公開後はローカルZIPの指定を外し、公開した所有者名と版を`lib_deps`に指定する。空のプロジェクトでLovyanGFXも取得してビルドできることを確かめる。

#### 公開の完了条件

公開の完了条件は、4つの利用環境で開発元のチェックアウトを必要とせず、公開した版から3構成を選べること。Arduinoへの初回登録は[公式の案内](https://github.com/arduino/library-registry#adding-a-library-to-library-manager)でPRのマージから反映まで最大1日が目安となる。申請中、登録済み、導入確認済みのどこまで進んだかを区別して記録する。

## 次回以降のリリース

ライブラリ名は維持し、新しいバージョンで配布物を再生成する。手順6のArduino Lintは`--library-manager update`に切り替える。配布リポジトリに新しい内容をコミットし、対応するタグをpushする。[Arduinoのインデックス更新](https://github.com/arduino/library-registry/blob/main/FAQ.md)は毎時タグを確認するため、更新のたびに登録PRを出す必要はない。

PlatformIOでは版ごとにZIPを公開する。ESP-IDFの利用例ではGitタグの指定を更新し、依存関係の解決結果とビルドを確かめる。検証したバージョン、使用量の比較、未確認の環境はこの計画に追記する。
