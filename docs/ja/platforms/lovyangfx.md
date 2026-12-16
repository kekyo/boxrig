# LovyanGFXの画面にboxrigの端末を表示する

boxrig UIは、アプリケーションが初期化した[LovyanGFX](https://github.com/lovyan03/LovyanGFX/tree/1.3.1)の画面に端末を表示します。ArduinoとESP-IDFで同じ描画APIを使えます。ログの表示にはCompact版、アプリケーションと双方向に通信する端末にはVT版を選んでください。

| 用途 | Compact版 | VT版 |
| --- | --- | --- |
| 表示 | 印字可能なASCII、16色 | UTF-8、256色とRGB指定、文字装飾、代替画面 |
| 標準の1セル | 8×13画素 | 4×8画素。初期化時に変更可能 |
| 320×240画素の場合 | 40桁×18行。下端6画素は表示領域外 | 80桁×30行 |
| 入出力 | ログの書き込み、カーソル制御、消去 | 端末応答、キー、貼り付け、フォーカス、マウス |
| Arduino用の設定 | 既定値 | `BOXRIG_VT=1` |
| スケッチ例 | `BoxrigWrover` | `BoxrigVT`、[`BoxrigScroll`](#シリアルモニターから操作を試す)、`BoxrigGraphics` |

どの構成でも`#include <boxrig.h>`を使います。スケッチと一緒にソースをコンパイルするので、同じライブラリを使いながらプロジェクトごとに機能を選べます。[Kitty graphics](#vt版で画像を表示する)を使う場合はVTと画像処理を両方有効にしてください。

Compact版はASCII以外の符号位置を1つずつ`?`で表示します。VT版は結合文字や全角文字の幅を解釈します。内蔵フォントにあるのはASCII、罫線、ブロック、点字パターンです。必要な字形はアプリケーションから追加できます。

## 画面を用意する

描画先には`lgfx::LGFXBase`を使えるデバイスか、作成済みのメモリー画面（`LGFX_Sprite`）を渡します。配線、パネル、通信速度、回転、バックライトは[LovyanGFXの設定例](https://github.com/lovyan03/LovyanGFX/blob/1.3.1/examples/HowToUse/2_user_setting/2_user_setting.ino)に従って設定してください。画面の初期化と寿命はアプリケーションが管理します。

サンプルの`WroverKit.h`は、実機試験に使ったESP-WROVER-KIT専用です。この基板は[生産を終了](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/eol/eol-boards.html)しています。boxrigで特定の機種の購入を勧めていません。手元の機種では、画面の初期化処理を置き換えてください。

検証機ではLCDのデータとコマンドの切り替えに使うGPIO21を[microSDの検出端子と共用](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp-wrover-kit/user_guide.html)します。カードを抜いてから起動してください。起動時にGPIO21がLOWならサンプルは初期化を止めます。

## Arduino IDEでサンプルを動かす

1. ボードマネージャーで対象ボードの開発環境を用意します。
2. ライブラリマネージャーに登録後は`boxrig`を検索し、依存するLovyanGFXと一緒にインストールします。手動で導入する場合はLovyanGFX 1.3.1以降を用意し、[boxrigのリリース](https://github.com/kekyo/boxrig/releases)から`boxrig-<version>-arduino.zip`を取得して「スケッチ」→「ライブラリをインクルード」→「.ZIP形式のライブラリをインストール」で選びます。
3. 「ファイル」→「スケッチ例」から`BoxrigWrover`、`BoxrigVT`、`BoxrigGraphics`のいずれかを開き、画面の設定を確認して書き込みます。
4. `BoxrigGraphics`は起動すると風景とアニメーションを表示します。ほかの2例ではシリアルモニターを115,200 bps、行末をCRとLFに設定し、`Hello boxrig`を送ります。LCDのカーソル位置に文字が現れます。`BoxrigVT`の起動画面には字形を追加した`é`と`字`も表示されます。

ESP32では、スケッチと同じフォルダーの`build_opt.h`にコンパイラーの引数を書きます。Compactは設定不要です。VTだけなら1行目を、画像も表示する場合は両方の行を使います。各スケッチ例には必要な設定を同梱しています。

```text
-DBOXRIG_VT=1
-DBOXRIG_KITTY_GRAPHICS=1
```

[Arduinoではスケッチとライブラリを個別にコンパイルする](https://docs.arduino.cc/arduino-cli/sketch-build-process/)ため、`.ino`だけに書いた`#define`はライブラリに伝わりません。`build_opt.h`をCとC++の両方に適用するのは[Espressifのボード環境](https://github.com/espressif/arduino-esp32/blob/3.3.7/platform.txt)の機能です。ほかの環境では、以下のPlatformIOの設定などでプロジェクト全体に同じ値を渡してください。

## PlatformIOで使う

Arduino環境では[`lib_deps`](https://docs.platformio.org/en/latest/projectconf/sections/env/options/library/lib_deps.html)でライブラリを、`build_flags`で機能を選びます。以下はPlatformIO Registryへの公開後に画像対応のVTを使う例です。`board`は対象ボードに合わせて変更してください。PlatformIOがLovyanGFXも取得します。

```ini
[env:console]
platform = espressif32
framework = arduino
board = esp-wrover-kit
monitor_speed = 115200
lib_deps = kekyo/boxrig@^1.0.0
build_flags =
    -DBOXRIG_VT=1
    -DBOXRIG_KITTY_GRAPHICS=1
```

ZIPを使う場合はプロジェクト直下に`boxrig.zip`として保存し、`lib_deps = file://boxrig.zip`に変更します。Compactでは`build_flags`を省き、画像を使わないVTでは`-DBOXRIG_VT=1`だけを指定します。スケッチ例を使うときは`.ino`とヘッダーを`src/`にコピーし、`pio run -e console -t upload`を実行してください。

## ESP-IDFから使う

Arduinoは不要です。アプリケーションの`main/idf_component.yml`に、使いたい版のタグを指定します。[IDF Component Manager](https://docs.espressif.com/projects/idf-component-manager/en/latest/reference/manifest_file.html#component-dependencies)がboxrigとLovyanGFX 1.3.1を取得し、解決したコミットを`dependencies.lock`に記録します。

```yaml
dependencies:
  boxrig:
    git: https://github.com/kekyo/boxrig-artifacts.git
    version: "1.0.0"
```

新たにマニフェストを追加した場合は`idf.py reconfigure`を実行します。既定はCompactです。`idf.py menuconfig`の「Component config」→「boxrig」でVTや画像を選び、`idf.py build`を実行してください。初回ビルド前に[`sdkconfig.defaults`](https://docs.espressif.com/projects/esp-idf/en/stable/esp32/api-guides/build-system.html#custom-sdkconfig-defaults)で指定することもできます。

```ini
CONFIG_BOXRIG_VT=y
CONFIG_BOXRIG_KITTY_GRAPHICS=y
```

PlatformIOのESP-IDF環境では`[platformio]`で`src_dir = main`を指定し、対象の環境で`framework = espidf`を選びます。同じマニフェストと設定ファイルを使えます。`lib_deps`にLovyanGFXを追加する必要はありません。

リポジトリ直下で次のコマンドを実行すると、検証機用の[PlatformIOプロジェクト](https://docs.platformio.org/en/latest/frameworks/espidf.html)をビルドできます。書き込み時は実行したい環境を1つ選んで`-t upload`を付けてください。

```sh
pio run -d examples/esp_wrover_idf -e lcd
pio run -d examples/esp_wrover_idf -e uart
pio run -d examples/esp_wrover_idf -e wifi
```

`lcd`はCompact版で54画面を順に表示し、読み戻した結果を115,200 bpsで出力します。`uart`は2 Mbps、フロー制御なしのVT端末です。`wifi`はUSBから接続設定を受け取り、TCPの8023番ポートで待ち受けるVT端末です。検証機ではどちらもJP14を外します。通信手順は[notcurses-demoの例](https://github.com/kekyo/boxrig/blob/main/docs/ja/platforms/wrover-notcurses.md)を参照してください。

## 端末を作成する

次の例はCompact版で画面上部の26画素を別の表示に残します。Arduinoでは`Print`の`print()`と`println()`も使えます。

```cpp
#include <boxrig.h>

static Boxrig logView;

static bool startLog(lgfx::LGFXBase &display)
{
    BoxrigConfig config;
    config.y = 26;
    if (logView.begin(display, config) != BOXRIG_STATUS_OK) return false;
    const uint8_t text[] = "\033[92m[OK]\033[0m Ready\r\n";
    if (logView.write(text, sizeof(text) - 1) != sizeof(text) - 1) return false;
    return logView.draw() == BOXRIG_STATUS_OK;
}
```

`write(data, length)`の戻り値は処理済みのバイト数です。UTF-8や制御列が複数回の書き込みに分かれても続きを解釈します。`columns()`と`rows()`で決まった桁数と行数を取得できます。

| `BoxrigConfig`の項目 | 既定値 | 動作 |
| --- | --- | --- |
| `x`、`y` | 0、0 | 回転後の画面左上からの距離を画素で指定します。 |
| `columns`、`rows` | 0、0 | 0の項目は残りの幅または高さに収まる文字数を使います。端数の画素は書き換えません。 |
| `dma` | `true` | DMA転送中にもう1つの行バッファーに描画します。`false`なら1つで同期転送します。 |
| `mergeGap` | Compactは0、VTは1 | 同じ行の変更箇所をまとめて送るとき、間に含めてよい未変更セルの上限を指定します。 |
| `cellWidth`、`cellHeight` | 4、8 | VT版で1セルの幅と高さを画素で指定します。どちらも1以上です。 |

例えば1桁目と3桁目を更新するとき、`mergeGap = 0`なら転送は2回です。`mergeGap = 1`なら2桁目も含めて1回で送ります。字形を追加した場合と標準以外のセル寸法では、変更範囲を行ごとに描き直すため`mergeGap`を使いません。

## 再描画とメモリー

`draw()`は変更を画面に反映し、転送完了後に戻ります。画面と端末へのアクセスは順に行ってください。ほかの処理が同じ領域に描いたときは`invalidate()`の後に`draw()`を呼びます。画面の回転や端末の大きさを変える場合は`end()`で端末を解放してから再作成してください。再作成すると表示内容は初期状態に戻ります。

| `begin()`の戻り値 | 意味 |
| --- | --- |
| `BOXRIG_STATUS_OK` | 端末が使えます。 |
| `BOXRIG_STATUS_INVALID_ARGUMENT` | 表示範囲、セル寸法、容量の指定を確認してください。 |
| `BOXRIG_STATUS_OUT_OF_MEMORY` | メモリーが足りません。 |
| `BOXRIG_STATUS_LIMIT_EXCEEDED` | 指定したサイズが扱える上限を超えています。 |
| `BOXRIG_STATUS_BUSY` | すでに端末を作成しています。 |

Compact版の40桁×18行では、セルと描画キャッシュが各1,440バイトです。RGB565の行バッファーには、1個につき桁数×セル幅×セル高さ×2バイトを使います。Compact版の40桁なら8,320バイト、VT版の標準80桁なら5,120バイトです。別途、端末の管理情報とLovyanGFXのメモリーが必要です。メモリーに余裕がない場合は`config.dma = false`を指定するか、桁数を減らしてください。

VT版では`BoxrigConfig::limits`で次の上限を調整できます。実際に確保する量は入力によって変わります。

| 項目 | 既定値 | 用途 |
| --- | ---: | --- |
| `scrollbackRows` | 0行 | 通常画面のスクロール履歴 |
| `controlStringBytes` | 4,096バイト、画像対応版は5,122バイト | 制御文字列1件 |
| `outputBytes` | 16,384バイト | 端末応答と入力イベントの合計 |
| `hyperlinkBytes` | 4,096バイト | リンク先と識別子の合計 |
| `hostItems`、`hostPayloadBytes` | 16件、4,096バイト | アプリケーションに渡すイベントと要求 |
| `clipboardBytes` | 0バイト | クリップボード操作1件 |
| `notificationBytes`、`pendingNotifications` | 0バイト、0件 | 通知1件のデータと未完了の通知数 |

履歴、クリップボード、通知は0で無効です。通知の2項目は同時に設定してください。表のほかの項目には正の値を指定します。出力上限は、1件の応答や入力を収められる大きさにしてください。履歴圧縮、チェックポイントなど、組み込み用のビルドで省いた機能は容量を増やしても使えません。

## VT版で画像を表示する

[Kitty graphics](https://sw.kovidgoyal.net/kitty/graphics-protocol/)を使うと、端末にRGB、RGBA、PNG画像を送れます。画像の登録と表示、削除、重なり順、透明度、拡大縮小、切り出し、相対配置、Unicodeの代用文字を使った配置、アニメーションに対応しています。データを端末へ直接送る方式を使ってください。zlib圧縮にも対応しています。ホストのファイルや共有メモリーを参照する転送は無効です。

統合版の`boxrig/examples/BoxrigGraphics`に単体デモを収録しています。外部フォント、SDカード、ネットワークは不要です。右上に水色のマーカー、中央に2倍に拡大した風景、右下に赤、緑、青と切り替わる長方形が現れます。ESP-WROVER-KITでの表示は技術デモです。動画の再生速度は転送量や機器の性能に左右されます。

リポジトリから試す場合は、次のコマンドで必要なライブラリを取得し、使う環境をビルドしてください。

```sh
git submodule update --init deps/utf8proc deps/libpng deps/zlib
pio run -e esp-wrover-kit-graphics
pio run -e esp-wrover-kit-graphics-wifi
pio run -d examples/esp_wrover_idf -e graphics-wifi
```

Arduinoでは`BOXRIG_VT=1`と`BOXRIG_KITTY_GRAPHICS=1`を指定します。ESP-IDFでは`CONFIG_BOXRIG_VT=y`と`CONFIG_BOXRIG_KITTY_GRAPHICS=y`を使います。

画像対応版でも、画像に関する6項目の既定値はすべて0です。この状態では画像の照会に応答しません。静止画を有効にするには、最初の4項目にすべて正の値を指定します。次の例では初期化済みの画面`display`に、Wi-Fiデモと同じ上限で端末を作成します。

```cpp
static Boxrig vt;
BoxrigConfig config;
config.limits.graphicsStorageBytes = 1024 * 1024;
config.limits.graphicsDecodeBytes = 1024 * 1024;
config.limits.graphicsImages = 8;
config.limits.graphicsPlacements = 16;
const auto status = vt.begin(display, config);
```

| 設定 | 制限する量 |
| --- | --- |
| `graphicsStorageBytes` | 保持する全画像のRGBA画素の合計バイト数 |
| `graphicsDecodeBytes` | 転送1件の復号に使えるバイト数 |
| `graphicsImages` | 登録できる画像の枚数 |
| `graphicsPlacements` | 画像の配置数。代用文字から生じる表示箇所は別に数えます |
| `graphicsAnimationBytes` | 追加フレームを保持するバイト数 |
| `graphicsFrames` | 追加フレーム数 |

アニメーションを使う場合は、最後の2項目にも正の値を指定し、[入力がない間も表示を更新](#vt版の画面を更新する)してください。画像の転送にはヘッダーとデータを合わせて最大5,122バイトの制御文字列を使います。画像が有効なときに`controlStringBytes`がこれより小さいと、`begin()`は`BOXRIG_STATUS_INVALID_ARGUMENT`を返します。

320×240画素の画像を1枚保持するには、PNGのファイルサイズにかかわらず300 KiB必要です。上限分を起動時に一括確保することはありません。登録済み画像のほかに、復号中のデータ、配置の管理領域、描画用バッファーが必要です。Unicodeの代用文字を使う仮想配置を登録すると、検証機の80桁30行では管理用にさらに約338 KiBを使います。容量を超えた場合の応答や画像の入れ替えは[端末内の画像表示](https://github.com/kekyo/boxrig/blob/main/docs/ja/reference/graphics.md)を参照してください。

## VT版で履歴をたどり、文字を選択する

画面から上に流れた行を保存し、後から表示する機能をスクロールバックと呼びます。履歴の表示と文字の選択は独立した機能です。例えば、履歴を保存せずに現在の画面だけから文字をコピーできます。

### ビルド時に機能を選ぶ

| マクロ | 既定値 | 1にすると使える機能 |
| --- | ---: | --- |
| `BOXRIG_LGFX_SCROLLBACK` | 0 | 履歴の表示位置の変更とスクロールバー |
| `BOXRIG_LGFX_SELECTION` | 0 | 通常選択、矩形選択、検索結果の強調表示、UTF-8でのコピー |

PlatformIOでは対象の環境に次の[ビルドフラグ](https://docs.platformio.org/en/latest/projectconf/sections/env/options/build/build_flags.html)を追加します。使う機能の行だけを残してください。

```ini
build_flags =
    -DBOXRIG_VT=1
    -DBOXRIG_LGFX_SCROLLBACK=1
    -DBOXRIG_LGFX_SELECTION=1
```

ESP32のArduino IDEでは、上の`-D`で始まる行を`build_opt.h`に書きます。ESP-IDFでは`CONFIG_BOXRIG_VT=y`を指定し、必要に応じて`CONFIG_BOXRIG_LGFX_SCROLLBACK=y`と`CONFIG_BOXRIG_LGFX_SELECTION=y`を追加します。

### 端末ごとに容量を決める

`begin()`に渡す`BoxrigConfig`で、利用できるメモリーに合わせて上限を決めます。次の数値は`BoxrigScroll`の設定例です。

```cpp
BoxrigConfig config;
config.limits.scrollbackRows = 12;
#if BOXRIG_LGFX_SCROLLBACK
config.scrollbarWidth = 4;
#endif
#if BOXRIG_LGFX_SELECTION
config.limits.selectionRows = 8;
config.limits.copyBytes = 256;
#endif
```

| 項目 | 既定値 | 上限と動作 |
| --- | ---: | --- |
| `limits.scrollbackRows` | 0 | 通常画面で保持する行数。0なら保存しません。表示機能を組み込まなくてもcoreの履歴は設定できます |
| `scrollbarWidth` | 0 | 文字領域の右に確保する幅。0なら非表示で、最大で1セル分です。桁数を自動で決めるときは、この幅を先に引きます |
| `limits.selectionRows` | 0 | 同時に選択できる行数。0なら画面の行数が上限です。折り返した行は別々に数えます |
| `limits.copyBytes` | 4,096 | 改行を含むコピー結果のバイト数。0ならコピーを無効にします |

選択範囲を広げたときに必要な管理領域は、最大選択行数×`sizeof(boxrig_text_snapshot_row_range)`です。選択を解除するとこの領域を解放します。コピーには別途、文字列と位置情報を保持するメモリーが必要です。行数やバイト数が上限を超えると`BOXRIG_STATUS_LIMIT_EXCEEDED`を返します。元の選択は残り、途中までのコピーは返しません。

### 表示位置と選択範囲を変える

次の表の`vt`は初期化済みの端末です。

| 操作 | 呼び出し |
| --- | --- |
| 1行前、1行後に移動 | `vt.scrollBy(1)`、`vt.scrollBy(-1)` |
| 保持している最も古い行まで移動 | `vt.scrollTo(vt.historyRows())` |
| 最新の出力に戻る | `vt.scrollTo(0)` |
| 最新の表示からさかのぼった行数を取得 | `vt.scrollOffset()` |

代替画面では履歴に移動できません。履歴を見ている間も端末は入力を処理し、最新のカーソル位置を応答します。

`vt.beginSelection(row, column)`で選択を始め、`vt.extendSelection(row, column)`で終点を動かします。行と桁の原点は現在の画面の左上（0行0桁）です。始点と終点の文字も選択範囲に含まれます。全角文字はどちらの桁に触れても文字全体を選択します。矩形選択では`beginSelection`の第3引数を`true`にしてください。履歴に移動してから終点を指定することもできます。

coreの文字列検索で得た`boxrig_text_search_result`を`vt.selectMatch(result)`に渡すと、その一致範囲を選択します。表示位置は変わりません。`vt.clearSelection()`で解除できます。表示位置や選択を変更したら`vt.draw()`を呼んでください。選択した行の内容が変わったとき、履歴から消えたとき、通常画面と代替画面が切り替わったときは選択が解除されます。

`vt.copySelection(&copy)`で取得した文字列は、選択を解除した後も有効です。通常選択では自動折り返しをつなぎ、矩形選択では空白を保って各行をLFで区切ります。コピー先はアプリケーションが選べます。次の例はシリアルに出力する場合のコードです。

```cpp
boxrig_text_snapshot *copy = nullptr;
if (vt.copySelection(&copy) == BOXRIG_STATUS_OK) {
    size_t length;
    const auto *bytes = boxrig_text_snapshot_data(copy, &length);
    if (length) Serial.write(bytes, length);
    boxrig_text_snapshot_destroy(copy);
}
```

### シリアルモニターから操作を試す

両機能を有効にした`BoxrigScroll`を開きます。リポジトリの検証機用設定では`pio run -e esp-wrover-kit-scroll -t upload`で書き込めます。シリアルモニターを115,200 bpsにして、`h`、`r`、`c`の順に送ってください。検証機では先頭に戻り、行番号の`02`、`03`、`04`を四角く選択して、3行に分けて出力します。

`u`と`d`で1行ずつ移動し、`l`で最新の出力に戻ります。`s`は通常選択、`r`は矩形選択、`e`は現在の表示の4行目まで選択を延長、`c`はコピー、`x`は解除です。

## VT版の画面を更新する

`advanceTime(ms)`には、起動時などを起点に単調に増えるミリ秒を渡します。入力がないときも`nextDeadline(deadline)`が`true`を返したら、その時刻に`advanceTime(ms, &redraw)`を呼びます。`redraw`が真なら`draw()`で表示を更新してください。時刻を渡す処理はアプリケーションのイベントループに組み込めます。

- 通常の文字点滅と点滅カーソルは500ミリ秒、高速点滅は150ミリ秒ごとに表示が切り替わります。同期更新中は描画を保留し、終了指示か期限切れで再開します。
- 淡色、太字、斜体、反転、隠蔽、取り消し線、色付きの下線に対応します。下線は単線、二重線、波線、点線、破線です。カーソルはブロック、下線、縦棒から選べます。
- 4画素幅では線の太さや分数幅を近似します。例えば右端の8分の1を塗る`▕`には1画素を使います。LCDへの転送時には色を赤5ビット、緑6ビット、青5ビットに変換します。

### 字形を追加する

`BoxrigVT/SampleGlyphs.h`には、結合アクセント付きの`e`、`é`、2桁幅の`字`を描く例があります。`begin()`の前に`config.glyph = sample_glyph`を指定してください。必要なら`glyphContext`にアプリケーションのデータを渡し、`end()`まで有効に保ちます。

関数には結合文字を含むUTF-8列、バイト数、占有する桁数、文字属性が`boxrig_render_cell`で渡ります。画素の並びは左上から行順で、1画素につき1バイトです。幅はセル幅×桁数です。UIがゼロで初期化した領域のうち、文字の画素を1にして`true`を返します。`false`を返すと渡された文字列の先頭の符号位置を内蔵フォントで描き、未収録なら`?`に置き換えます。内蔵の字形をセル寸法に合わせて拡大・縮小しても、占有する桁数は変わりません。

文字列と画素領域は関数の実行中だけ参照できます。解放はUIが行います。関数内から端末を変更しないでください。

### 端末応答と入力を送る

`drainOutput(stream)`は端末応答と入力を発生順に送ります。`stream.write(data, length)`は送信できたバイト数を返してください。0なら未送信分を残して`BOXRIG_STATUS_WOULD_BLOCK`を返します。送信可能になったときに再度呼びます。受信したデータを`write()`が一部しか処理しなかった場合も、出力を送ってから未処理分だけを渡してください。

入力機器はアプリケーション側で初期化します。次の操作は機器がなくても試せます。`vt`は初期化済みの`Boxrig`です。キー入力には接続先が選んだ通常の形式かKittyキーボードの形式を使います。

```cpp
boxrig_key_event key{};
key.key = BOXRIG_KEY_UP;
vt.sendKey(key);
vt.sendPaste({BOXRIG_PASTE_BEGIN, nullptr, 0});
vt.sendPaste({BOXRIG_PASTE_CHUNK, "hello", 5});
vt.sendPaste({BOXRIG_PASTE_END, nullptr, 0});
vt.sendFocus(true);

boxrig_mouse_event tap{};
tap.button = BOXRIG_MOUSE_BUTTON_LEFT;
vt.sendPointer(12, 24, tap);
tap.action = BOXRIG_MOUSE_RELEASE;
vt.sendPointer(12, 24, tap);
```

実際の送信時には各戻り値を確認し、`BOXRIG_STATUS_WOULD_BLOCK`なら出力を送ってから同じ操作を再試行します。貼り付けの各断片はUTF-8文字の境界で区切ってください。フォーカスとマウスの報告には接続先の要求が必要です。

`sendPointer()`は回転後の画素座標から表示開始位置を引き、セル寸法で割って桁と行を求めます。範囲外なら`BOXRIG_STATUS_INVALID_ARGUMENT`を返します。端末内の画素とセルの座標がすでに分かっていれば`sendMouse()`に渡してください。

### アプリケーションでイベントを受け取る

`config.hostObserver`に関数を指定すると、`drainOutput()`がベル、タイトル、作業ディレクトリ、画面サイズの変更要求などを通知します。次の設定を`begin()`に渡すと、ベルの回数、タイトルと作業ディレクトリのバイト数、要求された画面サイズを記録できます。

```cpp
struct Observed {
    unsigned bells = 0;
    size_t titleBytes = 0;
    size_t directoryBytes = 0;
    boxrig_grid_size_request requested{};
};
static Observed state;
BoxrigConfig config;
config.hostContext = &state;
config.hostObserver = [](void *context, const boxrig_host_item &item) {
    auto &seen = *static_cast<Observed *>(context);
    switch (item.type) {
    case BOXRIG_HOST_ITEM_BELL: ++seen.bells; break;
    case BOXRIG_HOST_ITEM_TITLE: seen.titleBytes = item.payload_length; break;
    case BOXRIG_HOST_ITEM_WORKING_DIRECTORY: seen.directoryBytes = item.payload_length; break;
    case BOXRIG_HOST_ITEM_GRID_RESIZE: seen.requested = item.grid_resize; break;
    default: break;
    }
};
```

`hostContext`には`end()`まで参照できるデータを指定してください。タイトル（OSC 0、1、2）と作業ディレクトリ（OSC 7）の内容は`item.payload`から`item.payload_length`バイトです。通知内容は呼び出し中に必要な分をコピーし、端末を変更しないでください。`request_id`が0なら応答不要です。0以外の要求は関数の登録にかかわらずUIが`BOXRIG_HOST_REQUEST_UNAVAILABLE`で完了します。画面サイズの変更やクリップボードの操作は自動では行いません。

リンク先は`boxrig_terminal_get_cell(vt.terminal(), row, column, &cell)`で得た`boxrig_cell_view`の`hyperlink_uri`と`hyperlink_uri_length`で確認できます。UIはリンクを開きません。`terminal()`で参照したcoreの破棄、サイズ変更、変更範囲の取り出しはUIに任せてください。

## 検証した環境

実機で検証したのはILI9341搭載のESP-WROVER-KITです。LovyanGFX 1.3.1と、Arduino ESP32 2.0.17またはESP-IDF 6.0を使いました。[LovyanGFXの設定](https://github.com/lovyan03/LovyanGFX/blob/1.3.1/src/lgfx/v1_autodetect/LGFX_AutoDetect_ESP32_all.hpp#L3013-L3039)に合わせ、LCDの書き込みは40 MHz、読み出しは20 MHzです。この設定は[ILI9341の仕様書の18.3.4節](https://cdn-shop.adafruit.com/datasheets/ILI9341.pdf#page=243)にある4線式SPIの動作条件を超えます。80 MHzでは読み戻した画面に誤りがありました。

検証機では55×91画素の`LGFX_Sprite`でも、指定範囲の外にある画素が変わらないことを確認しました。ESP32-S3とESP8266では、Compact版でメモリー画面を使うスケッチのビルドまでを確認しています。ほかの機種での表示とDMAの利用可否は、各機種の構成で確認してください。

boxrigはMITライセンスです。8×13画素の字形は[パブリックドメインのX11 Misc Fixed](https://github.com/olikraus/Ucglib_Arduino/blob/1.5.2/src/clib/ucg_pixel_font_data.c#L9237-L9243)に由来します。統合版には[utf8proc](https://github.com/JuliaStrings/utf8proc)、[libpng](https://github.com/pnggroup/libpng)と[zlib](https://github.com/madler/zlib)を、それぞれのライセンスとともに収録しています。
