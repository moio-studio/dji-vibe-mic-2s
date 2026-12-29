<p align="center">
  English | <a href="README.ja.md">日本語</a> | <a href="README.zh-CN.md">简体中文</a> | <a href="TESTING.md">Testing</a> | <a href="NOTICE.md">Credits</a>
</p>

<h1 align="center">Vibe Mic 2S</h1>

<p align="center">
  A macOS menu bar utility that maps DJI Mic Mini 2S transmitter button presses to customizable shortcuts over USB.
</p>

<p align="center"><strong><a href="https://github.com/moio-studio/dji-vibe-mic-2s/releases/download/v0.1.0/Vibe-Mic-2S-0.1.0-macOS-arm64-adhoc.zip">Download v0.1.0 for Mac (Apple silicon, ad-hoc signed)</a></strong> <sub> macOS 26+ | <a href="https://github.com/moio-studio/dji-vibe-mic-2s/releases/tag/v0.1.0">Release notes</a> | <a href="#code-signing--macos-permissions-updating--rebuilding">Signing &amp; permissions note</a></sub></p>

<p align="center">
  <img src="https://img.shields.io/badge/Vibe_Mic_2S-0.1.0-ef8118" alt="Vibe Mic 2S 0.1.0">
  <img src="https://img.shields.io/badge/macOS-26%2B-26282b" alt="macOS 26 and later">
  <img src="https://img.shields.io/badge/USB_PID-4015_%7C_4115-26282b" alt="USB PID 0x4015 and 0x4115">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-26282b" alt="MIT license"></a>
</p>

