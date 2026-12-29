# Testing & Hardware Verification Guide

> [!NOTE]
> **Current DJI Mic Mini 2S hardware status (`v1.0.0`):**
> - **Verified on real DJI Mic Mini 2S (`0x2ca3:0x4015`, fw `10.00.03.02`, bulk `0x84`/`0x04`):**
>   - Link button single-tap (`Fn` and `Fn ×2` for macOS built-in Dictation) over USB HID
>   - Power button single-tap (`Return`) via Interface 4 Alt 1 with automatic stop-recording restore
>   - Power button double-tap (`⌘Z`) via Interface 4 Alt 1 with automatic noise-cancellation restore
>   - Works out of the box with `loop_record=1` and `low_power_record=1` enabled
> - **Open for community confirmation:** `0x2ca3:0x4115` (4-channel / quadraphonic mode). Reports are welcome in [GitHub Issues](https://github.com/moio-studio/dji-vibe-mic-2s/issues)—please omit serial numbers and other private identifiers from logs.

## 1. Offline Verification (No Hardware Required)

Run the C++ bridge simulator and Swift core tests:

```sh
./test.sh
```

This verifies:
- USB discovery for both `0x2ca3:0x4015` (2-channel) and `0x2ca3:0x4115` (4-channel / quadraphonic mode)
- Dynamic Bulk IN/OUT endpoint discovery (`0x81`/`0x01` and `0x84`/`0x04`) and rejection of invalid/non-bulk/duplicate endpoints
- 2S out-of-the-box compatibility (`loop_record=1`, `low_power_record=1`, `auto_record*=1`, `remaining=0`), single-button modes, both-buttons-off `Unsafe` diagnostic reporting, and strict `0x02->0` / `0x38->baseline` restoration
- Mixed-PID dual-receiver rejection (`0x4015` + `0x4115` connected together) and unsupported PID filtering
- `Bindings` defaults (all 3 enabled), `Shortcut.fnDouble` validation/strokes/persistence, toggles, conflicts, and corrupt preference recovery
- `Pulse` Consumer Page 12 (`0xe9`/`0xea`) single-tap detection and debouncing

Build the app bundle and run the in-memory self-test:

```sh
./build.sh
".build/Vibe Mic 2S.app/Contents/MacOS/VibeMic2S" --self-test
```

This checks:
- Unified focus/modifier/secure-input checks, `Return` and `Cmd+Z` event construction, single `Fn` (`24ms`) and double `Fn` (`[28, 120, 148]`) timing, action routing, and preview isolation
- `Receiver` USB VID/PID support (`0x2ca3:0x4015`, `0x2ca3:0x4115`) and `IOHIDManagerSetDeviceMatchingMultiple` dictionaries
- Conflict detection metadata (`local.dji-vibe-mic`, `io.github.dji-vibe-mic.mic3`, `io.github.dji-vibe-mic.mic3.power`, `Vibe Mic 3`, `Mic3 Power`)
- 3-language localization (`en`, `ja`, `zh-Hans`), `LivePress` formatting, `Fn ×2` labels, live switching, and preview isolation

To render the offline preview window in all three languages (also verifies Metal shaders):

```sh
".build/Vibe Mic 2S.app/Contents/MacOS/VibeMic2S" --self-test --render
```

This writes `preview-en.png`, `preview-ja.png`, and `preview-zh.png` in the current directory. Remove those temporary PNGs when done for a clean working tree.

To open the interactive offline preview without touching permissions, USB, or keyboard output:

```sh
".build/Vibe Mic 2S.app/Contents/MacOS/VibeMic2S" --preview
```

## 2. DJI Mic Mini 2S Hardware Verification

### A. USB Receiver Enumeration (`0x2ca3:0x4015` / `0x2ca3:0x4115`)

Connect a single DJI Mic Mini 2S receiver over USB-C and check its Vendor ID and Product ID:

```sh
ioreg -p IOUSB -l -w 0 | grep -A 20 -i "Wireless Mic Rx\|2ca3\|11427"
```

Expected:
- `idVendor`: `11427` (`0x2ca3`)
- `idProduct`: `16405` (`0x4015` in 2-ch mode) or `16661` (`0x4115` in 4-ch / quadraphonic mode)
- `locationID`: non-zero

### B. All Three Gestures Check

1. Launch `.build/Vibe Mic 2S.app` (or the release app).
2. Grant **Input Monitoring** and **Accessibility** permissions when prompted. (On every update or rebuild of an ad-hoc signed app, delete the old entry with `-` and re-add the new `Vibe Mic 2S.app` with `+` or drag-and-drop in **both** Accessibility and Input Monitoring—toggling the switch alone is not enough. See [Code Signing & macOS Permissions](README.md#code-signing--macos-permissions-updating--rebuilding), or build with `CODESIGN_IDENTITY="Your Cert Name" ./build.sh`.)
3. Click **Start listening**.
4. Focus another app (such as Notes, TextEdit, Chrome, or Orca) and test:
   - **Link 1×:** emits `Fn` (or click **`fn ×2`** for macOS built-in Dictation). Confirm Link 2× is **not** intercepted (preserved for Bluetooth/Receiver mode switching).
   - **Power 1×:** briefly starts recording, stops automatically, and emits `Return`.
   - **Power 2×:** toggles noise cancellation, restores baseline automatically, and emits `⌘Z`.
5. Focus Vibe Mic 2S itself and press any button: confirm the 3D transmitter highlights and the live feedback bar shows detection with `focus another app to send` (no key posted into Vibe Mic 2S).

### C. Safety Checks

- **Single-receiver rule:** Connect two receivers simultaneously (including one `0x4015` and one `0x4115`) and verify the app reports **Connect one receiver** and refuses to seize either device.
- **Upstream conflict safety:** Launch `dji-vibe-mic`, `Vibe Mic 3`, or `Mic3 Power` while Vibe Mic 2S is open and confirm Vibe Mic 2S pauses automatically.
- **Sleep/wake and unplug:** Unplug the receiver or sleep/wake the Mac and verify Vibe Mic 2S reconnects cleanly without stuck keys.

## 3. What to Include in a Hardware Report

When opening an issue at [moio-studio/dji-vibe-mic-2s/issues](https://github.com/moio-studio/dji-vibe-mic-2s/issues), please share:
- macOS version and Mac architecture
- Receiver firmware version (optional), observed USB PID (`0x4015` or `0x4115`), and channel mode
- Results for Link 1× (`Fn` / `Fn ×2`), Power 1× (`Return`), and Power 2× (`⌘Z`)
- Any `Mic2SButton` console log excerpts (with serial numbers redacted)
