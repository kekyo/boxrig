# LovyanGFXの画面にboxrigの端末を表示する

Arduino向けのboxrig UIは、スケッチが初期化した[LovyanGFX](https://github.com/lovyan03/LovyanGFX)の画面に、16色の端末を表示します。Arduinoの`Print`と同じように`print()`や`println()`でログを書き込み、`draw()`で画面に反映してください。

表示は固定幅の8×13画素です。UTF-8のうち印字可能なASCIIを表示し、それ以外の文字は1符号位置につき1個の`?`で表示します。改行、折り返し、スクロール、色の変更、行と画面の消去、カーソルの移動と表示切り替えに対応します。履歴、画像、文字選択、キーボード入力の処理は含みません。

## Arduino IDEでサンプルを動かす

1. ボードマネージャーで対象ボードの開発環境を用意し、ライブラリマネージャーでLovyanGFX 1.3.1以降をインストールします。
2. [boxrigのリリース](https://github.com/kekyo/boxrig/releases)から`boxrig-<version>-arduino.zip`を取得し、Arduino IDEの「スケッチ」→「ライブラリをインクルード」→「.ZIP形式のライブラリをインストール」で選びます。
3. ILI9341搭載のESP-WROVER-KITでは、microSDカードを抜きます。ボードとシリアルポートを選び、「ファイル」→「スケッチ例」→「boxrig」→「BoxrigWrover」を書き込みます。
4. シリアルモニターを115200 bps、行末をCRとLFに設定して、`Hello boxrig`を送ります。LCDに40列×18行の端末が表示され、送った文字がカーソル位置に現れます。

ESP-WROVER-KITでは、LCDのデータとコマンドを切り替える端子とmicroSDの検出端子にGPIO21を共用します。起動時にLOWならサンプルは初期化を止めます。カードを抜いてからリセットしてください。[Espressifのピン割り当て](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp-wrover-kit/user_guide.html)

## PlatformIOで使う

同じZIPを[PlatformIOのライブラリ依存先](https://docs.platformio.org/en/latest/projectconf/sections/env/options/library/lib_deps.html)に指定できます。次の例ではZIPをプロジェクトの直下に`boxrig.zip`という名前で保存してください。PlatformIOがLovyanGFXも自動でインストールします。

```ini
[env:console]
platform = espressif32
framework = arduino
board = esp-wrover-kit
monitor_speed = 115200
lib_deps = file://boxrig.zip
```

サンプルを試す場合は、ZIPの`boxrig/examples/BoxrigWrover/`から`BoxrigWrover.ino`と`WroverKit.h`をプロジェクトの`src/`にコピーし、`pio run -e console -t upload`を実行します。

## 手元の画面に組み込む

画面の機種、配線、通信速度、回転、バックライトはスケッチ側で設定してください。スケッチ例の`WroverKit.h`は検証機専用です。別の機種では[LovyanGFXの設定例](https://github.com/lovyan03/LovyanGFX/blob/1.3.1/examples/HowToUse/2_user_setting/2_user_setting.ino)に従って表示を確認し、初期化した画面を`begin()`に渡します。次の例では上部の26画素を別の表示に残します。

```cpp
#include <boxrig.h>

static Boxrig logView;

static bool startLog(lgfx::LGFXBase &display)
{
    BoxrigConfig config;
    config.y = 26;
    if (logView.begin(display, config) != BOXRIG_STATUS_OK) return false;
    logView.println("\033[92m[OK]\033[0m Ready");
    return logView.draw() == BOXRIG_STATUS_OK;
}
```

`startLog(display)`の呼び出し位置は、`setup()`で画面を初期化した直後です。追記するには`logView.println("Next line")`の後で`logView.draw()`を呼んでください。シリアルで受信したバイト列は`logView.write(data, length)`で渡せます。UTF-8や制御シーケンスが複数の書き込みに分かれても続きを解釈します。

| `BoxrigConfig`の項目 | 既定値 | 動作 |
| --- | --- | --- |
| `x`、`y` | 0、0 | 回転後の画面左上からの距離を画素で指定します。 |
| `columns`、`rows` | 0、0 | 0の項目は残りの幅または高さに収まる文字数を使います。端数の画素は書き換えません。 |
| `dma` | `true` | 行バッファーを2つ使い、転送中に次の矩形を描きます。`false`なら1つで同期転送します。 |
| `mergeGap` | `0` | 同じ行の変更箇所を1つの矩形で送るとき、間に含めてよい未変更セルの上限を0〜255で指定します。 |

例えば1列目と3列目を更新するとき、`mergeGap = 0`なら転送は2回です。`mergeGap = 1`なら2列目も含めて1回で送ります。矩形ごとの処理に時間がかかる画面では、転送回数を減らすと速くなる場合があります。転送量を抑えるには`0`を指定してください。8×13画素の小型ログ端末では1セルが208バイトです。[4×8画素のVT端末](./wrover-notcurses.md)では1セルが64バイトなので、既定で1セルの隙間までまとめて送ります。

表示先は`lgfx::LGFXBase`を使えるデバイスや、作成済みのメモリー画面（`LGFX_Sprite`）です。画面はスケッチが所有し、`end()`まで有効に保ちます。画面の回転や端末の大きさを変える場合は`end()`で端末を解放してから再作成してください。再作成すると表示内容は初期状態に戻ります。

## 再描画とメモリー

`columns()`と`rows()`で決定した表示サイズを取得できます。320×240画素の画面全体を指定すると40列×18行になり、下端の6画素はそのままです。

`draw()`は文字や色、カーソルの反転が変わったセルをまとめて送り、転送完了後に戻ります。同じ画面と端末へのアクセスは順に行ってください。ほかの処理が同じ領域に描いたときは`invalidate()`の後に`draw()`を呼びます。

`terminal()`で内部の`boxrig_terminal`を参照できます。破棄、サイズ変更、変更範囲の取り出しはUIに任せてください。

| `begin()`の戻り値 | 意味 |
| --- | --- |
| `BOXRIG_STATUS_OK` | 端末が使えます。 |
| `BOXRIG_STATUS_INVALID_ARGUMENT` | 端末の領域が画面に収まりません。 |
| `BOXRIG_STATUS_OUT_OF_MEMORY` | メモリーが足りません。 |
| `BOXRIG_STATUS_LIMIT_EXCEEDED` | 指定したサイズが扱える上限を超えています。 |
| `BOXRIG_STATUS_BUSY` | すでに端末を作成しています。 |

40列×18行の場合、端末のセルと前回の表示内容に各1,440バイト、行バッファーに1個当たり8,320バイトを使います。別途、端末の管理情報とLovyanGFXのメモリーが必要です。メモリーに余裕がない場合は`config.dma = false`を指定するか、列数を減らしてください。

## 検証した環境

実機で検証したのはILI9341搭載のESP-WROVER-KITです。[LovyanGFXのボード設定](https://github.com/lovyan03/LovyanGFX/blob/1.3.1/src/lgfx/v1_autodetect/LGFX_AutoDetect_ESP32_all.hpp#L3013-L3039)に合わせ、サンプルでは書き込み40 MHz、読み出し20 MHzを指定しています。この設定は[ILI9341の仕様書の18.3.4節](https://cdn-shop.adafruit.com/datasheets/ILI9341.pdf#page=243)にある4線式SPIの動作条件を超えます。80 MHzでは読み戻した画面に誤りがありました。

同じ実機で55×91画素の`LGFX_Sprite`にも描画し、指定した範囲の外にある画素が変わらないことを確認しました。ESP32-S3とESP8266では、このメモリー画面を使ったスケッチのビルドまでを確認しています。ほかのデバイスでの表示とDMAの利用可否は、各機種の構成で確認してください。

boxrigはMITライセンスで配布しています。8×13画素の字形は[パブリックドメインのX11 Misc Fixed](https://github.com/olikraus/Ucglib_Arduino/blob/1.5.2/src/clib/ucg_pixel_font_data.c#L9237-L9243)を使用しています。
