<p align="center">
  <a href="README.md">English</a> | 日本語 | <a href="README.zh-CN.md">简体中文</a> | <a href="TESTING.md">テスト手順</a> | <a href="NOTICE.md">クレジット</a>
</p>

<h1 align="center">Vibe Mic 2S</h1>

<p align="center">
  DJI Mic Mini 2S の USB 接続時に、送信機のボタン操作を macOS の任意のショートカットへ割り当てるメニューバーアプリです。
</p>

<p align="center"><strong><a href="https://github.com/moio-studio/dji-vibe-mic-2s/releases/download/v1.0.0/Vibe-Mic-2S-1.0.0-macOS-arm64-adhoc.zip">v1.0.0 をダウンロード（Apple silicon / アドホック署名）</a></strong> <sub> macOS 26 以降 | <a href="https://github.com/moio-studio/dji-vibe-mic-2s/releases/tag/v1.0.0">リリースノート</a> | <a href="#コード署名と-macos-の権限更新再ビルド時">署名・権限について</a></sub></p>

<p align="center">
  <img src="https://img.shields.io/badge/Vibe_Mic_2S-1.0.0-ef8118" alt="Vibe Mic 2S 1.0.0">
  <img src="https://img.shields.io/badge/macOS-26%2B-26282b" alt="macOS 26 以降">
  <img src="https://img.shields.io/badge/USB_PID-4015_%7C_4115-26282b" alt="USB PID 0x4015 および 0x4115">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-26282b" alt="MIT ライセンス"></a>
</p>

