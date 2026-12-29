<p align="center">
  <a href="README.md">English</a> | 日本語 | <a href="README.zh-CN.md">简体中文</a> | <a href="TESTING.md">テスト手順</a> | <a href="NOTICE.md">クレジット</a>
</p>

<h1 align="center">Vibe Mic 2S</h1>

<p align="center">
  DJI Mic Mini 2S の USB 接続時に、送信機のボタン操作を macOS の任意のショートカットへ割り当てるメニューバーアプリです。
</p>

<p align="center"><strong><a href="https://github.com/moio-studio/dji-vibe-mic-2s/releases/download/v0.1.0/Vibe-Mic-2S-0.1.0-macOS-arm64-adhoc.zip">v0.1.0 をダウンロード（Apple silicon / アドホック署名）</a></strong> <sub> macOS 26 以降 | <a href="https://github.com/moio-studio/dji-vibe-mic-2s/releases/tag/v0.1.0">リリースノート</a> | <a href="#コード署名と-macos-の権限更新再ビルド時">署名・権限について</a></sub></p>

<p align="center">
  <img src="https://img.shields.io/badge/Vibe_Mic_2S-0.1.0-ef8118" alt="Vibe Mic 2S 0.1.0">
  <img src="https://img.shields.io/badge/macOS-26%2B-26282b" alt="macOS 26 以降">
  <img src="https://img.shields.io/badge/USB_PID-4015_%7C_4115-26282b" alt="USB PID 0x4015 および 0x4115">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-26282b" alt="MIT ライセンス"></a>
</p>

