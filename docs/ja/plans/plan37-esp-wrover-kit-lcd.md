# plan37 ESP-WROVER-KITのLCDにboxrigの端末画面を表示する

ESP-WROVER-KITに搭載されたLCDコントローラー、ILI9341を対象に、表示専用のboxrig UIを試作する。横320×240画素に40列×18行の色付きログを表示し、同じ画面上で進捗や状態を書き換えられるようにする。キーボードやマウスが必要な場合は、サンプルを利用する開発者が入力機器をboxrig coreに接続する。

## 表示と入力の分担

端末の文字と色はboxrig coreの小型セルに保持し、LCDへの描画には参照デモと同じUcglibを使う。アプリケーションが表示したいバイト列を `boxrig_terminal_feed()` に渡すと、coreが文字と端末制御列を解釈する。LCD用の描画処理は公開APIから変更されたセルとカーソルを読み、LCDの表示メモリに直接描く。これでESP32側に画面全体のピクセルバッファーを確保せずに済む。[小型セルと描画の手順](../core-features.md)・[端末の公開API](../../../include/boxrig/terminal.h)

| 初版の設定 | 表示できる内容 |
| --- | --- |
| `BOXRIG_FEATURE_COMPACT_CELLS=1`、`scrollback_capacity=0` | 履歴のない単一画面。1セルはASCII文字1バイトと、前景・背景の色番号各4ビットの計2バイト。通常8色と高輝度8色を前景・背景に個別に指定できる。復帰、改行、後退、水平タブ、折り返し、スクロール、行消去を扱う。 |
| `BOXRIG_FEATURE_LOG_CURSOR=1` | カーソルの相対移動、行・列の指定、表示・非表示、画面消去を扱う。カーソルはそのセルの前景と背景を入れ替えた固定ブロックで表示する。 |
| `BOXRIG_FEATURE_ENCODING_HOOKS=0` | サンプルはcore標準のUTF-8デコーダーを使う。小型セルでは印字可能なASCII以外の文字を符号位置ごとに1列の `?` に置き換える。例えば `A日B` は `A?B` と表示する。 |

小型セル構成では拡張VT、代替画面、Kitty画像、テキスト監視・認識、履歴圧縮、チェックポイントが無効になる。初版の成果物はLCD描画処理と、それを動かすPlatformIOのサンプルとする。[coreの構成定義](../../../include/boxrig/config.h)

## LCDとフォント

