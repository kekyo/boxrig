# ESP-WROVER-KITにnotcurses-demoを表示する

Linuxで[notcurses-demo](https://github.com/dankamongmen/notcurses/blob/v3.0.7/doc/man/man1/notcurses-demo.1.md)を実行し、USB経由でESP-WROVER-KITのLCDに表示できます。PCは仮想端末（PTY）でプログラムを起動し、その出力をそのまま送ります。文字や制御命令を解釈するのはESP32上のboxrigです。端末の機能やカーソル位置を問い合わせると、ESP32がプログラムに応答します。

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

LCDに`Waiting for the host PTY relay...`と表示されたら、次のコマンドを実行してください。最初のデモは赤い曲線が広がる`dragon`です。

```sh
relay=build/examples/wrover-relay
"$relay" "$port"
```

引数を省くと`notcurses-demo -c d`を実行します。ほかのデモを試すときは`--`の後にコマンドを指定してください。次の例は色付きの格子を描く`grid`です。

```sh
"$relay" "$port" -- notcurses-demo -c g
```

転送速度は2,000,000 bpsです。ESP32が受信したデータを処理してから次のデータを送ります。画面全体の色を繰り返し指定する`grid`では、端末出力が約50 MBになり、転送に数分かかります。転送を中断したときは、リセットボタンを押してからやり直してください。

## PC版と同じ入力で比較する

`--record`で端末出力を保存できます。記録には制御命令や端末に出力した文字が含まれます。保存先には新しいファイル名を指定してください。`--replay`は受信の時間間隔を再現せず、記録したバイト列を順に送ります。

```sh
"$relay" "$port" --record dragon.bin -- notcurses-demo -c d
"$relay" "$port" --replay dragon.bin --verify > dragon.tsv
```

`--verify`を付けると、表示に変更があった転送ごとにLCDの全画素を読み戻すため、再生は遅くなります。検証結果の出力先は標準出力、転送量の出力先は標準エラー出力です。

[Linux版のビルド環境](../building.md)を用意し、次のコマンドで同じ記録をPC上のboxrigで再生してください。PC側では同じ4×8画素の描画処理を使ってメモリー上に画面を作ります。LCDとPCで画面のチェックサム、端末応答の長さとチェックサムがすべて一致すると`PASS`と表示します。

```sh
git submodule update --init
make wrover-reference
build/tests/wrover-reference dragon.bin < dragon.tsv
```

## 表示範囲

用意した字形はASCII、罫線、ブロック文字、点字パターンです。収録していない文字は`?`に置き換え、全角文字の列幅は維持します。日本語の字形、絵文字、複雑な文字の組版、Kitty画像には対応していません。画像を使うデモの表示はプログラム側の代替表現に依存します。

このサンプルは表示と端末応答を扱います。PCのキーボード入力は転送しません。通常のシリアルモニターで文字を入力する場合は、[BoxrigWrover](../../../examples/BoxrigWrover/BoxrigWrover.ino)を使ってください。
