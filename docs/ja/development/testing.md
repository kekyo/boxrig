# 開発時に検証する

[English](../../en/development/testing.md) · [العربية](../../ar/development/testing.md) · [Español](../../es/development/testing.md) · [Français](../../fr/development/testing.md) · [हिन्दी](../../hi/development/testing.md) · 日本語 · [한국어](../../ko/development/testing.md) · [Português](../../pt/development/testing.md) · [Русский](../../ru/development/testing.md) · [简体中文](../../zh-CN/development/testing.md)

boxrigのコードや公開例を変更した人向けに、解析結果、画面表示、入力、SDKからの利用を確認する手順を説明します。
coreの機能、UIの表示や操作、ターミナル実装例への接続を、それぞれのテストで確かめます。
ライブラリを利用するアプリケーションの導入は[ビルドガイド](../building.md)を参照してください。

## テスト環境を用意する

C99のGCC、Make、LinuxのGUI開発パッケージ、MinGWのamd64／i686、Wine、Node.jsとnpmを用意します。
GUIの自動試験にはXvfb、Weston、IBusなど、対象に応じた実行環境も必要です。
GTKのAT-SPI試験をビルドするには、`pkg-config`で`atspi-2`と`gobject-2.0`を取得できる開発パッケージを用意します。AT-SPI・Orca試験を実行するには、D-Busのアクセシビリティサービス、Xvfb、Orca、`xdotool`も必要です。
Ubuntu 24.04では、`libatspi2.0-dev`、`libglib2.0-dev`、`at-spi2-core`、`dbus-daemon`、`orca`、`xvfb`、`xauth`、`xdotool`、`util-linux`、`bsdutils`を用意してください。`dbus-run-session`は`dbus-daemon`、`setsid`は`util-linux`、Orcaを端末内で起動する`script`は`bsdutils`に含まれます。
具体的なビルド依存は[ビルドとインストール](../building.md)、npm依存は[生成ツールのpackage.json](../../../tools/codegen/package.json)と[Win32 P2のpackage.json](../../../tests/p2/win32/package.json)で確認できます。

```sh
npm ci --prefix tools/codegen
npm ci --prefix tests/p2/win32
```

必要なパッケージがなければ、名前と実行できない範囲を記録して導入します。
環境がないことをテスト成功にはしません。

## 公開せずに配布手順を試す

全体テストに含まれる`make test-release`には、Bash、Git、jq、zip、unzip、sha256sumが必要です。タグの判定、12点の照合、配布の失敗と再実行を一時リポジトリで試します。GitHubへの書き込み権限や秘密鍵は使いません。

組み込み向けのスケッチをArduino CLIとPlatformIOで試すには、`make test-arduino-consumers`を実行してください。