> [!IMPORTANT]
> **謝辞・ベースプロジェクト**
> - [**JosssphZhou/dji-vibe-mic**](https://github.com/JosssphZhou/dji-vibe-mic)（Vibe Mic 3）からのフォーク
> - [**Misakago/dji-vibe-mic**](https://github.com/Misakago/dji-vibe-mic)（DJI Mic Mini）を土台に開発
> - テレメトリ解析ヘッダは [**SanMurakami/mic3-bridge**](https://github.com/SanMurakami/mic3-bridge) を利用
> - Mic Mini 2S の USB PID 情報は [**Misakago/dji-vibe-mic PR #1**](https://github.com/Misakago/dji-vibe-mic/pull/1)（`taka-stack`）、[**qubik89/MicControl-APP**](https://github.com/qubik89/MicControl-APP)、[**usokawa/dji-mic-mo**](https://github.com/usokawa/dji-mic-mo) を参照
>
> 各プロジェクトの著作権表示およびライセンス文書は [LICENSE](LICENSE)、[NOTICE.md](NOTICE.md)、`Licenses/` にそのまま保持しています。

> [!NOTE]
> **実機動作確認状況（v0.1.0）:**
> - **動作確認済み（DJI Mic Mini 2S / `0x2ca3:0x4015`）:** リンクボタン単押し（`Fn`）は実機で動作を確認済みです。
> - **検証中（初期設定はオフ）:** 電源ボタン単押し（`Return`）・2 回押し（`⌘Z`）は Interface 4 Alt 1（`0x84`/`0x04`）経由で動作します。DJI Mimo でループ録音・低電力時自動録音・起動時自動録音をオフにする必要はありません（送信機のボタン操作が有効であればそのまま利用できます）。緩和後の実機確認を進めていますので、`0x4015` / `0x4115` の検証レポートは [Issues](https://github.com/moio-studio/dji-vibe-mic-2s/issues) で歓迎します。

<p align="center">
  <img src="docs/images/settings-ja.png" width="800" alt="Vibe Mic 2S の日本語オフラインプレビュー画面。回転可能な送信機モデル、English/日本語/中文切替、3 つのショートカット設定を表示。">
</p>

## 主な機能

| 送信機の操作 | 初期ショートカット | 補足 |
| --- | --- | --- |
| リンクボタン単押し | `Fn` / `Fn ×2` | **実機確認済み（`0x2ca3:0x4015`、`0x4115` も照合対象）。** 初期設定オン。ボタンを離した時点で送信します。**`fn ×2`** チップ（またはショートカット登録時に Fn を 2 回押し）で **macOS 標準の音声入力** に対応できます。**2 回押しは無線モード（Bluetooth / 受信機）の切替に使用されるため、割り当てません。** |
| 電源ボタン単押し | `Return` | **検証中（初期設定オフ）。** 現在 2S 実機では本体録音が開始されます（`unsafeSettings` 調査中）。 |
| 電源ボタン 2 回押し | `⌘Z` | **検証中（初期設定オフ）。** `mic3-bridge` 由来のテレメトリを利用（2S 調査継続中）。 |

- **2 種類の 2S USB PID に対応:** `IOUSBHostDevice` の列挙と `IOHIDManagerSetDeviceMatchingMultiple` の両方で `0x2ca3:0x4015`（2ch）および `0x2ca3:0x4115`（4ch / クアドラフォニックモード）に対応しています。`0x4015` と `0x4115` が同時に接続された場合を含め、受信機は 1 台のみ許可する安全制約を維持します。
- **USB HID のみでの動作:** 電源ボタンの 2 項目をオフにすると、テレメトリ処理を起動せずリンクボタン単押し `Fn` だけで動作します。Mic 3 のテレメトリ仕様が 2S と異なる場合でも基本操作を利用できます。
- **ショートカット変更と言語切替:** 各ショートカットをクリックして新しいキーを登録できます（`Esc` でキャンセル）。ウィンドウ上部またはメニューバーから **English** / **日本語** / **中文** を即座に切り替えられます。
- **既存アプリとの競合回避:** `dji-vibe-mic`、`Vibe Mic 3`、`Mic3 Power` が起動している間は自動的に一時停止します。
- **フォーカス・修飾キーの保護:** アクセシビリティでフォーカス状態を確認してからキーを送信し、テキスト入力欄以外やパスワード入力欄への `Return` 送信を抑制します。録音ファイルの削除は行いません。

## ソースからビルドする

Apple silicon 向け配布アーカイブ: [**Vibe-Mic-2S-0.1.0-macOS-arm64-adhoc.zip**](https://github.com/moio-studio/dji-vibe-mic-2s/releases/download/v0.1.0/Vibe-Mic-2S-0.1.0-macOS-arm64-adhoc.zip)（**アドホック署名**・未公証。[コード署名と macOS の権限](#コード署名と-macos-の権限更新再ビルド時) を参照してください）。

ソースからビルドする場合は macOS 26 以降と Xcode Command Line Tools が必要です。

```sh
git clone https://github.com/moio-studio/dji-vibe-mic-2s.git
cd dji-vibe-mic-2s
./test.sh
./build.sh
```

`Dependencies/libusb-1.0.30.tar.bz2` の SHA-256 を検証したうえで `libusb`、`RemoteCore`、C++ ブリッジ、Swift アプリをビルドし、以下のアドホック署名済みアプリを生成します。

```text
.build/Vibe Mic 2S.app
```

別の `libusb` を使用する場合は、ビルド前に `LIBUSB_PREFIX` に `include/` と `lib/` を含むディレクトリを指定してください。

### オフラインプレビューで確認する

実機を接続せず、権限や USB・キーボード出力にも触れずに UI や 3 言語切替を試せます。

```sh
".build/Vibe Mic 2S.app/Contents/MacOS/VibeMic2S" --preview
```

### セルフテストを実行する

```sh
".build/Vibe Mic 2S.app/Contents/MacOS/VibeMic2S" --self-test
```

オフライン検証と DJI Mic Mini 2S 実機での確認項目は [TESTING.md](TESTING.md) を参照してください。

## コード署名と macOS の権限（更新・再ビルド時）

Vibe Mic 2S は現在 **アドホック署名**（`-`）でビルドされており、有料の Apple Developer ID による署名・公証は行っていません。

macOS はアドホック署名アプリの権限をバイナリのハッシュに紐づけて管理するため、新しいバージョンへ更新したりソースから再ビルドしたりすると、以前許可した権限が無効になることがあります。更新・再ビルド後は次の手順で権限を付け直してください。

1. **システム設定 → プライバシーとセキュリティ** から **アクセシビリティ** と **入力監視** を開きます。
2. 古い **Vibe Mic 2S** の項目を選んで **`-`** で削除し、新しい **Vibe Mic 2S.app** を追加します（または一度オフにしてからオンに戻します）。
3. **Vibe Mic 2S** を終了して起動し直します。

> [!TIP]
> **ローカルで頻繁に再ビルドする方向け:** キーチェーンアクセスの「証明書アシスタント → 証明書を作成…」（種類: コード署名）で無料の自己署名証明書を作成し、次のように指定してビルドできます。
> ```sh
> CODESIGN_IDENTITY="作成した証明書名" ./build.sh
> ```
> 同じ証明書で署名し続けると、再ビルドしてもアクセシビリティや入力監視の権限が維持されやすくなります。

## ライセンス

MIT ライセンス（[LICENSE](LICENSE)）。サードパーティ表記と元のライセンスファイルは [NOTICE.md](NOTICE.md) および `Licenses/` を参照してください。本プロジェクトは DJI と公式な関係はありません。