> [!IMPORTANT]
> **謝辞・ベースプロジェクト**
> - [**JosssphZhou/dji-vibe-mic**](https://github.com/JosssphZhou/dji-vibe-mic)（Vibe Mic 3）からのフォーク
> - [**Misakago/dji-vibe-mic**](https://github.com/Misakago/dji-vibe-mic)（DJI Mic Mini）を土台に開発
> - テレメトリ解析ヘッダは [**SanMurakami/mic3-bridge**](https://github.com/SanMurakami/mic3-bridge) を利用
> - Mic Mini 2S の USB PID・プロトコル情報は [**Misakago/dji-vibe-mic PR #1**](https://github.com/Misakago/dji-vibe-mic/pull/1)（`taka-stack`）、[**qubik89/MicControl-APP**](https://github.com/qubik89/MicControl-APP)、[**usokawa/dji-mic-mo**](https://github.com/usokawa/dji-mic-mo) を参照
>
> 各プロジェクトの著作権表示およびライセンス文書は [LICENSE](LICENSE)、[NOTICE.md](NOTICE.md)、`Licenses/` にそのまま保持しています。

> [!NOTE]
> **必要な環境:** **DJI Mic Mini 2S の USB 受信機（RX）を USB-C で Mac に接続**して使用します。3 つのジェスチャーはすべて **DJI Mic Mini 2S 実機（`0x2ca3:0x4015` / fw `10.00.03.02`）で動作確認済み**です。ループ録音や自動録音をオフにする必要はありません。`0x2ca3:0x4115`（4ch モード）にも照合対応しており、[Issues](https://github.com/moio-studio/dji-vibe-mic-2s/issues) での実機レポートを歓迎します。

<p align="center">
  <img src="docs/images/settings-ja.png" width="800" alt="Vibe Mic 2S v1.0.0 の日本語オフラインプレビュー画面。回転可能な送信機モデル、English/日本語/中文切替、fn ×2 チップ、全 3 ショートカット有効状態を表示。">
</p>

## ボタン操作と 2S 本来の挙動

| 送信機の操作 | 2S 本来の挙動 | Vibe Mic 2S の割当 | 状態 |
| --- | --- | --- | --- |
| リンクボタン 1 回押し | Consumer HID 入力（`0xe9`/`0xea`） | **`Fn`** / **`Fn ×2`**（macOS 音声入力） | 実機確認済み（`0x4015`） |
| リンクボタン 2 回押し | 無線モード切替（Bluetooth / 受信機） | 意図的に未割当 | ハードウェア操作を優先 |
| リンクボタン長押し | ペアリング | 未割当 | ハードウェア操作を優先 |
| 電源ボタン 1 回押し | 本体録音開始（自動で停止復元） | **`Return`** | 実機確認済み（`0x4015`） |
| 電源ボタン 2 回押し | ノイズキャンセリング切替（自動で復元） | **`⌘Z`** | 実機確認済み（`0x4015`） |
| 電源ボタン長押し | 電源オン / オフ | 未割当 | ハードウェア操作を優先 |

## USB 受信機（RX）と Bluetooth 直結の違い

| 接続方法 | 音質・遅延 | ボタン制御 | 送信機スロット | 状態 |
| --- | --- | --- | --- | --- |
| **USB 受信機（USB-C）** | 高音質・低遅延の USB オーディオ | 実機確認済み USB HID + USB Bulk（`0x84`/`0x04`） | 最大 4 台 | **対応・推奨** |
| Bluetooth 直結 | macOS では HFP 音声プロファイルに劣化 | BLE 専用プロトコル | 1 台 | v1.0.0 非対応 |

## 主な機能

- **3 操作すべて初期設定で有効:** リンク単押し（`Fn`、**`fn ×2`** チップまたは録音時に Fn 2 回押しで **macOS 標準の音声入力**）、電源単押し（`Return`）、電源 2 回押し（`⌘Z`）。
- **DJI Mimo の設定変更は不要:** ループ録音・低電力時自動録音・起動時自動録音はオンのままで問題ありません（送信機のボタン操作を有効にしておけば動作します）。
- **2 種類の 2S USB PID に対応:** `IOUSBHostDevice` 列挙と `IOHIDManagerSetDeviceMatchingMultiple` で `0x2ca3:0x4015`（2ch）および `0x2ca3:0x4115`（4ch / クアドラフォニック）に対応し、受信機 1 台のみの安全制約を維持します。
- **リアルタイムの入力フィードバック:** 実機でボタンを押すと 3D モデルが即座に反応し、直前の操作と時刻を表示します（Vibe Mic 2S 自身を選択中でキー送信をスキップした場合も表示）。
- **全ショートカット共通の安全判定:** アクセシビリティ許可・安全入力でないこと・Vibe Mic 2S 以外が前面・物理修飾キー未押下・前面アプリが安定していることのみを確認し、Electron / Chromium 系アプリでも確実に送信します。
- **English / 日本語 / 中文の即時切替**および `dji-vibe-mic` / `Vibe Mic 3` / `Mic3 Power` との競合回避に対応。

> [!IMPORTANT]
> 録音を残したい場合は、事前に監視を一時停止してください。電源ボタン単押しは一時的に録音を開始してから停止コマンドを送信するため、短い録音ファイルが残る場合があります。本アプリは録音ファイルを削除しません。

## インストール / ソースからビルド

Apple silicon 向け配布アーカイブ: [**Vibe-Mic-2S-1.0.0-macOS-arm64-adhoc.zip**](https://github.com/moio-studio/dji-vibe-mic-2s/releases/download/v1.0.0/Vibe-Mic-2S-1.0.0-macOS-arm64-adhoc.zip)（**アドホック署名**・未公証。[コード署名と macOS の権限](#コード署名と-macos-の権限更新再ビルド時) を参照してください）。

ソースからビルドする場合は macOS 26 以降と Xcode Command Line Tools が必要です。

```sh
git clone https://github.com/moio-studio/dji-vibe-mic-2s.git
cd dji-vibe-mic-2s
./test.sh
./build.sh
```

`Dependencies/libusb-1.0.30.tar.bz2` の SHA-256 を検証したうえで `libusb`、`RemoteCore`、C++ ブリッジ、Swift アプリをビルドし、`.build/Vibe Mic 2S.app` を生成します。別の `libusb` を使う場合は、ビルド前に `LIBUSB_PREFIX` に `include/` と `lib/` を含むディレクトリを指定してください。

### オフラインプレビュー / セルフテスト

```sh
".build/Vibe Mic 2S.app/Contents/MacOS/VibeMic2S" --preview
".build/Vibe Mic 2S.app/Contents/MacOS/VibeMic2S" --self-test
```

オフライン検証と実機確認項目は [TESTING.md](TESTING.md) を参照してください。

## コード署名と macOS の権限（更新・再ビルド時）

Vibe Mic 2S は現在 **アドホック署名**（`-`）でビルドされており、有料の Apple Developer ID による署名・公証は行っていません。

macOS はアドホック署名アプリの権限をバイナリのハッシュに紐づけて管理するため、新しいバージョンへ更新したりソースから再ビルドしたりすると、以前許可した権限が無効になることがあります。更新・再ビルド後は次の手順で権限を付け直してください。

1. **システム設定 → プライバシーとセキュリティ** から **アクセシビリティ** と **入力監視** を開きます。
2. **「アクセシビリティ」と「入力監視」の両方で**、古い **Vibe Mic 2S** の項目を選択して **`-`** で削除し、**`+`** ボタン（またはドラッグ＆ドロップ）で新しい **Vibe Mic 2S.app** を追加し直してください。スイッチのオン／オフ切り替えだけでは更新後のアドホック署名に反映されません。
3. **Vibe Mic 2S** を終了して起動し直します。

> [!TIP]
> **ローカルで頻繁に再ビルドする方向け:** キーチェーンアクセスの「証明書アシスタント → 証明書を作成…」（種類: コード署名）で無料の自己署名証明書を作成し、次のように指定してビルドできます。
> ```sh
> CODESIGN_IDENTITY="作成した証明書名" ./build.sh
> ```
> 同じ証明書で署名し続けると、再ビルドしてもアクセシビリティや入力監視の権限が維持されやすくなります。

## ライセンス

MIT ライセンス（[LICENSE](LICENSE)）。サードパーティ表記と元のライセンスファイルは [NOTICE.md](NOTICE.md) および `Licenses/` を参照してください。本プロジェクトは DJI と公式な関係はありません。