ESP-IDFの試験には、[ビルド手順](../building.md#配布用パッケージを生成する)に従って生成したZIPを使います。一時リポジトリにZIPを展開し、Git経由でboxrigを取り込むとLovyanGFXも取得できることを確かめます。ESP-IDFの開発環境を有効にして、次のコマンドを実行してください。

```sh
archive="artifacts/boxrig-$(npx --yes screw-up format -f -e '{version}')-arduino.zip"
bash tests/check_espidf_consumers.sh "$archive" idf
```

PlatformIOで試すときは、末尾の`idf`を`pio`に変えてください。`examples`に変えると、ESP-WROVER-KITの4つのサンプルを同じZIPでビルドできます。

## C/C++の静的解析

全体テストにはCppcheckによる静的解析が含まれます。CIと同じバージョンを使うには、Ubuntu 24.04で`sudo apt install cppcheck`を実行してください。

Linux用とWin32用の64ビット設定で、ライブラリ（`src/`）とサンプル（`examples/`、`docs/ja/step-by-step/`）を解析します。
エラーや警告、性能・移植性に関する指摘があればテストは失敗します。

MakeとCppcheckがあれば、リポジトリのルートでCIと同じ検査を実行できます。

```sh
make test-cppcheck
```

## 全体テストを実行する

リポジトリのルートで実行します。

```sh
make -j1 test
```

core、UI、描画、各環境のコンポーネント、SDK、公開例、生成ツールなどを含むため時間がかかります。
nativeの対象ではASan／UBSanも使い、Win32は両ABIをWineで確認する対象があります。
GUIやWineの共有状態を避けるため、まず逐次実行を使ってください。

Windows実機のP2試験は、[実機の準備](#windows実機を準備する)を済ませてから`make test-p2-win32`で別途実行します。

アクセシビリティバスを持たない隔離環境では、支援技術への接続を必要としないGTK試験に限り、`NO_AT_BRIDGE=1 GTK_A11Y=none`を指定できます。
`test-gtk3-atspi`、`test-gtk4-atspi`、`test-gtk3-orca`、`test-gtk4-orca`は起動時にこれらの変数を解除し、D-Busのアクセシビリティサービスへ接続します。

AT-SPIだけを確認するには、次を実行します。Orca試験は、AT-SPIに加えてスクリーンリーダーが端末本文を読み上げることを確認します。

```sh
make test-gtk3-atspi test-gtk4-atspi
make test-gtk3-orca test-gtk4-orca
```

## 機能別に実行する

修正中は関係するテストで問題を再現し、修正後に同じ条件で確認します。
最後は全体テストを実行してください。

| 対象 | 主なtarget |
| --- | --- |
| 改行・キー・文字コード | `test-terminal-newline`、`test-terminal-key-mapping`、`test-terminal-codec` |
| 文字コード変換フックと配布SDK | `test-encoding-hooks`、`test-encoding-sdk`。実際の外部変換器を使う試験にはelder-termsのソースを指定。[接続例](../encoding-hooks.md#既存の接続を移行する) |
| coreの機能選択、セルの描画、コードとヒープのサイズ、保存形式 | `test-core-features`、`test-embedded-log`、`test-checkpoint-builds`。[測定条件](../core-features.md#構成別のコードサイズとメモリ使用量) |
| 点滅・装飾 | `test-text-blink`、`test-cursor-style`、`test-selection-style` |
| 背景・通知 | `test-background-layers`、`test-notification-dispatch`、`test-notification-samples` |
| GTKとIME | `test-ime-clause`、`test-gtk-ime-routing`、`test-gtk-ibus-direct` |
| fcitx 5 | `test-fcitx5`、`test-fcitx5-panels`、`test-fcitx5-auto` |
| fcitx 4 | `test-fcitx4`、`test-fcitx4-panels-core`、`test-fcitx4-panels-gtk`、`test-fcitx4-discovery` |
| Wayland入力 | `test-wayland-input`、`test-wayland-candidates-startup` |
| ビルド時の生成処理 | `test-codegen` |
| Win32の初回描画の同期 | `test-win32-first-frame-fence`、`test-win32-sample-first-frame-fence` |

targetの依存と実行条件は[Makefile](../../../Makefile)が定義しています。
実行ファイルのコンパイルだけで終わるtargetと、起動まで行うtargetを区別してください。

実デーモンの試験では、Mozcと、試験専用のD-Bus・表示サーバー・設定ディレクトリーを使います。
4系と5系を分けたPodman環境で、Debian 13、Ubuntu 24.04、Ubuntu 26.04の収録パッケージを確認できます。
ホストのIME設定やユーザー辞書は共有しません。

```sh
bash tests/ime/run_distribution.sh debian13 fcitx5
bash tests/ime/run_distribution.sh debian13 fcitx4
```

第1引数には`ubuntu2404`と`ubuntu2604`も指定できます。
結果は`build/test-results/ime-distributions/`にあり、パッケージ版、入力試験のログ、付属ターミナルの画像・動画を保存します。
4系は実際の4.2.9.9で検証し、5系の試験では4系互換サービスとAUTOの選択も確認します。

## SDKと文書中の利用例を確認する

以下は、インストール済みSDKから利用例をビルドする試験と、step-by-stepのコードを取り出して実行する試験です。
READMEの短い抜粋に対応する全体例を、公開ヘッダーとライブラリだけで利用できることを確かめます。

```sh
make test-gtk3-package test-gtk4-package test-wayland-package
make test-opengl-packages test-win32-sdk
make test-simple-ui-guide
```

SDK試験は、一時的なprefixへインストールした公開ヘッダー、ライブラリ、pkg-configから利用例を作ります。
ソースツリーの私有ヘッダーが偶然見える条件で成功しただけでは不十分です。

UIガイドは、既存の抽出器がMarkdown内のコードを取り出し、ビルドと画面・入力の確認まで行います。
[抽出器](../../../tests/test_ui_guide.c)と[ガイドのMakefile](../step-by-step/Makefile)が接続点です。
文書だけの変更でも、抽出されるコードやビルド入力を変えた場合はこの接続を確認します。

## GUI・動画・実機を確認する

画面試験は期待する文字、色、画像、選択、座標を実際に描画して確認します。
マスター画像を新設・変更する場合は、人が画像を見て意図した内容か確かめてください。

点滅、IMEの確定と取消、候補の移動などは時間方向の挙動も対象です。
既存の動画試験ではframeの順序と変化を確認します。
静止画1枚を、ちらつきや重複確定がない証拠にはしません。

## LovyanGFXの描画と入出力を確認する

PCでは`make test-wrover-lcd test-lovyangfx test-lovyangfx-vt`を実行してください。検査対象は、Compact版では54画面のRGB565の照合値とスクロール順、VT版では模擬LCDの画素と双方向のバイト列です。実際の発色、転送の途中、点滅の間隔は実機でも確認してください。

検証機で`esp-wrover-kit-boxrig-check`か[ESP-IDFの`lcd`](../platforms/lovyangfx.md)を実行し、115,200 bpsで読み戻し結果を保存します。最初の54件を`tests/lovyangfx/demo.rgb565`と比較してください。LCDの動画は画面の四隅を合わせて320×240画素、毎秒30フレームに補正します。動画の終点は24行目を表示した直後の待機中です。Arduino版は自動的に繰り返すので、次の周回で先頭画面に戻る前に切ってください。

```sh
ffmpeg -v error -i scroll.mp4 -pix_fmt rgb24 -f rawvideo - | build/wrover-lcd/video-check
```

動画の`lines`は最下行の番号が変わった回数、`complete`は必要な行の背景色がすべて順番に並んだ段階の数です。どちらも24になることを確認します。`split_frames`は隣り合う番号が同じ背景色に見えたフレームの数です。0以外なら該当箇所の前後を見比べ、転送途中を撮影したのか、次の段階まで表示が崩れたままなのかを確認してください。

次に[Wi-Fi版のVT端末](../platforms/wrover-notcurses.md#wi-fiで接続する)を起動し、表示されたIPアドレスを`HOST`に指定してください。点滅の試験では`blink.sh`を実行した後の5秒間を撮影してください。通常点滅とカーソルが同じタイミングで切り替わり、高速点滅だけが短い間隔で切り替わることを検査します。

```sh
bash tests/lovyangfx/blink.sh "$HOST"
ffmpeg -v error -i blink.mp4 -pix_fmt rgb24 -f rawvideo - | make -s check-wrover-blink-video
```

同期更新の試験は`prepare`で左の四角を表示するところから始めてください。撮影を始めて約1秒後に`exercise`を実行し、合計5秒間を録画してください。更新途中に送った中央の四角は見えず、更新終了で右の四角が現れます。次の更新は終了指示を送らずに切断する試験です。端末の待ち時間が過ぎると左の四角に戻ります。

```sh
bash tests/lovyangfx/sync.sh "$HOST" prepare
bash tests/lovyangfx/sync.sh "$HOST" exercise
ffmpeg -v error -i sync.mp4 -pix_fmt rgb24 -f rawvideo - | make -s check-wrover-sync-video
```

### 履歴の移動と選択を検査する

`pio run -e esp-wrover-kit-scroll -t upload`で[BoxrigScroll](../platforms/lovyangfx.md#シリアルモニターから操作を試す)を書き込みます。起動後、11行目から25行目が見えている状態で録画を開始してください。次のスクリプトは履歴移動、通常選択、矩形選択、コピー、選択行数の上限を試します。最初のコマンドで実機の応答を検査したら録画を止め、LCDの四隅を合わせた動画を使って2番目のコマンドを実行してください。

```sh
bash tests/lovyangfx/scroll.sh /dev/ttyUSB1
ffmpeg -v error -i history.mp4 -vf scale=320:240:flags=area -pix_fmt rgb24 -f rawvideo - | make -s check-wrover-scroll-video
```

動画検査では毎秒30フレームの映像を使い、14段階の表示ごとに、全15行の行番号、選択範囲とスクロールバーを照合します。各段階で連続10フレーム以上の一致が必要です。次の段階に移るときだけ、最大3フレームの切り替え途中の表示を認めます。

## ESP-WROVER-KITで入力と描画の時間を測る

[Wi-Fi版と同じ基板の準備](../platforms/wrover-notcurses.md)を済ませ、JP14とmicroSDカードを外した状態で使います。固定入力の再生には無線LANへの接続は不要です。次の例では7種類の入力をUSBで基板に送り、受信が終わってから最後のLCD転送が完了するまでの処理時間を測ります。

```sh
port=/dev/ttyUSB1
bench=tests/performance/wrover
make test-wrover-replay
bash "$bench/cases.sh" build/wrover-cases
pio run -e esp-wrover-kit-profile -t upload --upload-port "$port"
# 2000000 bpsでREADYを確認したら、測定前にシリアルモニターを閉じる。
bash "$bench/measure.sh" "$port" build/wrover-cases/* > build/wrover-runs.txt
awk -f "$bench/report.awk" build/wrover-runs.txt
```

デモを加えるには、`grid.raw`、`view.raw`、`qrcode.raw`、`box.raw`、`dragon.raw`を各パートの先頭から個別に記録し、保存先のディレクトリを`cases.sh`の第2引数に指定してください。1件の上限は512 KiBです。

`profile`では同じファームウェアで詳細計測を切った場合（`off`）と入れた場合（`on`）を1組として、順序を交互に入れ替えます。最初の1組を除く5組が集計対象です。表の時間はすべてマイクロ秒で表します。

| 列 | 内容 |
| --- | --- |
| `median`、`min`、`max` | 詳細計測を切ったときの中央値、最小値、最大値 |
| `on` | 詳細計測を入れたときの中央値 |
| `paired_delta` | 組ごとに`on`から`off`を引いた差の中央値 |

詳細計測を組み込まない場合は環境名を`esp-wrover-kit-replay`に替えてください。`mode`列が`plain`の行は初回を除く5回の集計結果です。ビルドを替えると計測を切っても所要時間が変わる場合があります。処理別の時間は原因の調査に使い、高速化の効果は`plain`同士と、通常のWi-Fi版で同じ記録を再生した結果で確かめてください。

### 固定入力で測定結果を読み比べる

ESP-WROVER-KITの80桁×30行、LCD書き込み40 MHzで、変更前（`35da31a`）と変更後（`3ff8c63`）を比較しました。入力は同じバイト列を4,096バイトずつ与えました。表は各デモの冒頭を再生したときの`plain`の中央値です。USBの転送時間は含みません。

| 入力 | バイト数 | 変更前（ms） | 変更後（ms） | 短縮率 |
| --- | ---: | ---: | ---: | ---: |
| `grid` | 242,571 | 358.438 | 302.987 | 15.5% |
| `view` | 231,473 | 581.666 | 409.423 | 29.6% |
| `qrcode` | 204,042 | 674.084 | 601.843 | 10.7% |
| `box` | 239,932 | 505.192 | 452.569 | 10.4% |
| `dragon` | 154,701 | 1,125.119 | 653.434 | 41.9% |
| 中央値の合計 | 1,072,719 | 3,244.499 | 2,420.256 | 25.4% |

同じ5件を詳細計測すると、描画時に調べたセル数の合計は159,146から90,507に減りました。LCDに送ったセル数は39,052、矩形数は1,724で変わりません。論理行の更新を含む入力解析後の処理時間（`sync`）は、中央値の合計で505.255 msから211.534 msに短縮しました。

異なるビルドの測定値を引き算すると、計測処理の負荷を大きく見積もる場合があります。例えば最適化前に罫線や点字を描く`rules`を試すと、`plain`では242.767 msかかりました。詳細計測を組み込んだ同一のファームウェアでは`off`で313.285 ms、`on`で313.438 msでした。組ごとの差の中央値は0.159 msです。

### Wi-Fiで同じ記録を再生する

[通常のWi-Fi版](../platforms/wrover-notcurses.md)で、notcurses-demo 3.0.7の全25パートを記録した124,177,974バイトを再生しました。計測開始はPCで中継を起動した時点です。再生後に端末の状態とカーソル位置を問い合わせ、最後の応答を受け取るまでの時間を測りました。各回とも基板を再起動し、試す順序を組ごとに入れ替えました。最初の組は変更前の版からです。

| 構成 | 1回目（秒） | 2回目（秒） | 3回目（秒） | 中央値（秒） | 中央値での実効速度 |
| --- | ---: | ---: | ---: | ---: | ---: |
| 変更前 | 398.970 | 399.790 | 399.211 | 399.211 | 311.058 kB/s |
| 変更後 | 351.510 | 368.014 | 347.839 | 351.510 | 353.270 kB/s |

中央値で47.701秒（11.9%）短縮し、実効速度は13.6%上がりました。実効速度は入力バイト数を所要時間で割った値です。TCP通信、端末処理、LCDへの描画を含みます。変更後の最短と最長の差は20.175秒あり、通信を含めた測定にはばらつきが残ります。

6回とも再生中の応答7,186バイトがPC版と一致し、再生後のカーソルは30行1桁目にありました。変更後にデモ本体を実行したときも全25パートが完走しました。デモが生成するデータの量は実行ごとに変わるため、速度の比較には同じ記録を使ってください。

## Windows実機を準備する

Windows 11のamd64 PCと、試験で使うGPU・モニターを用意します。
画面・入力の試験では、利用者がローカルコンソールへサインインし、デスクトップのロックを解除しておきます。
agentはその対話デスクトップで起動してください。
物理画面の確認には、WindowsサービスやRDP専用セッションを使いません。

コントローラーと実機の両方でagent-rover 0.11.0を使います。既定の接続セクションは`win11`です。[Win32 P2の依存設定](../../../tests/p2/win32/package.json)
バージョン管理外の`.agent-rover`へ接続先を設定します。

```ini
[win11]
windows-test.example.invalid=<access-token>
```

SDKは作業ディレクトリを先に探し、ファイルや対象セクションがなければホームディレクトリを調べます。
npmで実行するP2の作業ディレクトリは`tests/p2/win32/`です。
接続設定の詳細はagent-roverの公式説明にあります。[接続設定ファイル](https://github.com/kekyo/agent-rover/blob/0.11.0/README_ja.md#接続設定ファイル)
既定portは39397で、通信本文は暗号化されません。
接続元を制限したLANやVPNなどを使い、tokenをログや画面記録へ含めないでください。[agent-roverの通信方式](https://github.com/kekyo/agent-rover/blob/0.11.0/README_ja.md#特徴)

OS build、GPU・driver、画面の倍率、使用するfontとIMEを記録し、対象ウィンドウが前景にあることと実際の入力先を確認します。
準備を終えたら、リポジトリのルートで実行します。

```sh
make test-p2-win32
```

実機が使用中なら接続を待ちます。
試験本体の終了後は、所有するprocessと一時領域を回収し、変更した画面・focus・pointer・設定を戻して接続を解放します。
切断や画面のロックで確認できなかった項目は、その理由とともに記録してください。
Wine、実Windows、GPU実機の結果は分けて記録してください。

## 失敗と未実施を記録する

結果には対象コミット、コマンド、環境、終了コード、ログ、PASS／FAIL／SKIPと理由を残します。
初回失敗と再実行成功は両方を残し、再実行だけで不安定な挙動を消したことにはしません。

コンパイラー警告、実行時の環境警告、故障注入で期待する診断を分けて調べます。
失敗が計画の変更に由来するか、既存実装や実行環境の問題かを確かめ、必要なら計画へ戻ります。
環境を模擬した試験の成功から、未接続の外部サービスや未使用OSでの成功を推定しません。

[ドキュメント目次](../index.md)
