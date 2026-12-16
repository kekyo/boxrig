# ESP-WROVER-KITにnotcurses-demoを表示する

[English](../../en/platforms/wrover-notcurses.md) · [العربية](../../ar/platforms/wrover-notcurses.md) · [Español](../../es/platforms/wrover-notcurses.md) · [Français](../../fr/platforms/wrover-notcurses.md) · [हिन्दी](../../hi/platforms/wrover-notcurses.md) · 日本語 · [한국어](../../ko/platforms/wrover-notcurses.md) · [Português](../../pt/platforms/wrover-notcurses.md) · [Русский](../../ru/platforms/wrover-notcurses.md) · [简体中文](../../zh-CN/platforms/wrover-notcurses.md)

Linuxで[notcurses-demo](https://github.com/dankamongmen/notcurses/blob/v3.0.7/doc/man/man1/notcurses-demo.1.md)を実行し、USBシリアルまたはWi-Fi経由でESP-WROVER-KITのLCDに表示できます。PCの中継プログラムは疑似端末（PTY）でデモを起動し、PTYから読んだバイト列をそのままESP32に送ります。文字や制御命令を解釈してLCDに描画するのはESP32上のboxrigです。端末の機能やカーソル位置をデモが問い合わせると、ESP32の応答がそのままPTYに戻ります。

文字の保持と端末の制御には、PC版と共通のUnicodeセルとVT制御を使います。表示は1文字4×8画素、80桁×30行です。通常画面と代替画面の切り替え、同期更新、256色、RGB指定に対応します。LCDの色は赤5ビット、緑6ビット、青5ビットです。

この例では[LovyanGFX向けboxrig UI](./lovyangfx.md)のVT版を使います。実機試験に使ったESP-WROVER-KITは[生産終了品](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/eol/eol-boards.html)です。ほかの機種で使う際は画面の初期化処理と配線を変更し、メモリー容量を確認してください。小型ログ端末には8×13画素のCompact版もあります。

## 実機の映像をYouTubeで見比べる

Ubuntuの標準パッケージに含まれる`notcurses-demo`を引数なしで実行し、Wi-Fiで接続したESP-WROVER-KITの画面を撮影しました。画像を端末に送る機能（Kitty graphics）の有無で、同じ場面の表示がどう変わるかを見比べられます。

| Kitty graphicsあり | Kitty graphicsなし |
| --- | --- |
| [![画像と文字で描くデモをYouTubeで再生](https://i.ytimg.com/vi/sW5of4ly_M8/mqdefault.jpg)](https://youtu.be/sW5of4ly_M8) | [![文字セルだけで描くデモをYouTubeで再生](https://i.ytimg.com/vi/QqDR9FsX1C8/mqdefault.jpg)](https://youtu.be/QqDR9FsX1C8) |

## 準備する

PSRAMとILI9341を搭載したESP-WROVER-KITを使います。LCDとmicroSDの検出端子が[GPIO21を共用](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp-wrover-kit/user_guide.html)するため、カードを抜いてください。

LinuxにPlatformIO、GNU Make、Cコンパイラー、notcurses-demoを用意します。Ubuntuでは`notcurses-bin`にデモが含まれています。シリアルモニターを閉じ、リポジトリのルートで次のコマンドを実行してください。ポート名は`pio device list`で確認できます。デュアルポートのFTDIではUART側を選びます。

```sh
port=/dev/ttyUSB1
relay=build/examples/wrover-relay
git submodule update --init deps/utf8proc
make example-wrover-relay
```

中継プログラムはヘッダーや受信確認を追加しません。送信の再開と停止を指示する制御文字（XONとXOFF）も、そのまま転送します。

## ESP-IDFで試す場合

以下の書き込みコマンドはArduino用です。Arduinoを使わない場合は、JP14を両方外し、書き込みコマンドだけを次のいずれかに置き換えます。

```sh
pio run -d examples/esp_wrover_idf -e wifi -t upload --upload-port "$port"
pio run -d examples/esp_wrover_idf -e uart -t upload --upload-port "$port"
```

`wifi`の接続設定は115,200 bpsで送ってください。受信待ちのデータ量を取得するため、サンプルでは[ESP-IDFの`CONFIG_LWIP_SO_RCVBUF`](https://github.com/espressif/esp-idf/blob/v6.0/components/lwip/Kconfig#L185-L189)を有効にしています。`uart`は起動後に2 Mbpsに切り替わります。フロー制御なしの手順を使ってください。RTS/CTSとmicroSDの測定例はArduino用です。

## Wi-Fiで接続する

ESP32が使える2.4 GHzの無線LANを用意してください。PCからESP32に接続できれば、PC側は有線でも構いません。デモは認証や暗号化を行わずにTCP接続を受け付けるため、信頼できるLAN内で使ってください。標準のWi-Fi版は基板加工もSDカードも不要です。

基板の電源を切ってUSBケーブルを抜き、JP14のジャンパーを2個とも外します。USBを接続し直して電源を入れ、次のコマンドで書き込みます。

```sh
pio run -e esp-wrover-kit-notcurses-wifi -t upload --upload-port "$port"
pio device monitor --port "$port" --baud 115200
```

ENを押して離し、`Send SSID and password on two lines.` と表示されたら、ネットワーク名（SSID）とパスワードを1行ずつ送信してください。末尾はLFまたはCRLFです。ESP32は入力内容を送り返さず、[接続設定をRAMに保持](https://docs.espressif.com/projects/esp-idf/en/v4.4.7/esp32/api-reference/network/esp_wifi.html)します。再起動したときは再入力してください。

接続するとUSBに中継の起動引数が表示されます。別のシェルで、次の例のアドレスを表示されたIPv4アドレスに置き換えてください。最初のコマンドで応答を確認し、次のコマンドでデモを既定の順序で実行します。

```sh
board=192.0.2.1
make check-wrover-tcp HOST="$board"
build/examples/wrover-relay --tcp "$board" 8023 -- notcurses-demo
```

同時に接続できるのは1台です。デモの出力と端末応答はTCPを通り、USBは設定と診断に使います。PCは既定で送信間隔を制限しません。以降のシリアル用の例で `"$port"` を `--tcp "$board" 8023` に置き換えると、Wi-Fiでも記録と再生ができます。`--rtscts` はシリアル専用です。

## Wi-FiでKitty画像を表示する

画像を使う場面も試すには、[Kitty graphics対応版](./lovyangfx.md#vt版で画像を表示する)を選びます。通常のWi-Fi版と同じ配線で、次のコマンドを実行してください。ESP-IDFを使う場合は、書き込みのコマンドを`pio run -d examples/esp_wrover_idf -e graphics-wifi -t upload --upload-port "$port"`に置き換えます。

```sh
git submodule update --init deps/utf8proc deps/libpng deps/zlib
pio run -e esp-wrover-kit-graphics-wifi -t upload --upload-port "$port"
pio device monitor --port "$port" --baud 115200
```

[Wi-Fiの手順](#wi-fiで接続する)に従って接続し、別のシェルで`board`に表示されたアドレスを設定してください。次の例は、船の画像が動く`box`です。乱数の種を固定し、待ち時間を0.1倍にしています。最後の`b`を省くと既定の全場面を実行できます。

```sh
build/examples/wrover-relay --tcp "$board" 8023 -- notcurses-demo -c -d 0.1 b
```

実行結果の一覧で`SKIPPED`と表示された場面は、デモが描画を省いたものです。例えば[notcurses 3.0.7のDFSG版](https://github.com/dankamongmen/notcurses/blob/v3.0.7/src/demo/demo.c#L67-L100)は、配布上の理由から`eagle`など6場面を無効にしています。

画像を復号してLCDに描くのはESP32です。画像保持と復号の上限は各1 MiB、登録は8枚、配置は16件です。デモは静止画を繰り返し送って動きを表します。Kittyのアニメーション機能を使う例は`BoxrigGraphics`です。

ESP-WROVER-KITでの表示は技術デモです。320×240画素のRGBA画像1枚で、転送時には約400 KiBになります。シリアルでも`esp-wrover-kit-graphics-uart`で試せます。JP14を外した[フロー制御なしの手順](#jp14を接続しない場合)を使ってください。2 Mbpsでは1枚送るだけでも約2秒かかり、受信あふれを防ぐために送信量も制限します。

## シリアルで接続する

通信速度は2 Mbpsです。データは8ビット、パリティなし、ストップビットは1ビットに設定します。基板のジャンパー端子JP14の接続に合わせて、次のどちらかの手順で書き込んでください。

### JP14にジャンパーを取り付ける場合

ESP-WROVER-KIT v4.1では、送受信のほかにRTSとCTSの信号線を使えます。ESP32の受信が追いつかない間はPCからの送信が止まり、空きができると再開します。これがハードウェアフロー制御です。

基板の電源を切ってUSBケーブルを抜き、[JP14の写真](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/_images/esp-wrover-kit-v4.1-jp14.jpg)と同じ向きにジャンパーを2個取り付けます。JP2の送受信用ジャンパーはそのままにしてください。[回路図](https://dl.espressif.com/dl/schematics/ESP-WROVER-KIT_V4_1.pdf)のとおり、ESP32のCTSはGPIO13、RTSはGPIO15です。[JTAGと端子を共用する](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp-wrover-kit/user_guide.html#allocation-of-esp32-pins)ため、JTAGは同時に使えません。

USBケーブルを接続して電源を入れます。RTSは[自動リセット](https://docs.espressif.com/projects/esptool/en/latest/esp32/advanced-topics/boot-mode-selection.html)にも使うため、この構成ではボタンで書き込みモードに入ります。BOOTを押したままENを押して離し、1秒後にBOOTを離してください。

```sh
pio run -e esp-wrover-kit-notcurses-rtscts -t upload --upload-port "$port"
```

書き込みが完了したら、シリアルモニターを閉じたままENだけを押して離します。黒い画面の左上にカーソルが現れたら、次のコマンドでデモを起動してください。

```sh
"$relay" "$port" --rtscts
```

`--rtscts`を指定すると、PC側で送信間隔を固定せずに転送します。以降のデモ、記録、再生の例でも`"$port"`の直後に`--rtscts`を付けてください。

### JP14を接続しない場合

標準配線のまま使う場合は、次のコマンドで書き込みます。

```sh
pio run -e esp-wrover-kit-notcurses -t upload --upload-port "$port"
```

黒い画面の左上にカーソルが現れたら、次のコマンドを実行してください。

```sh
"$relay" "$port"
```

描画中の受信あふれを避けるため、PCからの送信量は既定で毎秒約80,000バイトです。ESP32からの応答は送信待ちの間もデモに届きます。

## デモを選ぶ

コマンドを省くと`notcurses-demo -c d`を実行し、赤い曲線が広がる`dragon`を表示します。ほかのデモを試すときは`--`の後にコマンドを指定してください。次の例は色付きの格子を描く`grid`です。

```sh
"$relay" "$port" -- notcurses-demo -c g
```

中継を終了しても、ESP32には画面やカーソル位置が残ります。最初からやり直すときは、中継を終了してからENを押してください。

各構成で`--rate`を使うと、1秒あたりの送信量を1から200,000バイトの範囲で指定できます。`--rate 0`は送信間隔の調整を解除する指定です。受信あふれなどでLCDに`Terminal error`と表示されたら、中継を止めて基板をリセットしてください。次の例では送信量を毎秒40,000バイトに減らしています。

```sh
"$relay" "$port" --rate 40000 -- notcurses-demo -c d
```

## ESP32が端末の状態を保持することを確かめる

次のテストは端末画面を初期化します。ほかのプログラムがポートを使っていないときに、配線に合うコマンドを実行してください。

| 配線 | コマンド |
|---|---|
| JP14を接続 | `make check-wrover-uart-rtscts PORT="$port"` |
| 標準配線 | `make check-wrover-uart PORT="$port"` |

中継を起動する前に、シリアルポートから7行14桁目に`ABCDE`を書き込みます。ESP32が返すカーソル位置は7行19桁、文字の大きさは4×8画素、画面は320×240画素です。次に中継を起動してカーソル位置だけを問い合わせます。新しく起動したプログラムにも7行19桁と返れば、この確認は成功です。

JP14を接続した場合とWi-Fi版の試験では、続けて書き込み位置を変えながらカーソル位置を8,192回問い合わせます。各構成で、未収録の文字や結合文字を含む3種類の文字列も送ります。応答の内容と順序がすべて一致すれば成功です。

## PC版と端末の応答を比較する

基板をリセットし、カーソルが現れたら次のコマンドを実行してください。`--record`でPTYの出力を、`--replies`でESP32からの応答を記録します。保存先にはそれぞれ新しいファイル名を指定します。

```sh
"$relay" "$port" --record dragon.bin --replies dragon.replies
```

[Linux版のビルド環境](../building.md)を用意し、同じPTY出力をPC版のboxrigに読み込ませてください。応答の全バイトが一致すると`PASS`と表示します。応答のない記録は比較できません。LCDの表示は実機で確認してください。

```sh
git submodule update --init
make wrover-reference
build/tests/wrover-reference dragon.bin dragon.replies
```

画像対応版では照会への応答が変わります。画像対応版で取得した2ファイルは、同じ画像容量を設定した次のコマンドで照合してください。

```sh
make wrover-graphics-reference
build/tests/wrover-graphics-reference dragon.bin dragon.replies
```

記録した出力をもう一度LCDに表示するには、基板をリセットしてから次のコマンドを実行します。`--replay`はバイト列を順に送り、元の時間間隔は再現しません。

```sh
"$relay" "$port" --replay dragon.bin
```

## Wi-Fi版のスタックとヒープを測る

アプリケーションを組み込むときのメモリーの余裕は、測定用のWi-Fi版で確認できます。通常版と同じ配線で、次のコマンドを実行してください。画像を使う場合は環境名を`esp-wrover-kit-graphics-wifi-memory`に変更します。

```sh
pio run -e esp-wrover-kit-notcurses-wifi-memory -t upload --upload-port "$port"
pio device monitor --port "$port" --baud 115200
```

通常のWi-Fi版と同じ手順でネットワークに接続してください。起動後の最初の接続でデモを測るため、今回は `make check-wrover-tcp` を省きます。別のシェルでアドレスを指定し、デモを実行してください。

```sh
board=192.0.2.1
build/examples/wrover-relay --tcp "$board" 8023 -- notcurses-demo
```

TCP接続を正常に閉じると、USBに `MEM` で始まる4行が表示されます。各行は測定した時点と、バイト単位の数値10個で構成されます。

| 数値の順番 | 測定対象 | 値の並び |
| --- | --- | --- |
| 1～2 | Arduinoの `setup()` と `loop()` を実行するタスクのスタック | 設定量、起動からその時点までの最小空き容量 |
| 3～6 | 内部RAMのヒープ | 割り当て済み、空き、最小空き、確保できる最大の連続領域 |
| 7～10 | 外部RAM（PSRAM）のヒープ | 内部RAMと同じ順序 |

スタックの使用量の目安は、設定量から[最小空き容量](https://docs.espressif.com/projects/esp-idf/en/v4.4.7/esp32/api-reference/system/freertos.html#uxTaskGetStackHighWaterMark__TaskHandle_t)を引いた値です。ヒープは、1バイト単位でアクセスできる領域を対象にしています。[ヒープの最小空き容量](https://docs.espressif.com/projects/esp-idf/en/v4.4.7/esp32/api-reference/system/mem_alloc.html#heap_caps_get_minimum_free_size__uint32_t)は領域ごとの最小値の合計です。各領域が最小になる時刻は異なる場合があります。

同じ入力で比較するには、基板を再起動してから `--replay` で同じ記録を再生してください。USBの出力をファイルに保存した場合は、`awk -f tests/performance/wrover/check-memory.awk usb.log` で行の順序や空き容量の整合性を確認できます。

### ESP-WROVER-KITでの測定例

80桁×30行の端末で、notcurses-demo 3.0.7の全25パートを記録した124,177,974バイトをWi-Fiで再生しました。端末の初期化と初回描画で、ヒープの割り当て済み容量は内部RAMで22,824バイト、PSRAMで283,008バイト増えました。

スタックの設定量は8,192バイトです。この試験では最大で約5,732バイトを使い、2,460バイトの空きが残りました。表の単位はすべてバイトです。

| 時点 | スタック最小空き | 内部RAM割り当て済み | 内部RAM空き | 内部RAM最小空き | 内部RAM最大連続領域 |
| --- | ---: | ---: | ---: | ---: | ---: |
| `lcd` LCD初期化後 | 6,576 | 28,004 | 247,100 | 241,804 | 110,580 |
| `terminal` 端末の初回描画後 | 6,092 | 50,828 | 224,052 | 218,756 | 110,580 |
| `ready` TCP接続待ち | 6,092 | 99,532 | 172,716 | 168,292 | 110,580 |
| `closed` 初回の切断後 | 2,460 | 100,168 | 171,936 | 154,552 | 110,580 |

| 時点 | PSRAM割り当て済み | PSRAM空き | PSRAM最小空き | PSRAM最大連続領域 |
| --- | ---: | ---: | ---: | ---: |
| `lcd` | 0 | 4,192,123 | 4,192,123 | 4,128,756 |
| `terminal` | 283,008 | 3,909,051 | 3,909,051 | 3,866,612 |
| `ready` | 283,008 | 3,909,051 | 3,909,051 | 3,866,612 |
| `closed` | 283,008 | 3,909,051 | 3,890,755 | 3,866,612 |

ヒープの値にはWi-Fiなど、ファームウェア全体の使用分を含みます。PlatformIOが報告する静的RAMは通常版で49,644バイト、測定版で49,884バイトでした。入力やアプリケーションの構成によって必要量は変わるため、実際に使うデータでも確認してください。

### 画像対応版の測定例

ESP-WROVER-KITでArduino ESP32 2.0.17とLovyanGFX 1.3.1を使い、Wi-Fiで測定しました。画像を使う通常のWi-Fi版は、アプリ用のフラッシュ領域1,310,720バイトのうち1,298,545バイトを使います。画像を使わない場合に比べて107,736バイト増え、残りは12,175バイトです。機能を追加する際は、使用する機器の領域設定とビルド後の空き容量を確認してください。

次の表は測定用のWi-Fi版で、起動後の最初の接続に各入力を送った結果です。空き容量は起動後の最小値をバイト単位で示します。スタックの設定量は8,192バイトです。

| 入力 | 送信量（バイト） | 所要時間 | スタックの空き | 内部RAMの空き | PSRAMの空き |
| --- | ---: | ---: | ---: | ---: | ---: |
| `box`のみ | 4,992,790 | 16.69秒 | 2,524 | 162,468 | 3,866,983 |
| 上流版の全25場面 | 188,150,277 | 501.81秒 | 2,492 | 160,796 | 3,043,703 |
| 全画面のRGBA画像16枚 | 6,568,476 | 12.91秒 | 5,964 | 164,112 | 3,289,479 |

notcurses-demo 3.0.7には`-c -d 0.1`を指定しました。全25場面では7,217バイトの端末応答がPC版と一致し、画像の転送と制御に78,212,867バイトを使いました。[動画の送信枚数が実行速度に応じて変わる場面](https://github.com/dankamongmen/notcurses/blob/v3.0.7/src/demo/xray.c#L1-L10)もあるため、デモの所要時間だけでは描画速度を比較できません。

全画面の試験では、縦の帯が移動する320×240画素の非圧縮画像を待ち時間なしで送りました。30 fpsの録画で16枚を順番に確認し、表示間隔の中央値は0.80秒、平均で毎秒約1.25枚でした。これにはWi-Fiでの転送、復号、LCDへの描画が含まれます。登録済みの画像を切り替える場合や、小さい画像を重ねる場合は転送量が変わります。

### キューの上限を小さくした場合

同じ記録を使って、`esp-wrover-kit-notcurses-wifi-memory-small`でも測定しました。この構成では`BoxrigConfig::limits`の制御文字列、ハイパーリンク、ホスト向けデータを各1,024バイトに設定します。出力は4,096バイト、ホストへのイベントと要求は4件が上限です。履歴は両構成とも保存しません。

| 設定 | 初回描画までの内部RAM増加量 | PSRAM増加量 | スタック最小空き | 内部RAM最小空き | PSRAM最小空き |
| --- | ---: | ---: | ---: | ---: | ---: |
| 既定 | 22,824 | 283,008 | 2,460 | 154,552 | 3,890,755 |
| 小容量 | 20,720 | 278,400 | 2,604 | 154,832 | 3,913,675 |

初回描画までの増加量は`terminal`と`lcd`の割り当て済み容量の差です。小容量では内部RAMとPSRAMを合わせて6,712バイト減りました。両構成とも7,186バイトの応答がPC版と一致しました。上限を小さくすると、長い制御列を受け取れない場合や、送信待ちが増える場合があります。実際の入力で応答も確認してください。

## Wi-Fiで内蔵microSDの読み出しを測る場合

この試験はオプションです。[ESP-WROVER-KIT v4.1の配線](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp-wrover-kit/user_guide.html#allocation-of-esp32-pins)で、抵抗R167を外してカード検出線をGPIO21から切り離した基板を対象にしています。未加工の基板ではスロットを空にし、標準のWi-Fi版を使ってください。

JP14のジャンパーは2個とも外し、JTAGを使わず、搭載モジュールに応じて[GPIO12とGPIO13のプルアップ条件](https://docs.espressif.com/projects/esp-idf/en/v4.4.7/esp32/api-reference/peripherals/sd_pullup_requirements.html)を確認してください。この例ではeFuseを変更しません。

次のコマンドで4 MiBの測定ファイルを作ります。`build/tests/BOXRIG.BIN` をFAT形式のカードのルートにコピーしてください。基板の電源を切った状態でカードを挿入します。

```sh
make wrover-sd-sample
```

まず[SDMMCの4ビット転送](https://docs.espressif.com/projects/esp-idf/en/v4.4.7/esp32/api-reference/peripherals/sdmmc_host.html)の上限を20 MHzに設定した構成から始めてください。電源を入れて書き込み、標準のWi-Fi版と同じ手順で接続します。USBのモニターを開いたまま、別のシェルで `grid` を実行してください。

```sh
pio run -e esp-wrover-kit-notcurses-wifi-sd20 -t upload --upload-port "$port"
pio device monitor --port "$port" --baud 115200
```

```sh
build/examples/wrover-relay --tcp "$board" 8023 -- notcurses-demo -c g
```

USBにカードの識別名、転送幅、設定上限、ドライバーが選んだクロック（`selected_khz`）が表示されます。TCP受信と交互に行う測定は2種類です。最初は4 KiBずつ1,024回の連続読み出し、次は異なる位置から8バイトずつ4,096回の読み出しです。読み出した内容がすべて一致すると、各方式の実効速度、平均と最長の待ち時間、`SD PASS errors=0` が表示されます。入力が短ければ続けてデモを実行してください。再測定には再起動が必要です。

20 MHzで成功した後、対応カードでは環境名を `esp-wrover-kit-notcurses-wifi-sd40` に替えて同じ測定を行えます。上限を40 MHzにしても、選択されるクロックはカードに依存します。デモは測定ファイルを読み取り専用で開き、カードをフォーマットしません。

## 表示範囲

このデモでは[VT版の字形を追加する機能](./lovyangfx.md#字形を追加する)を使わず、標準の4×8画素で描画します。用意した字形はASCII、罫線、ブロック文字、点字パターンです。ASCIIでは太字と斜体を併用できます。収録していない文字は`?`に置き換え、全角文字の列幅は維持します。画像対応版とSD測定版も内蔵フォントは同じです。日本語の字形、絵文字、複雑な文字の組版には対応していません。Kitty画像を使わない構成での表示はプログラム側の代替表現に依存します。

このサンプルは表示と端末応答を扱います。PCのキーボード入力は転送しません。通常のテキストでは、[PTYの設定](https://man7.org/linux/man-pages/man3/termios.3.html)に従って改行時に行頭に戻ります。バイナリーデータを送る場合は、起動したプログラムでPTYをrawモードに切り替えてください。

通常のシリアルモニターで文字を入力する場合は、[BoxrigWrover](../../../examples/BoxrigWrover/BoxrigWrover.ino)を使ってください。
