# ESP-WROVER-KITにnotcurses-demoを表示する

Linuxで[notcurses-demo](https://github.com/dankamongmen/notcurses/blob/v3.0.7/doc/man/man1/notcurses-demo.1.md)を実行し、USB経由でESP-WROVER-KITのLCDに表示できます。PCの中継プログラムは疑似端末（PTY）でデモを起動し、PTYから読んだバイト列をそのままシリアルポートに送ります。文字や制御命令を解釈してLCDに描画するのはESP32上のboxrigです。端末の機能やカーソル位置をデモが問い合わせると、ESP32の応答がそのままPTYに戻ります。

文字の保持と端末の制御には、PC版と共通のUnicodeセルとVT制御を使います。表示は1文字4×8画素、80桁×30行です。通常画面と代替画面の切り替え、同期更新、256色、RGB指定に対応します。LCDの色は赤5ビット、緑6ビット、青5ビットです。

[Arduino向けの小型ログ端末](./lovyangfx.md)は、従来どおり8×13画素で動作します。以下のサンプルはリポジトリからPlatformIOでビルドしてください。

## 書き込み

PSRAMとILI9341を搭載したESP-WROVER-KITを使います。LCDとmicroSDの検出端子が[GPIO21を共用](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp-wrover-kit/user_guide.html)するため、カードを抜いてください。

LinuxにPlatformIO、GNU Make、Cコンパイラー、notcurses-demoを用意します。Ubuntuではnotcurses-demoは`notcurses-bin`に含まれます。シリアルモニターを閉じ、リポジトリのルートで次のコマンドを実行してください。ポート名は`pio device list`で確認できます。デュアルポートのFTDIではUART側を選びます。

```sh
port=/dev/ttyUSB1
git submodule update --init deps/utf8proc
make example-wrover-relay
pio run -e esp-wrover-kit-notcurses -t upload --upload-port "$port"
```

## デモを実行する

黒い画面の左上にカーソルが現れたら、次のコマンドを実行してください。最初のデモは赤い曲線が広がる`dragon`です。

```sh
relay=build/examples/wrover-relay
"$relay" "$port"
```

引数を省くと`notcurses-demo -c d`を実行します。ほかのデモを試すときは`--`の後にコマンドを指定してください。次の例は色付きの格子を描く`grid`です。

```sh
"$relay" "$port" -- notcurses-demo -c g
```

中継を終了しても、ESP32には画面やカーソル位置が残ります。最初からやり直すときは基板のリセットボタンを押してください。

## 送信間隔を調整する

シリアルの通信速度は2 Mbpsです。データは8ビット、パリティなし、ストップビットは1ビットに設定します。[ESP-WROVER-KITの標準配線](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp-wrover-kit/user_guide.html)で使えるように、送受信の2本だけで通信します。中継プログラムはヘッダーや受信確認を追加しません。送信の再開と停止を指示する制御文字（XONとXOFF）も、そのまま転送します。

描画中の受信あふれを避けるため、PCからの送信量は既定で毎秒約80,000バイトです。ESP32からの応答は送信待ちの間もデモに届きます。`grid`は約50 MBのデータを送るため、この設定では約11分かかります。

`--rate`には1秒あたりのバイト数を1から200,000の範囲で指定してください。`--rate 0`で送信間隔の調整を解除できます。受信あふれなどでLCDに`Terminal error`と表示されたら、中継を止めて基板をリセットしてください。次の例では送信量を毎秒40,000バイトに減らしています。

```sh
"$relay" "$port" --rate 40000 -- notcurses-demo -c d
```

## ESP32が端末の状態を保持することを確かめる

次のコマンドは端末画面を初期化します。ほかのプログラムがポートを使っていないときに実行してください。

```sh
make check-wrover-uart PORT="$port"
```

中継を起動する前に、シリアルポートから7行14桁目に`ABCDE`を書き込みます。ESP32が返すカーソル位置は7行19桁、文字の大きさは4×8画素、画面は320×240画素です。次に中継を起動してカーソル位置だけを問い合わせます。新しく起動したプログラムにも7行19桁と返れば`PASS`と表示します。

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

記録した出力をもう一度LCDに表示するには、基板をリセットしてから次のコマンドを実行します。`--replay`はバイト列を順に送り、元の時間間隔は再現しません。

```sh
"$relay" "$port" --replay dragon.bin
```

## 表示範囲

用意した字形はASCII、罫線、ブロック文字、点字パターンです。収録していない文字は`?`に置き換え、全角文字の列幅は維持します。日本語の字形、絵文字、複雑な文字の組版、Kitty画像には対応していません。画像を使うデモの表示はプログラム側の代替表現に依存します。

このサンプルは表示と端末応答を扱います。PCのキーボード入力は転送しません。通常のテキストでは、[PTYの設定](https://man7.org/linux/man-pages/man3/termios.3.html)に従って改行時に行頭に戻ります。バイナリーデータを送る場合は、起動したプログラムでPTYをrawモードに切り替えてください。

通常のシリアルモニターで文字を入力する場合は、[BoxrigWrover](../../../examples/BoxrigWrover/BoxrigWrover.ino)を使ってください。
