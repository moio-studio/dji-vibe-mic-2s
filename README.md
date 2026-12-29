<p align="center">
  English | <a href="README.ja.md">日本語</a> | <a href="README.zh-CN.md">简体中文</a> | <a href="TESTING.md">Testing</a> | <a href="NOTICE.md">Credits</a>
</p>

<h1 align="center">Vibe Mic 2S</h1>

<p align="center">
  A macOS menu bar utility that maps DJI Mic Mini 2S transmitter button presses to customizable shortcuts over USB.
</p>

<p align="center"><strong><a href="https://github.com/moio-studio/dji-vibe-mic-2s/releases/download/v1.0.0/Vibe-Mic-2S-1.0.0-macOS-arm64-adhoc.zip">Download v1.0.0 for Mac (Apple silicon, ad-hoc signed)</a></strong> <sub> macOS 26+ | <a href="https://github.com/moio-studio/dji-vibe-mic-2s/releases/tag/v1.0.0">Release notes</a> | <a href="#code-signing--macos-permissions-updating--rebuilding">Signing &amp; permissions note</a></sub></p>

<p align="center">
  <img src="https://img.shields.io/badge/Vibe_Mic_2S-1.0.0-ef8118" alt="Vibe Mic 2S 1.0.0">
  <img src="https://img.shields.io/badge/macOS-26%2B-26282b" alt="macOS 26 and later">
  <img src="https://img.shields.io/badge/USB_PID-4015_%7C_4115-26282b" alt="USB PID 0x4015 and 0x4115">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-26282b" alt="MIT license"></a>
</p>