> [!IMPORTANT]
> **Credits & Upstream Projects**
> - Forked from [**JosssphZhou/dji-vibe-mic**](https://github.com/JosssphZhou/dji-vibe-mic) (Vibe Mic 3)
> - Built on [**Misakago/dji-vibe-mic**](https://github.com/Misakago/dji-vibe-mic) (DJI Mic Mini)
> - Telemetry parsers from [**SanMurakami/mic3-bridge**](https://github.com/SanMurakami/mic3-bridge)
> - Mic Mini 2S USB PID references from [**Misakago/dji-vibe-mic PR #1**](https://github.com/Misakago/dji-vibe-mic/pull/1) (`taka-stack`), [**qubik89/MicControl-APP**](https://github.com/qubik89/MicControl-APP), and [**usokawa/dji-mic-mo**](https://github.com/usokawa/dji-mic-mo)
>
> All upstream copyright notices and license files are preserved in [LICENSE](LICENSE), [NOTICE.md](NOTICE.md), and `Licenses/`.

> [!NOTE]
> **Hardware status (v0.1.0):**
> - **Verified on real DJI Mic Mini 2S (`0x2ca3:0x4015`):** Link button single-tap (`Fn`) over USB HID works on real hardware.
> - **Experimental (off by default):** Power button single-tap (`Return`) and double-tap (`⌘Z`) work over Interface 4 Alt 1 (`0x84`/`0x04`). You do **not** need to disable loop recording, low-power auto-recording, or startup auto-recording in DJI Mimo—just keep the transmitter button controls enabled. Real-hardware testing of the relaxed 2S safety rules is in progress; reports for `0x4015` / `0x4115` are welcome in [Issues](https://github.com/moio-studio/dji-vibe-mic-2s/issues).

<p align="center">
  <img src="docs/images/settings-en.png" width="800" alt="Vibe Mic 2S offline preview window in English showing the rotatable transmitter model, English/日本語/中文 switcher, and three configurable shortcut rows.">
</p>

## Features

| Transmitter gesture | Default shortcut | Notes |
| --- | --- | --- |
| Tap Link | `Fn` / `Fn ×2` | **Hardware-verified on `0x2ca3:0x4015`** (`0x4115` also matched). Enabled by default; fires on release over USB HID. Click the **`fn ×2`** chip (or tap `Fn` twice in the shortcut recorder) for **macOS built-in Dictation**. **Double-tap Link is intentionally never mapped** because double-pressing it on Mic Mini 2S switches wireless mode (Bluetooth / Receiver). |
| Tap Power | `Return` | **Experimental (off by default).** Currently starts internal recording on 2S (`unsafeSettings` under investigation). |
| Double-tap Power | `⌘Z` | **Experimental (off by default).** Uses DUML telemetry inherited from `mic3-bridge` (2S investigation ongoing). |

- **Supports both Mic Mini 2S USB PIDs:** Enumerates `IOUSBHostDevice` and matches `IOHIDManager` with `IOHIDManagerSetDeviceMatchingMultiple` for both `0x2ca3:0x4015` (2-channel) and `0x2ca3:0x4115` (4-channel / quadraphonic mode), while enforcing a strict single-receiver rule (even if one `0x4015` and one `0x4115` are connected together).
- **Pure USB HID mode:** Turn off both Power toggles to use Link-button single-tap `Fn` purely over USB HID without starting the telemetry loop. This works even if Mic 3 telemetry differs on 2S hardware.
- **Customizable shortcuts & live language switching:** Click any shortcut pill to record a new key combination (or `Esc` to cancel). Switch live between **English**, **日本語**, and **中文** in the window header or menu bar.
- **Safe coexistence:** Automatically pauses if `dji-vibe-mic`, `Vibe Mic 3`, or `Mic3 Power` is running.
- **Focus & modifier safety:** Checks Accessibility focus before posting shortcuts, avoids posting `Return` outside verified text inputs or in secure fields, and never deletes recordings.

## Build from Source

Prebuilt Apple silicon archive: [**Vibe-Mic-2S-0.1.0-macOS-arm64-adhoc.zip**](https://github.com/moio-studio/dji-vibe-mic-2s/releases/download/v0.1.0/Vibe-Mic-2S-0.1.0-macOS-arm64-adhoc.zip) (**ad-hoc signed**, not notarized—see [Code Signing & macOS Permissions](#code-signing--macos-permissions-updating--rebuilding)).

To build from source, you need macOS 26+ with Xcode Command Line Tools:

```sh
git clone https://github.com/moio-studio/dji-vibe-mic-2s.git
cd dji-vibe-mic-2s
./test.sh
./build.sh
```

The script verifies the SHA-256 of the bundled `Dependencies/libusb-1.0.30.tar.bz2` archive, builds a replaceable `libusb`, compiles `RemoteCore`, the C++ bridge, and the Swift app, and outputs an ad-hoc signed bundle at:

```text
.build/Vibe Mic 2S.app
```

To use a custom `libusb` installation instead of the bundled source archive, set `LIBUSB_PREFIX` to a prefix containing `include/` and `lib/` before running `./build.sh`.

### Run the Offline Preview

Explore the UI, rotatable Metal transmitter model, shortcut editor, and 3-language switcher without connecting hardware or touching permissions:

```sh
".build/Vibe Mic 2S.app/Contents/MacOS/VibeMic2S" --preview
```

### Run the Self-Test

```sh
".build/Vibe Mic 2S.app/Contents/MacOS/VibeMic2S" --self-test
```

See [TESTING.md](TESTING.md) for the full offline and DJI Mic Mini 2S hardware verification checklist.

## Code Signing & macOS Permissions (Updating / Rebuilding)

Vibe Mic 2S is currently **ad-hoc signed** (`-`) and is not signed or notarized with a paid Apple Developer ID.

Because macOS ties ad-hoc permissions to the exact binary hash, updating to a new release or rebuilding from source can invalidate previously granted permissions. After updating or rebuilding:

1. Open **System Settings → Privacy & Security → Accessibility** and **Input Monitoring**.
2. Select the old **Vibe Mic 2S** entry and click **`-`** to remove it, then add the new **Vibe Mic 2S.app** (or toggle the existing entry **OFF** and back **ON**).
3. Quit and relaunch **Vibe Mic 2S**.

> [!TIP]
> **Optional tip for local builders:** If you rebuild frequently on your own Mac, you can create a free self-signed **Code Signing** certificate in **Keychain Access** (Certificate Assistant → Create a Certificate…, Certificate Type: Code Signing) and build with:
> ```sh
> CODESIGN_IDENTITY="Your Cert Name" ./build.sh
> ```
> Signing with the same local certificate lets macOS preserve your Accessibility and Input Monitoring permissions across rebuilds.

## License

MIT — see [LICENSE](LICENSE). Third-party notices and preserved upstream licenses are in [NOTICE.md](NOTICE.md) and `Licenses/`. Not affiliated with or endorsed by DJI.