参照デモはPlatformIOのArduino環境で `olikraus/Ucglib@^1.5.2` を使う。ハードウェアSPIが既定で、ソフトウェアSPIにも切り替えられる。試作はデモと同じピン割り当てとハードウェアSPIを使い、バックライトを点灯して240×320画素のパネルを90度回転する。[デモのビルド設定](https://github.com/kekyo/esp-wrover-kit-lcd-demo/blob/6049ba7c462ec04fb832aab7b55d86be87ac12f4/platformio.ini#L11-L23)・[配線と初期化](https://github.com/kekyo/esp-wrover-kit-lcd-demo/blob/6049ba7c462ec04fb832aab7b55d86be87ac12f4/src/main.cpp#L24-L74)

デモは `ucg_font_8x13_tf` を透明背景で描く。端末では空白や短い文字列で上書きしたときも以前の字形を消すため、同梱の固定幅フォント `ucg_font_8x13_mr` と `UCG_FONT_MODE_SOLID` を使う。`drawGlyph()` は色番号0を字形に、1を背景に使う。Ucglibには矩形や水平線・垂直線を描くAPIもある。[Ucglibの描画API](https://github.com/olikraus/ucglib/wiki/reference#drawglyph)・[同梱フォントの字形一覧](https://github.com/olikraus/ucglib/wiki/fontgroupx11)

| セル寸法 | 横320×縦240画素での表示量 | 余白 |
| --- | --- | --- |
| 8×13画素（初版） | 40列×18行 | 下6画素 |
| 6×10画素 | 53列×24行 | 右2画素 |
| 5×8画素 | 64列×30行 | なし |
| 4×6画素 | 80列×40行 | なし |

4種類とも印字可能なASCII 95文字の送り幅がそろうことをLinux上で確認した。Ucglibの字形番号は1バイトで、デモの8×13フォントにはASCIIとLatin-1の計191字形がある。例えば `é` は1バイトの字形番号に変換すれば描ける。`→` と `█` も、同梱の記号フォントに切り替えて該当する字形番号を渡せば描ける。これらの文字を端末から表示するには、coreが元の文字を保持する通常セル構成が必要になる。日本語・絵文字・結合文字の組版は初版の対象外とする。[文字描画の実装](https://github.com/olikraus/Ucglib_Arduino/blob/1.5.2/src/clib/ucg_font.c#L809-L855)・[記号フォントの文字割り当て](https://github.com/olikraus/ucglib/blob/230f15e3bcd3c84977780e84bd855ac89c1959ee/tools/font/build/do_fonts_v2.sh#L135-L151)

パネルの色深度はRGB各6ビットで、初版の16色は小型セルの仕様による。将来、通常セルと拡張VTを選ぶ場合は、256色やRGB指定色をパネルで表現できる色に丸めて描ける。反転や下線、同梱フォントを使う太字・斜体もその構成での候補となる。[ILI9341の色設定](https://github.com/olikraus/Ucglib_Arduino/blob/1.5.2/src/clib/ucg_dev_tft_240x320_ili9341.c#L61-L65)・[boxrigが扱う表示属性](../reference/terminal-sequences.md)

## ホストでの試作と転送時間の見積もり

次の画像は、Linux x86-64上でboxrig core（`ddef4d9`）とUcglib 1.5.2を接続して描いたもの。試作では青い背景に赤い `W` を書き、行消去後にセルの104画素すべてが青に戻ることを確認した。

![40列×18行の描画例。16色の見本、色付きログ、進捗表示、ASCIIに置き換えた文字、固定ブロックカーソル](plan37-esp-wrover-kit-lcd.png)

40列×18行の720セルには1,440バイトを使う。上記の設定で端末生成直後にcoreが確保していたヒープは、Linux x86-64で2,272バイトだった。[ヒープの測定に使ったドライバー](../../../tests/measure_embedded_core.c)

試作でcoreが返した変更範囲は、行の途中に1文字を書いた場合はカーソルの移動先を含む2セル、行頭から行末を消去した場合は40セルだった。最下行で改行すると画面が1行スクロールし、全720セルが再描画対象になった。[小型セルのスクロール処理](../../../src/core/compact.c#L35)

ILI9341への転送には1画素当たり3バイトを使う。パネル全面なら `320 × 240 × 3 = 230,400` バイトで、SPIクロックが設定どおり10 MHzでも、画素データの転送だけで約184 msかかる。[ドライバーの転送形式とクロック周期](https://github.com/olikraus/Ucglib_Arduino/blob/1.5.2/src/clib/ucg_dev_ic_ili9341.c#L321-L345)・[Arduino側のSPI設定](https://github.com/olikraus/Ucglib_Arduino/blob/1.5.2/src/Ucglib.cpp#L1200-L1205)

## 実装手順と完了条件

### 37.1 ホストで色付きログを描く

小型セルの文字と色を読む最小の描画処理を作り、Linuxで実行できるドライバーからUcglibの画像出力へ描く。まず色付き文字と行消去の期待画素をテストにし、同じ位置を空白で上書きするところまで実装する。

完了条件は、40列×18行の画面で前景・背景を個別に指定でき、`A日B` が3セルの `A?B` になり、色付きの行を消した後に古い字形が残らないことを画素で確認できること。

### 37.2 変更セルとカーソルを描く

`boxrig_terminal_take_dirty()` で行ごとの変更範囲を取り出し、`boxrig_terminal_get_cell()` で該当セルを描く。`boxrig_terminal_get_cursor()` で表示位置を取得し、カーソルが移動した後は元のセルを本来の色に戻す。ドライバーで色付きログを折り返しながら流し、位置指定で進捗を書き換える。[既存の組み込みログテスト](../../../tests/test_embedded_log.c)

完了条件は、1文字だけを書き換えたときに変更範囲の外を描かず、カーソルの移動・表示切り替え、行・画面消去、最下行のスクロールを経た画面が、同じ端末状態から全面を描いた結果と一致すること。

### 37.3 ESP-WROVER-KITで表示と更新時間を確かめる

同じ描画処理を使うPlatformIOサンプルを用意する。起動すると、外付け入力機器なしで16色の見本、進捗の書き換え、カーソルの移動、連続スクロールを順に観察できるようにする。

完了条件は、サンプルを `pio run -e esp-wrover-kit` でビルドでき、実機で文字・色・位置がホストの結果と対応すること。1文字の更新とスクロールによる全面再描画をそれぞれ実測し、連続スクロール中のちらつきの有無を動画で確認して記録する。実装完了時には `make test` で既存機能を含む全体テストを実行する。

## 実機での確認手順と結果

2026年12月13日にLinuxとESP-WROVER-KITで[同じデモ](../../../examples/esp_wrover_kit/demo.c)を実行した。リポジトリのルートで `make test-wrover-lcd` を実行すると、PlatformIOでUcglibを取得し、Linux上で[描画テスト](../../../tests/test_wrover_lcd.c)を実行できる。進捗が62%の画面を `build/wrover-lcd/screen.ppm` に出力した。上の見本画像と全76,800画素が一致した。

行の途中で1文字書くと、文字とカーソルの移動先の2セルだけを描き直した。右端ではカーソルが移動しないため1セルで済む。カーソルの移動と表示切り替え、消去、折り返し、スクロールの各操作後に、差分描画と全面描画の結果が一致した。

### 書き込みと計測

[PlatformIOの設定](../../../platformio.ini)でArduinoとUcglib 1.5.2を使った。実機はESP32-D0WD-V3のリビジョン3.0で、書き込み用のシリアルポートは `/dev/ttyUSB1` だった。

```sh
pio run -e esp-wrover-kit
pio run -e esp-wrover-kit -t upload --upload-port /dev/ttyUSB1
pio device monitor -p /dev/ttyUSB1 -b 115200
```

ESP-WROVER-KIT v4.1では、LCDのコマンドとデータを切り替える信号と、microSDカードの検出信号にGPIO21を共用する。起動時にGPIO21がLOWのままなら、[サンプル](../../../examples/esp_wrover_kit/main.cpp)はLCDの初期化を止め、シリアルにメッセージを出す。カードを抜き、GPIO21の接続を確認してからリセットする。[Espressifのピン割り当て](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp-wrover-kit/user_guide.html)・[基板の回路図](https://dl.espressif.com/dl/schematics/ESP-WROVER-KIT_V4_1.pdf)

シリアルには描いたセル数を `cells`、描画にかかったマイクロ秒数を `draw_us` として出力する。計測区間は[描画関数](../../../examples/esp_wrover_kit/lcd.c)を呼び出してから戻るまでで、端末入力の処理、シリアル出力、表示を保つための待ち時間は含まない。

microSDカードを挿した状態ではGPIO21がLOWのままで、初回の試作ではLCDに水色の縞が出た。GPIO21を調べる処理を追加し、カードを抜いてリセットすると端末画面が表示された。以下は正常に表示できたデモ1周分の測定結果。

| 操作 | 描画セル数 | 測定回数 | 中央値 | 最小～最大 |
| --- | ---: | ---: | ---: | ---: |
| 右端の数字を1文字書き換える | 1 | 10 | 2.378 ms | 2.072～2.685 ms |
| 行の途中で数字を1文字書き、カーソルを進める | 2 | 10 | 3.937 ms | 3.631～4.251 ms |
| 最下行で改行し、1行スクロールする | 720 | 24 | 1,297.553 ms | 1,272.334～1,310.972 ms |

Logicool C922で撮影した映像の4.2秒の時点で、16色の並び、ログの文字と色、進捗の62%、`A?B`、最下行のカーソル位置がホストの画面と対応した。進捗は0%から100%まで同じ位置で変化し、その後カーソルが移動した。色は映像上で見分けられる範囲で確認した。

![実機で進捗が62%になった時点の表示](plan37-esp-wrover-kit-lcd-board.jpg)

### 動画での判定

スクロール中は各行の番号の背景が青と紫に交互に変わる。[動画テスト](../../../tests/test_wrover_video.c)では最下行で24回の更新を数え、途中で全行の色が同時に消えたら失敗とする。18行すべてに番号が表示された後、上下の行に同じ背景色が並ぶフレームを `split_frames` として数える。これは画面の一部だけが次の状態に進んだときに見える。

露出とホワイトバランスを固定し、毎秒30フレームで43秒間の映像を確認した。最下行に最初の番号が出てから録画の末尾までの924フレームで、全画面が消えるちらつきはなかった。一方、上から順に描き直すため、更新の境目では同じ行が一時的に上下に並んだ。全18行の番号を判別でき、隣り合う行の背景色が重なったフレームは248枚あった。

38.93秒の時点では `14` が2行に並んだ。24回目の更新後には `07` から `24` までの18行が順に並び、重複は残らなかった。

![書き換え中の実機画面。14番のログが上下に並ぶ](plan37-esp-wrover-kit-lcd-scroll.jpg)

デモ1周分をLCDの表示領域に切り出し、最後のスクロールが完了したところで録画を止める。`make test-wrover-lcd` で作った判定プログラムに、録画した映像を次のように渡せる。

```sh
ffmpeg -v error -i lcd.mp4 -vf scale=320:240:flags=area -pix_fmt rgb24 -f rawvideo - \
    | build/wrover-lcd/video-check
```