> [!IMPORTANT]
> **Credits & Upstream Projects**
> - Forked from [**JosssphZhou/dji-vibe-mic**](https://github.com/JosssphZhou/dji-vibe-mic) (Vibe Mic 3)
> - Built on [**Misakago/dji-vibe-mic**](https://github.com/Misakago/dji-vibe-mic) (DJI Mic Mini)
> - Telemetry parsers from [**SanMurakami/mic3-bridge**](https://github.com/SanMurakami/mic3-bridge)
> - Mic Mini 2S USB PID & protocol references from [**Misakago/dji-vibe-mic PR #1**](https://github.com/Misakago/dji-vibe-mic/pull/1) (`taka-stack`), [**qubik89/MicControl-APP**](https://github.com/qubik89/MicControl-APP), and [**usokawa/dji-mic-mo**](https://github.com/usokawa/dji-mic-mo)
>
> All upstream copyright notices and license files are preserved in [LICENSE](LICENSE), [NOTICE.md](NOTICE.md), and `Licenses/`.

> [!NOTE]
> **Requirement:** Connect your **DJI Mic Mini 2S USB Receiver (RX)** to your Mac via **USB-C**. All three default gestures are **hardware-verified on real DJI Mic Mini 2S (`0x2ca3:0x4015`, fw `10.00.03.02`)**, and you do **not** need to turn off loop recording or auto-recording on the transmitter. USB matching also includes `0x2ca3:0x4115` (4-channel / quadraphonic mode)—community reports are welcome in [Issues](https://github.com/moio-studio/dji-vibe-mic-2s/issues).

<p align="center">
  <img src="docs/images/settings-en.png" width="800" alt="Vibe Mic 2S v1.0.0 offline preview window in English showing the rotatable transmitter model, English/日本語/中文 switcher, the fn ×2 chip, and all three shortcuts enabled.">
</p>

## Button & Gesture Mapping vs Native 2S Behavior

| Transmitter gesture | Native 2S behavior | Vibe Mic 2S mapping | Status |
| --- | --- | --- | --- |
| Link 1× | Consumer HID pulse (`0xe9`/`0xea`) | **`Fn`** / **`Fn ×2`** (macOS Dictation) | Verified (`0x4015`) |
| Link 2× | Switches wireless mode (Bluetooth / Receiver) | Intentionally unmapped | Preserved for hardware |
| Link long-press | Pairing | Unmapped | Preserved for hardware |
| Power 1× | Starts internal recording (app auto-stops) | **`Return`** | Verified (`0x4015`) |
| Power 2× | Toggles noise cancellation (app auto-restores) | **`⌘Z`** | Verified (`0x4015`) |
| Power long-press | Power on / off | Unmapped | Preserved for hardware |

## Why USB Receiver (RX) vs Direct Bluetooth

| Connection | Audio quality & latency | Button control | TX slots | Status |
| --- | --- | --- | --- | --- |
| **USB Receiver (RX via USB-C)** | High-quality, low-latency USB Audio | Verified USB HID + USB Bulk (`0x84`/`0x04`) | Up to 4 | **Supported & recommended** |
| Direct Bluetooth | Degrades to HFP voice profile on macOS | BLE-only protocol | 1 | Not supported in v1.0.0 |

## Features

- **All three gestures enabled by default:** Tap Link (`Fn`, or click **`fn ×2`** / double-tap `Fn` in the recorder for **macOS built-in Dictation**), tap Power (`Return`), and double-tap Power (`⌘Z`).
- **Keep your DJI Mimo settings:** Loop recording, low-power auto-recording, and startup auto-recording can all stay enabled on the transmitter—just keep the transmitter button controls enabled.
- **Supports both Mic Mini 2S USB PIDs:** Enumerates `IOUSBHostDevice` and matches `IOHIDManagerSetDeviceMatchingMultiple` for `0x2ca3:0x4015` (2-channel) and `0x2ca3:0x4115` (4-channel / quadraphonic mode), enforcing a strict single-receiver rule.
- **Live hardware feedback:** The 3D Metal transmitter highlights immediately on real presses, and the status bar shows the last detected gesture and timestamp (including when key output is skipped while Vibe Mic 2S itself is focused).
- **Unified safety rule across all shortcuts:** Requires Accessibility, inactive secure input, a frontmost app other than Vibe Mic 2S, no held physical modifier, and a stable frontmost app across the gesture—no brittle per-key AX element checks that break Electron/Chromium apps.
- **English / 日本語 / 中文 live switching** in the window header and menu bar, plus automatic conflict pausing if `dji-vibe-mic`, `Vibe Mic 3`, or `Mic3 Power` is running.

> [!IMPORTANT]
> Pause listening before making an internal recording you want to keep. Tapping Power briefly starts recording before Vibe Mic 2S sends the stop command (which may leave a short audio clip). Vibe Mic 2S never deletes recordings.

## Install or Build from Source

Prebuilt Apple silicon archive: [**Vibe-Mic-2S-1.0.0-macOS-arm64-adhoc.zip**](https://github.com/moio-studio/dji-vibe-mic-2s/releases/download/v1.0.0/Vibe-Mic-2S-1.0.0-macOS-arm64-adhoc.zip) (**ad-hoc signed**, not notarized—see [Code Signing & macOS Permissions](#code-signing--macos-permissions-updating--rebuilding)).

To build from source, you need macOS 26+ with Xcode Command Line Tools:

```sh
git clone https://github.com/moio-studio/dji-vibe-mic-2s.git
cd dji-vibe-mic-2s
./test.sh
./build.sh
```

The script verifies the SHA-256 of the bundled `Dependencies/libusb-1.0.30.tar.bz2` archive, builds a replaceable `libusb`, compiles `RemoteCore`, the C++ bridge, and the Swift app, and outputs a signed bundle at `.build/Vibe Mic 2S.app`. To use a custom `libusb`, set `LIBUSB_PREFIX` to a directory containing `include/` and `lib/`.

### Run the Offline Preview or Self-Test

```sh
".build/Vibe Mic 2S.app/Contents/MacOS/VibeMic2S" --preview
".build/Vibe Mic 2S.app/Contents/MacOS/VibeMic2S" --self-test
```

See [TESTING.md](TESTING.md) for the full offline and DJI Mic Mini 2S hardware verification checklist.

## Code Signing & macOS Permissions (Updating / Rebuilding)

Vibe Mic 2S is currently **ad-hoc signed** (`-`) and is not signed or notarized with a paid Apple Developer ID.

Because macOS ties ad-hoc permissions to the exact binary hash, updating to a new release or rebuilding from source can invalidate previously granted permissions. After updating or rebuilding:

1. Open **System Settings → Privacy & Security → Accessibility** and **Input Monitoring**.
2. **In BOTH Accessibility and Input Monitoring**, select the old **Vibe Mic 2S** entry and click **`-`** to delete it, then click **`+`** (or drag and drop) to re-add the new **Vibe Mic 2S.app**. Merely toggling the switch off and back on is **not** enough for ad-hoc signed updates.
3. Quit and relaunch **Vibe Mic 2S**.

> [!TIP]
> **Optional tip for local builders:** If you rebuild frequently on your own Mac, you can create a free self-signed **Code Signing** certificate in **Keychain Access** (Certificate Assistant → Create a Certificate…, Certificate Type: Code Signing) and build with:
> ```sh
> CODESIGN_IDENTITY="Your Cert Name" ./build.sh
> ```
> Signing with the same local certificate lets macOS preserve your Accessibility and Input Monitoring permissions across rebuilds.

## License

MIT — see [LICENSE](LICENSE). Third-party notices and preserved upstream licenses are in [NOTICE.md](NOTICE.md) and `Licenses/`. Not affiliated with or endorsed by DJI.
