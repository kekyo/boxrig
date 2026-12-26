# plan44　boxrigのmacOS対応とiOSへの移植条件

作成日　2026年12月26日

## どこまで対応するか

目標は、macOSのアプリに組み込める端末部品を提供することです。付属のターミナル実装例`boxrig_term`では、Mac上のシェルを起動し、日本語を入力して結果を読み取れるところまでを目指します。

開発には引き続きUbuntuを使います。Appleの開発環境であるXcodeと開発キット（SDK）を使う場所は、GitHub ActionsのmacOSランナーです。手元にMacがなくても、端末処理、シェルとの通信、画面への描画まで開発を進められる見込みです。ターミナル実装例を操作できる段階で、入力機器やディスプレイを接続したMacを用意します。

iOSへの対応は任意です。macOS向けに作る描画処理をそのまま利用でき、既存の公開APIやmacOS版に大きな変更を加えずに済む範囲で検討します。最初の試作範囲は、端末の表示とアプリが用意した通信路への接続です。ソフトウェアキーボードやタッチによる選択まで提供するかは、試作後に判断します。

調査の基準は`develop`の[5cd85743](https://github.com/kekyo/boxrig/tree/5cd85743c0e1c09aa2f453f6efeb2d03aab803d9)です。作業ブランチは`feature/plan44-apple-platforms`です。ここで移植性を調べた後、macOS版を実装しました。末尾の「macOS版の実装と検証の記録」に実機での確認手順と進捗をまとめました。iOSの作業は保留しています。

## 実装前にUbuntuで確認したこと

Ubuntu 24.04のx86_64環境で、現行のソースから別のOSやCPU向けにクロスコンパイルしました。macOS向けにはZig 0.15.2に付属するClangとDarwin用のCヘッダーを使いました。DarwinはmacOSの基盤となるOSです。

| 対象 | 実際に確認した範囲 |
| --- | --- |
| Ubuntu x86_64 | GCCでビルドし、関連するテストプログラム22本が合格 |
| Linux arm64 | QEMUでarm64の命令を実行し、共通テスト12本が合格 |
| macOS arm64とx86_64 | それぞれ共通テスト12本とPOSIX関連5本をリンクし、Mac用の実行ファイルを生成 |
| macOSの公開ヘッダー | 共通28本と`posix.h`の計29本を両CPU向けにC99、Objective-C、C++20で個別にコンパイル |
| iOS端末とiOS Simulatorのarm64 | 共通ヘッダー28本を同じ3言語で個別にコンパイル。Apple SDKを使わない`-ffreestanding`での確認に限る |

macOSの両CPU向けに、`libboxrig.a`、`libboxrig-ui.a`、`libboxrig-session.a`をソースの変更なしで生成できました。標準構成のcoreにはutf8proc、zlib、libpngも含まれます。複数のデータを一命令で処理するSIMDには、arm64でNEON、x86_64でSSE2とSSSE3を選択していました。

`libboxrig-posix.a`には後述の一時的な調整が必要でした。調整後はテスト用の子プログラムと、端末へ制御列を出力する`boxrig_emitter`も両CPU向けにリンクできました。macOS向けの描画器、画面部品、`boxrig_term`はまだありません。

### 試験したプログラムと条件

表では各プログラム名の先頭の`test_`を省きました。3行の合計がUbuntuで実行した22本です。

| 試験の組み合わせ | 対象 |
| --- | --- |
| Linuxの両CPUで実行し、macOSの両CPU向けにリンクした12本 | `terminal`、`parser`、`graphics`、`screen`、`text_layout`、`utf8`、`ui_lifecycle`、`renderer_lifecycle`、`session`、`checkpoint`、`checkpoint_screen`、`checkpoint_graphics` |
| Ubuntuで実行し、macOSの両CPU向けに調整してリンクした5本 | `posix_session`、`posix_tty_erase`、`posix_pty`、`posix_graphics_transport`、`posix_example_common` |
| Ubuntuで実行した残り5本 | `ui`、`composition`、`image_compositor`、`color`、`posix_spawn` |

クロスビルドでは[既存のMakefile](../../../Makefile)で出力先を対象ごとに分けました。`zig cc`の対象は`aarch64-macos`、`x86_64-macos`、`aarch64-linux-musl`です。クロスビルドのテストではサニタイザーを外し、`-O2 -g -UNDEBUG`を指定しました。最適化時も`assert`の検査を残すためです。Linux arm64の`test_terminal`は、coreのソースと静的ライブラリーを一緒に渡すと定義が重複したため、静的ライブラリーだけをリンクしました。

公開ヘッダーの試験には[単独で読み込む既存のプログラム](../../../tests/headers/standalone.c)を使いました。共通の28本は`config.h`、`regex.h`、`session.h`、`status.h`、`terminal.h`、`ui.h`と`include/boxrig/ui/`以下の22本です。Zigがクロスビルド用に提供するC標準ライブラリーの範囲は[macOS arm64](https://ziglang.org/learn/platform-support/aarch64-macos/)、[macOS x86_64](https://ziglang.org/learn/platform-support/x86_64-macos/)、[iOS arm64](https://ziglang.org/learn/platform-support/aarch64-ios/)で異なります。

調査時のiOS向け環境では`stdlib.h`が見つからず、本体のビルドには至っていません。この時点では、Apple SDKでのビルド、GitHub Actionsでの実行、MacとiPhone・iPadでの動作は未確認でした。既存の全体試験は[同じソースでの前回の記録](plan43-annotations-and-osc8.md#全体試験と完了条件の確認)を照合し、今回の調査では再実行していません。

## 既存のライブラリーをどこまで使えるか

[core、共通UI、セッションの役割](../architecture.md)は現在のまま維持できます。端末の文字と履歴はcoreが保持し、表示先ごとの選択範囲と再描画は共通UIが管理します。アプリが用意する通信路と端末の間でデータを受け渡すのがセッションです。

macOSとiOSで文字の配置と描画を共用します。ウィンドウや入力機器への接続には、macOSではAppKitを、iOSではUIKitを使います。新しいライブラリー名と配置先は仮称です。

| 構成 | 実装場所と使用言語 | 役割と変更規模の見込み |
| --- | --- | --- |
| 既存のcore、共通UI、セッション | `src/core/`、`src/ui/`、`src/session/`のC99 | 3つともソースの変更はほぼ不要。Apple向けのビルドと試験を追加 |
| `libboxrig-posix` | `src/posix/`のC99 | Mac上のシェルをつなぐ擬似端末（PTY）と外部画像の読み込み。変更は小さい |
| `libboxrig-coregraphics` | `src/coregraphics/`のC99 | 文字の配置、描画、画像の合成。新規実装の規模は大きい |
| `libboxrig-macos` | `src/macos/`のObjective-C | AppKitへの組み込み、キーボード、マウス、日本語などの入力方式（IME）、クリップボード。新規実装の規模は大きい |
| macOS版`boxrig_term` | `examples/boxrig_term/macos/`のObjective-C | ウィンドウとイベント処理を用意し、端末とシェルを接続。規模は中程度 |
| 任意の`libboxrig-ios` | `src/ios/`のObjective-C | UIKitへの組み込み。表示と外付けキーボードは中程度、タッチ選択やIMEまで含めると大きい |

C99の公開APIを維持し、OS固有の画面部品をObjective-Cから利用できるようにします。Swiftからもこの境界を利用する想定です。

描画にはフォントの選択と文字の整形を行う[Core Text](https://developer.apple.com/documentation/coretext)と、文字や画像を描く[Core Graphics](https://developer.apple.com/documentation/coregraphics)を使う案です。両方ともmacOSとiOSで利用できます。LinuxのPango/Cairo、WindowsのDirectWrite/GDIに相当する部分です。

GTK版の流用も検討しました。[GTKの入力処理](../../../src/gtk4/input.c)にはIBusへの依存があり、[ビルド設定](../../../src/build-config.mk)ではWaylandも探索します。[OpenGL版の文字描画](../../../src/opengl/text_provider.c)にもPangoとFontconfigが必要です。これらの依存を移植する負担とiOSとの共用を考え、Apple標準の描画方式を先に試します。GPUで描画するMetal版の要否は、Core Graphics版の性能を測った後に判断します。

## Ubuntu、GitHub Actions、実機での検証範囲

調査時の[GitHub Actionsの実行環境](../../../.github/workflows/)はすべてUbuntuでした。macOS向けの自動試験は独立したワークフローにまとめました。以下は調査時点で利用できる環境と、移植後に各環境で検証する内容です。

| 実行環境 | 用途 |
| --- | --- |
| 手元のUbuntuと`ubuntu-24.04` | GCCとClangによる開発、サニタイザー検査、既存の回帰試験、ZigによるMac向けクロスビルド |
| `ubuntu-24.04-arm` | Linuxのarm64上で共通コードとNEONの処理を実行。手元ではQEMUでも確認可能 |
| `macos-26` | Apple Silicon上でXcodeとApple SDKを使い、macOS版をビルドして実行。iOS版の試作時にはSimulatorも利用 |
| `macos-26-intel` | Intel Mac向けのビルドと実行。CPUごとの結果を比較 |
| `macos-15` | 旧OSでの動作を確かめる必要がある場合に使用 |

公開リポジトリでは[GitHubの標準ランナー](https://docs.github.com/en/actions/reference/runners/github-hosted-runners)の利用は無料です。ラベルや導入済みの開発環境は変わるため、実装時に[macOSランナーのXcode、SDK、Simulatorの一覧](https://github.com/actions/runner-images/blob/main/images/macos/macos-26-arm64-Readme.md)を確認します。試験結果には実際に使ったOS、CPU、Xcode、SDKの版を残します。

### macOS版で確認すること

| 機能 | Ubuntuで確認すること | GitHub ActionsのmacOSで確認すること | 対話できるMacや実機で確認すること |
| --- | --- | --- | --- |
| core、共通UI、セッション | 制御列、履歴、選択、文字位置、部分送受信、SIMD | Apple Clangで同じ入力を試し、結果を比較 | 共通処理だけなら追加の実機試験は不要 |
| PTYとシェル | Linuxでの起動、通信、サイズ変更、終了 | Darwin上のPTYで子プログラムやzshを起動し、対話、リサイズ、終了を確認 | 端末アプリとして連続操作したときの応答 |
| 文字と画像 | セル幅、文字位置の変換、画像の復号と合成 | Core Textの文字配置、代替フォント、Core Graphicsの画素、外部画像転送 | 実際の表示品質、長時間の連続出力、描画遅延 |
| ウィンドウと表示倍率 | 座標変換、セル境界、再描画範囲 | 画面部品の生成、再配置、破棄、倍率ごとの描画結果 | Retinaと通常の画面の間を移動しながら拡大縮小やサイズ変更 |
| キー、マウス、コピー | 送信バイト列、選択、貼り付けの処理 | 合成イベント、ショートカット、クリップボードの往復 | JIS・USキーボード、修飾キー、トラックパッドの慣性スクロール |
| 日本語入力 | 未確定文字の更新、確定、取消 | 入力イベントと候補位置の計算、確定文字の送信回数 | 日本語IMEの変換、候補ウィンドウの位置、再変換 |
| OSとの連携 | 通知などを許可・拒否する条件 | 通知、リンク、アクセシビリティの呼び出しと結果 | VoiceOverでの読み上げ、スリープからの復帰 |
| 配布用SDK | 公開ヘッダーと共通APIの検査 | 利用側の別プロジェクトからビルド、リンク、起動 | 配布した構成での操作と性能 |

日本語IMEの候補表示などは、遠隔操作できるMacでも確認できる見込みです。物理キーやトラックパッドの操作感、異なる倍率の画面間の移動、入力から表示までの遅れは、該当機器を接続したMacで確かめます。[Windowsの実機試験](../development/testing.md#全体テストを実行する)と同様に、日常の自動試験と実機試験の結果を分けて記録します。

### iOS版を試作する場合

| 項目 | GitHub ActionsのmacOSで確認すること | iPhone・iPadで確認すること |
| --- | --- | --- |
| ビルドと配布 | 端末用とSimulator用のSDKで個別にビルドし、利用側からリンク | 実機用アプリの起動 |
| 表示と通信 | Simulator上で文字、画像、画面サイズ、回転、送受信を確認 | 実際の表示品質と操作中の応答 |
| 入力を提供する場合 | タップ、ドラッグ、未確定文字、キーボード表示時の再配置 | 指での選択、スクロール、日本語変換、外付けキーボード |
| 性能と資源 | 処理量やメモリ使用量の変化を比較 | 描画速度、メモリ不足時の動作、消費電力 |

[Appleが説明するSimulatorと実機の違い](https://developer.apple.com/documentation/xcode/running-your-app-on-simulated-or-physical-devices)を踏まえ、Simulatorでの計測値から実機の応答時間や消費電力を判断しません。

## 実装の進め方と完了条件

macOS版の対象は手順1から6です。iOS向けの手順7と8は、それぞれ着手するかを判断します。各段階で先に試験を追加して失敗を確認し、実装後に同じ試験を通します。コミットと検証記録の単位は各段階です。

### 1　Appleの開発環境で共通ライブラリーを使う

[ビルド設定](../../../src/build-config.mk)ではMakefileを読み込む時点でLinuxのGUI用パッケージを探索します。Ubuntuで`pkg-config`の検索先を空にして`make -n core`を試すと、終了コードは0でも214行の診断が出ました。Apple向けに必要な依存だけを選べるようにし、既存のソース一覧と機能選択を共用します。

[生成規則](../../../tools/codegen/rules.mk)はGNU Makeの複数ターゲットをまとめる記法を使い、[SIMDのビルド規則](../../../src/simd.mk)は`sha256sum`を呼び出します。macOS側で確認が必要なのは、GNU Makeの対応バージョンとハッシュ値の計算方法です。[HomebrewのGNU Make](https://formulae.brew.sh/formula/make)を使う場合のコマンド名は`gmake`です。

[全体試験](../../../tests/suite.mk)にはX11、Wayland、GTK、Wineを使う項目があります。macOSでは共通試験を取り出して実行します。[描画試験](../../../tests/rendering.mk)などのGNUリンカーの`--wrap`指定は、今回のクロスリンクで受け付けられませんでした。関数を差し替えてメモリ確保の失敗などを起こす試験では、Darwinでも同じ失敗を再現する手段を用意します。

完了条件は、両CPUのmacOSランナーでcore、共通UI、セッションをビルドし、調査時の共通12本を実行して合格することです。C99、Objective-C、C++20の利用側から公開ヘッダーも確認します。iOS用のビルドは、手順7に着手する場合の課題です。端末用とSimulator用に分けて試します。

### 2　Mac上のシェルと通信する

[PTYの実装](../../../src/posix/pty.c)には、Linux以外で`pipe()`を使う分岐が既にあります。[セッションの読み取り処理](../../../src/posix/session.c)が切断と判断するのは、読み取り結果が0か`EIO`のときです。維持するのは、読み書きでアプリを待たせない非ブロッキング通信と、子プロセスの起動に失敗した段階を取得する仕組みです。

| 調査で見つかった差 | 一時的な調整と移植時の確認事項 |
| --- | --- |
| `<pty.h>`が見つからない | Darwinでは[Appleの`openpty`の仕様](https://developer.apple.com/library/archive/documentation/System/Conceptual/ManPages_iPhoneOS/man3/openpty.3.html)に従い`<util.h>`を使用。試作では[Apple公開のヘッダー](https://github.com/apple-oss-distributions/Libc/blob/main/include/util.h)を一時ディレクトリから参照 |
| `environ`が未宣言 | [`<crt_externs.h>`](https://github.com/apple-oss-distributions/Libc/blob/main/include/crt_externs.h)の`_NSGetEnviron()`経由で親プロセスの環境を取得 |
| [外部画像の読み取り](../../../src/posix/graphics_transport.c)で`st_mtim`と`st_ctim`が見つからない | `_DARWIN_C_SOURCE`を指定し、[Darwinの`struct stat`](https://github.com/apple-oss-distributions/xnu/blob/main/bsd/sys/stat.h)の`st_mtimespec`と`st_ctimespec`で読み取り前後の時刻を比較 |
| [テストのリンク指定](../../../tests/session.mk)で`-lutil`の探索に失敗 | 試作では指定を外してリンク。Apple SDKで必要なライブラリーを確認し、OSごとに指定 |
| [PTY試験](../../../tests/x11/test_posix_pty.c)で`kill()`が未宣言 | `<signal.h>`を明示してコンパイル |
| [起動失敗の試験](../../../tests/test_posix_spawn.c)が`/proc/self/fd`、`pipe2()`、`--wrap`に依存 | Darwinでも起動失敗と正常起動後の終了値127を区別し、子プロセスや記述子が残らないことを検査 |

端末内に画像を表示するKitty graphicsには、画像データを制御列に含める方法と、ファイルや共有メモリを経由する方法があります。リンク時に検出できない違いがあるのは、共有メモリ経由の転送です。

[送信サンプル](../../../examples/boxrig_emitter/posix/main.c#L314)と[試験用の子プロセス](../../../tests/graphics_child.c#L208)は`shm_open()`で開いた記述子に`write()`で書き込みます。[Appleのカーネルの実装](https://github.com/apple-oss-distributions/xnu/blob/main/bsd/kern/posix_shm.c#L184-L185)ではこの書き込みを受け付けません。また、[共有メモリの割り当てとサイズの取得](https://github.com/apple-oss-distributions/xnu/blob/main/bsd/kern/posix_shm.c#L572-L667)で使う値は、ページ単位で切り上げたサイズです。

送信側は`ftruncate()`で領域を確保し、`mmap()`でメモリに対応付けて書き込む方法を試します。受信側では開始位置とデータ長を指定した場合と省略した場合を調べます。

完了条件は、macOSでPOSIX関連5本に合格し、実際のシェルとの送受信、端末サイズの変更、起動失敗、切断、子プロセスの終了を確認できることです。`boxrig_emitter`を使って画像の直接転送と外部転送を試します。外部転送では許可・拒否に応じた結果と、通常ファイル、一時ファイル、共有メモリの後始末も確認します。

### 3　Core TextとCore Graphicsで端末を画像に描く

この段階の成果物は、ウィンドウを開かずに端末の出力を画像として取り出せる描画器です。Core Textでフォントを選び、文字の並びから描画用の字形を求めます。Core Graphicsで背景、文字、装飾、選択範囲、画像、カーソルを描きます。AppKitやUIKitのオブジェクトは共通の描画器に持ち込みません。

[boxrigの文字配置](../../../include/boxrig/ui/text_layout.h)では、ひとまとまりの文字が占める列とUTF-8のバイト位置を扱います。[Appleの文字列](https://developer.apple.com/documentation/foundation/nsstring)で位置を数える単位はUTF-16の符号単位です。全角文字、結合文字、カラー絵文字、代替フォントを含む行で両者の対応を確かめます。表示中の行と履歴から選択した行には、[共通UIの行解析用API](../../../include/boxrig/ui/view.h#L77)を通じて同じ配置規則を適用します。

双方向テキストの例は、右から左へ書くアラビア語の中に英数字が入る行です。[共通UIの並べ替え処理](../../../src/ui/text_layout.c#L179)は、その深さを示す埋め込みレベルを参照します。Core Textの[右から左へ書くことを示すフラグ](https://developer.apple.com/documentation/coretext/ctrunstatus/righttoleft)だけでは深さを区別できません。必要な情報をどう取得するかを先に試し、文字の表示順、クリックした列、コピーした文字列が対応することを確かめます。

[描画の開始と結果の受理を管理するAPI](../../../include/boxrig/ui/renderer_lifecycle.h)を再利用します。差分描画やスクロールのたびに、変化のない領域まで描き直していないかが検査項目です。表示倍率を変えた場合は、隣り合うセルに隙間や重なりが生じないかを確認します。

完了条件は、macOSランナーで日本語、絵文字、双方向テキスト、Kitty画像を含む画面を生成し、列位置や色、文字の描画範囲を自動判定できることです。差分描画と全体を描き直した結果も比較します。比較用の基準画像を用意する際は、想定どおりに表示されていることを目視で確認します。

### 4　AppKitに端末を組み込み、シェルを操作する

端末の表示先はmacOSの画面部品である`NSView`です。アプリがウィンドウとイベントループを管理し、端末部品には[共通のUIモデル](../../../include/boxrig/ui/view.h)を接続します。表示位置と大きさを決める際は、[AppKitの座標と描画先のピクセル座標](https://developer.apple.com/documentation/appkit/nsview/converttobacking%28_%3A%29-4ra9y)を区別します。

macOS版`boxrig_term`でPTYとセッションの接続に使うのは、[POSIX版の共通処理](../../../examples/boxrig_term/common/posix_application.c)です。シェルの出力を待っている間もウィンドウを操作できるようにします。キーとマウスの操作は`NSEvent`から共通の入力形式へ変換します。

完了条件は、端末を親ビューに配置してzshを起動し、キー入力に応じた出力が画面に現れることです。ウィンドウの大きさを変えたら、表示中の行列数とシェルが認識する端末サイズが一致することを確かめます。端末を閉じた後に子プロセスやイベントの処理が残らないことも完了条件です。この段階から対話操作できるMacの利用を勧めます。

### 5　日本語入力、選択、コピーとOS連携を確かめる

[AppKitのNSTextInputClient](https://developer.apple.com/documentation/appkit/nstextinputclient)を実装し、[未確定文字の表示と確定を扱う共通API](../../../include/boxrig/ui/composition.h)につなぎます。変換中は文字や選択範囲、候補ウィンドウの位置を更新し、確定した文字だけを一度送る方針です。再変換では[アプリが保持する編集文書](../../../include/boxrig/ui/editable.h)と端末への通常入力を区別します。

[現在のコピーと貼り付けのショートカット](../../../src/ui/shortcut.c)はCtrl+Shift+CとCtrl+Shift+Vです。MacではCommand+CとCommand+Vでクリップボードの`NSPasteboard`を操作し、Ctrl+Cは端末へ送ります。Optionキー、マウス選択、ホイール、トラックパッドも対象です。リンクを開く操作と通知はホスト側で扱い、読み上げには`NSAccessibility`を使います。

[既存の共通試験](../../../tests/frontend_component_fixture.h)にmacOS用の接続処理を追加します。これに伴って更新するのは[対応表](../../../tests/frontend_conformance_matrix.def)と[5環境を前提とする検査](../../../tests/test_frontend_conformance.c#L52)です。各項目で共通試験、macOS固有の試験、実機試験、未対応の区別を明記します。

画面操作の自動試験に使うのはXCTestと[XCUIAutomation](https://developer.apple.com/documentation/xcuiautomation)です。macOSランナーでは[画面録画時に権限の確認が出た事例](https://github.com/actions/runner-images/issues/14474)が報告されています。通常の画像判定に使うのは、描画先から直接取り出した画素です。点滅、スクロール、連続出力、リサイズ中の表示は動画に記録し、フレームの順序や残像の有無を検査します。

完了条件は、共通試験とMac固有の入力試験に合格し、変換の取消で文字を送らず、確定や貼り付けで二重送信が起きないことです。Command+Cで選択文字を取り出せることと、Ctrl+Cで子プロセスに割り込みが届くことも別々に確認します。

### 6　Mac実機で操作と性能を確認し、利用側からSDKを試す

Mac実機での試験対象は、前掲の入力機器、IME、画面間移動、VoiceOver、スリープ復帰です。連続出力中のスクロールやリサイズを記録し、入力への応答と描画時間を測ります。Core Graphics版で時間がかかる処理を特定したうえで、Metalによる高速化が必要か判断します。

配布形式の候補は、複数の環境向けに作った静的ライブラリーと公開ヘッダーをまとめられる[XCFramework](https://developer.apple.com/documentation/xcode/creating-a-multiplatform-binary-framework-bundle)です。macOSの両CPUで、boxrigのソースツリーを参照しない利用例をビルドして起動します。iOSも提供する場合は、端末用とSimulator用を別々に作って収録します。

macOS版の完了条件は、実機での操作結果と性能を記録し、SDKを組み込んだ別のアプリでシェルを操作できることです。Ubuntuで[全体試験](../development/testing.md#全体テストを実行する)をログ付きで実行し、macOSの自動試験と合わせて警告や失敗を調べます。手順1から6の結果を各完了条件と照合し、未検証の項目を明記します。iOS版とMetal版の採否はmacOS版の完了条件に含めません。

### 7　任意でiOSの表示と通信を試作する

macOS版の共通ライブラリーと描画器をiOS向けにもビルドできる見通しが立ったら、UIKitの画面部品である`UIView`で端末を表示します。追加の変更は、共通ライブラリーと描画器のビルドで小さく、画面部品への組み込みで中程度と見込んでいます。

[Appleの開発者サポートの説明](https://developer.apple.com/forums/thread/747499)によると、通常のiOSアプリは子プロセスを起動できません。Macと同じ方法でPTYからローカルシェルを起動する機能は対象外です。[セッションの通信路](../../../include/boxrig/session.h#L84)にアプリの読み書きとサイズ変更の処理を登録します。SSHやWebSocketを使うリモート端末、アプリに組み込んだインタープリターのコンソール、ログ表示に利用できます。

完了条件は、iOS SimulatorでMacと同じ端末出力を描き、アプリが用意した通信路で入出力を往復できることです。画面の回転とサイズ変更も試します。共通APIやmacOSの実装を大きく変える必要が生じた場合は、変更が必要な箇所と理由を記録し、iOSに提供する範囲を再検討します。

### 8　任意でiPhone・iPadの入力に対応する

iOS向けの入力機能をどこまで提供するかは、手順7の結果次第です。外付けキーボードへの対応は中程度の作業と見込んでいます。タッチによる選択とスクロールは中程度から大規模、ソフトウェアキーボードと日本語IMEへの対応は大規模になる見込みです。

日本語入力には[UIKitのUITextInput](https://developer.apple.com/documentation/uikit/uitextinput)を使います。UIKitとやり取りする情報は、文字位置と選択範囲、未確定文字、タッチした場所にある文字、カーソルの矩形です。キーボードの表示で端末の表示領域が変わったときは、入力位置を見失わずに操作できるかを確かめます。

完了条件は、採用した入力機能についてSimulatorでの自動試験に合格し、対象とするiPhone・iPadの実機で同じ操作ができることです。日本語の変換、指での選択、外付けキーボードの操作に加え、端末のメモリが不足したときの動作、描画性能、消費電力も実機で確認します。結果と提供範囲を記録し、変更後の全体試験を実行します。

## macOS版の実装と検証の記録

### 実機で確認する前に使えるもの

[macOS用のワークフロー](../../../.github/workflows/macos.yml)の実行環境はApple SiliconとIntelの2種類です。各試験の成果物は14日間保存します。

| 成果物 | 内容 |
| --- | --- |
| `boxrig-macos-26` | Apple Silicon用の`boxrig_term.app`と`boxrig_emitter`、両CPU用のSDK、ライセンス |
| `boxrig-macos-26-intel` | Intel用の同じアプリと送信例、両CPU用のSDK、ライセンス |
| `frames-macos-26`、`frames-macos-26-intel` | 各環境で描画した44フレームを収めた動画`frames.y4m`。10フレーム毎秒で明るさの変化を記録 |

アプリは試験用のアドホック署名で、配布用の署名と公証は行っていません。ビルド時に指定した最小OSはmacOS 14です。動作はmacOS 26.7.3で確認しました。

[AppKit用の公開ヘッダー](../../../include/boxrig/macos.h)で提供する端末部品は、`NSView`の一種である`BoxrigTerminalView`です。端末の状態を持つモデルを渡し、シェルに接続する場合はセッションも渡します。モデルとセッションはアプリが管理し、解放する前にビューの`invalidate`を呼びます。最小の利用例は[SDKの試験用アプリ](../../../tests/macos/sdk_client.m)です。

[描画器](../../../include/boxrig/coregraphics.h)はCore TextとCore Graphicsを使います。基準のフォントは15ポイントのMenloです。足りない字形はシステムの代替フォントで補います。文字の表示順はCore Textが返す字形の並びで決まり、表示位置は端末の論理列に対応します。画像、背景、選択範囲、注釈、カーソル、変換中の文字も同じ座標系です。

サンプルアプリではCommand+CとCommand+Vで選択内容のコピーと貼り付けを行います。Ctrl+Cはシェルに送ります。Optionの役割はキー入力時がAlt、ドラッグ時が矩形選択です。Commandを押しながらリンクをクリックすると、アプリはHTTPとHTTPSのURLだけを開きます。端末からのクリップボード読み取りは拒否します。

端末からの通知と外部の画像転送は初期設定で無効です。通知を許可する場合は`BOXRIG_ALLOW_NOTIFICATIONS=1`、ファイルや共有メモリを使う画像転送を許可する場合は`BOXRIG_ALLOW_GRAPHICS_EXTERNAL=1`を指定します。試験では通知先を差し替えて、許可と拒否の判断や通知の内容を確認します。

### Macでのビルドと起動

必要なツールはXcodeとGNU Makeです。リポジトリのルートで次のコマンドを実行します。

```sh
git submodule update --init deps/utf8proc deps/zlib deps/libpng
gmake -j3 native
build/boxrig_term.app/Contents/MacOS/boxrig_term -- /bin/zsh -f
```

アプリ内のシェルで`stty size`を実行したときに表示されるのは、現在の行数と列数です。`exit`で閉じます。送信例と組み合わせる手順は次のとおりです。

```sh
build/boxrig_emitter/posix/boxrig_emitter --list
gmake test-p2-macos-input
gmake test-p2-macos-input MAC_INPUT_CASE=input-mouse
```

最初のコマンドが試験名の一覧を表示し、続く2行が試験を起動します。指定を省いたときの試験は`input-ime-commit`です。「日本」と変換して確定し、Enterを押して、文字のUTF-8バイト列と改行がそれぞれ一度だけ届くか確認します。`frontend-ime-preedit`では変換中の表示、`input-paste`では貼り付けた内容、`input-focus`ではウィンドウを切り替えたときの通知を確認します。

SDKの設定ファイルを生成するために必要なツールはNode.jsとnpmです。画面操作の試験では[XcodeGen](https://github.com/yonaskolb/XcodeGen)で試験用のXcodeプロジェクトを生成します。

```sh
gmake -j3 test
npm ci --ignore-scripts --prefix tools/codegen
gmake -j3 test-macos-sdk macos-package test-macos-ui
```

`build/boxrig-macos.zip`に入る`Boxrig.xcframework`は、arm64とx86_64を含む静的ライブラリーと、ビルド時の機能設定を反映した公開ヘッダーをまとめたものです。組み込み先のXcodeプロジェクトでは[試験用の設定](../../../tests/macos/project.yml)と同様にリンクします。

### 実装後の自動試験と完了条件の照合

[作業ブランチの727d63b](https://github.com/kekyo/boxrig/tree/727d63b)で[macOSの試験](https://github.com/kekyo/boxrig/actions/runs/51872173799)を実行しました。2026年12月26日、両CPUともmacOS 26.7.3、Xcode 26.6、macOS SDK 26.5です。両ジョブが合格し、コンパイル警告はありませんでした。

| 手順 | 確認した結果 |
| --- | --- |
| 1　共通ライブラリー | [macOS用の試験](../../../tests/macos/rules.mk)で共通37本が合格。公開ヘッダー31本をそれぞれC99、Objective-C、C++20で単独コンパイル |
| 2　PTY | POSIX試験6本が合格。zshの起動、サイズ変更、起動失敗、切断、子プロセスの終了を確認。Kitty画像の直接転送と外部転送、許可・拒否、ファイルと共有メモリの後始末も合格 |
| 3　描画 | [1倍と2倍の描画試験](../../../tests/macos/test_renderer.c)で日本語、結合文字、カラー絵文字、双方向テキスト、注釈、カーソル、画像の位置と色を確認。差分描画は全体描画と一致。同じ画像を複数箇所で共有し、削除後に描画用の画素を解放することも確認 |
| 4　アプリ | [XCTest](../../../tests/macos/TerminalUITests.m)で実際のウィンドウに入力し、zshの応答をアクセシビリティ経由で読み取り、Command+Wで終了。終了コードの引き渡しも[別の試験](../../../tests/macos/app.sh)で確認 |
| 5　入力とOS連携 | [画面部品の試験](../../../tests/macos/test_view.m)で未確定文字の座標と選択、取消時の送信ゼロ、確定と大きな貼り付けの重複なしを確認。Command+C、履歴に移った双方向テキストのコピー、リンク、フォーカスの切り替えも合格。通知は[試験用の送信先](../../../tests/macos/test_notification.m)で確認 |
| 6　SDK | [別ディレクトリの利用例](../../../tests/macos/sdk.sh)を両CPUでビルドし、シェルの応答、9行41列へのサイズ変更、Ctrl+Cによる割り込みと子プロセスの回収を確認。実機の操作と性能は未確認 |

Ubuntuでは、macOSの両CPU向けに共通37本とPOSIX試験6本をZig 0.15.2でリンクしました。Zigに含まれない`util.h`は[Appleが公開するヘッダー](https://github.com/apple-oss-distributions/Libc/blob/main/include/util.h)を作業用ディレクトリに置きました。3言語で単独コンパイルできたのは、Appleのフレームワークを使う2本を除く29本です。UbuntuのGCCで共通37本を実行して合格しています。

動画は描画先から直接記録し、点滅の切り替わり、スクロールと連続出力の行順、幅を変えた後の残像を調べました。両CPUの動画ファイルはバイト単位で一致しました。最初の試験で幅を狭めると空行が入ったのは、行末まで背景色を指定した空白が折り返されたためです。[端末の折り返し規則](../../../src/core/screen.c)を確認し、行順の目印に使うセルだけに背景色を付けて検査しました。

Intelのランナーでは、[HomebrewでのXcodeGenの準備](https://github.com/kekyo/boxrig/actions/runs/51864631889)に約8分かかりました。ワークフローでは[公式の配布物](https://github.com/yonaskolb/XcodeGen/releases/tag/2.49.1)をチェックサムで照合して使います。また、[アプリ全体の情報取得で一度タイムアウト](https://github.com/kekyo/boxrig/actions/runs/51865963535)したため、閉じる操作の送信先を入力に使った端末ビューに統一しました。Intelではイベント送信前のXCTestの確認に1回約60秒かかっています。試験全体の時間から端末の応答速度は判断できません。

### Ubuntuの全体試験

2026年12月26日9時39分48秒から10時48分44秒まで、`make -j1 -k test`を実行しました。`CPPCHECK`に指定したのは、作業ディレクトリに展開したCppcheck 2.13.0です。[終了コードは0、所要時間は68分56秒](../../../artifacts/plan44/full.status)でした。コンパイル警告とサニタイザーの検出はありません。公開APIの監査は75ヘッダーの1,110項目、[フロントエンドの対応表](../../../tests/frontend_conformance_matrix.def)は6環境の53項目で合格しました。

初回は試験中にビルド設定を更新したため、OpenGLの試験用ファイルが再ビルドを要する状態になりました。再実行時には[LinuxとWindowsのヘッダー検査](../../../tests/headers/check.sh)がApple SDK用のヘッダーまで読み込み、コンパイルできませんでした。`coregraphics.h`と`macos.h`はApple SDKで単独検査するように分類し、両環境のヘッダー検査に合格してから全体を再実行しました。

[全体ログ](../../../artifacts/plan44/full.log)の`FAIL sample probe`は、[解放順序を誤った場合の試験](../../../tests/test_frontend_sample_probe.c#L202)で子プロセスが出力した7行です。いずれも親プロセスが想定した終了コード97を確認しました。[plan43の記録](plan43-annotations-and-osc8.md#全体試験と完了条件の確認)と比べ、実行環境に依存する`SKIP`は35件すべて同じ内容でした。仮想画面のEGL、キーボード定義、Westonでのキーボード取得、デスクトップポータルのマウントに関する診断件数も同じです。

SDKの設定を生成するツールでは、[Viteの開発サーバーに対する勧告](https://github.com/advisories/GHSA-p4f5-76q4-ffq7)に該当した8.3.6を8.3.7に更新しました。生成処理の試験4件に合格し、`npm audit`の指摘は0件です。

手順1から5の自動試験と、手順6のうち両CPUでのSDKの組み込み試験とUbuntuの全体試験が完了しました。次の実機確認を終えるまでは、macOS版の操作と性能の評価を保留します。

### 実機で確認する項目

| 操作 | 記録する結果 |
| --- | --- |
| 日本語IMEで変換、文節の変更、候補の選択、確定と取消 | 未確定文字と候補の位置、送信された文字、重複や欠落。端末の履歴は編集文書として再変換できないため、未確定範囲と区別する |
| JIS・US配列で修飾キーを組み合わせ、選択してコピーする | 送信キー、コピーした文字列、ショートカットとの競合 |
| マウスとトラックパッドで履歴をスクロールする | 方向、移動量、慣性、マウス入力を要求するアプリでの動作 |
| 倍率の異なるディスプレイを移動してウィンドウの大きさを変える | 文字の鮮明さ、セルの隙間、カーソル、候補の位置、シェルの行列数 |
| 通知の許可と拒否、リンクの起動、VoiceOver、スリープと復帰を試す | OSの表示と読み上げ、復帰後の入力、シェルとの通信、点滅の再開 |
| 連続出力中にスクロール、キー入力、サイズ変更を行う | Macの機種、OS、倍率、行列数、動画、入力から画面更新までの遅れ、描画時間。描画行数と画像転送量は`boxrig_coregraphics_get_counters`で取得できる |

Metalを使うかどうかは測定結果を基に判断します。iOSに関する手順7と8には着手していません。
