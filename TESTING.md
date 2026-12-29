# Testing & Hardware Verification Guide

> [!NOTE]
> **Current DJI Mic Mini 2S hardware status (`v0.1.0`):**
> - **Link button single-tap (`Fn`) over USB HID (`0x2ca3:0x4015`):** Verified on real hardware.
> - **Power button single-tap / double-tap (`Return` / `⌘Z`):** Experimental / under investigation (disabled by default). On real `0x2ca3:0x4015` hardware, Interface 4 Alt 1 opened cleanly using dynamic bulk endpoints and parsed live recording transitions (`code=4`), but `eligibility()` reported `unsafeSettings` (`code=5`), so tapping Power started internal recording without being stopped.
> - Reports for `0x4115` (4-ch mode) and Power telemetry are welcome in [GitHub Issues](https://github.com/moio-studio/dji-vibe-mic-2s/issues)—please omit serial numbers and other private identifiers from logs.

## 1. Offline Verification (No Hardware Required)

Run the C++ bridge simulator and Swift core tests:

```sh
./test.sh
```

This verifies:
- USB discovery for both `0x2ca3:0x4015` (2-channel) and `0x2ca3:0x4115` (4-channel / quadraphonic mode)
- Mixed-PID dual-receiver rejection (`0x4015` + `0x4115` connected at the same time)
- Unsupported PID filtering (`0x9999` ignored)
- All four transmitter slots, recording/noise baseline protection, retries, identity checks, and disconnects
- `Bindings` defaults, toggles, conflict checks, persistence, and corrupt preference recovery
- `Pulse` Consumer Page 12 (`0xe9`/`0xea`) single-tap detection and debouncing

Build the app bundle and run the in-memory self-test:

```sh
./build.sh
".build/Vibe Mic 2S.app/Contents/MacOS/VibeMic2S" --self-test
```

This checks:
- Focus, modifier isolation, text role checks, secure field guards, Return safety, and Fn timing
- `Receiver` USB VID/PID support (`0x2ca3:0x4015`, `0x2ca3:0x4115`) and `IOHIDManagerSetDeviceMatchingMultiple` dictionary generation
- Conflict detection metadata (`local.dji-vibe-mic`, `io.github.dji-vibe-mic.mic3`, `io.github.dji-vibe-mic.mic3.power`, `Vibe Mic 3`, `Mic3 Power`)
- Independent operation when power-button gestures are disabled (`anyPower == false`, `needsHID == true`)
- 3-language localization (`en`, `ja`, `zh-Hans`), preference fallback, live switching, and preview isolation

To render the offline preview window in all three languages (also verifies Metal shaders):

```sh
".build/Vibe Mic 2S.app/Contents/MacOS/VibeMic2S" --self-test --render
```

This writes `preview-en.png`, `preview-ja.png`, and `preview-zh.png` in the current directory. Remove those temporary PNGs when done if you want a clean working tree.

To open the interactive offline preview without touching permissions, USB, or keyboard output:

```sh
".build/Vibe Mic 2S.app/Contents/MacOS/VibeMic2S" --preview
```

## 2. DJI Mic Mini 2S Hardware Verification

### A. USB Receiver Enumeration (`0x2ca3:0x4015` / `0x2ca3:0x4115`)

Connect a single DJI Mic Mini 2S receiver over USB and check its Vendor ID and Product ID:

```sh
ioreg -p IOUSB -l -w 0 | grep -A 20 -i "DJI\|2ca3\|11427"
```

Record:
- `idVendor` (expected: `11427` / `0x2ca3`)
- `idProduct` (expected: `16405` / `0x4015` in 2-ch mode, or `16661` / `0x4115` in 4-ch / quadraphonic mode)
- `locationID` (non-zero)
- Audio channel mode selected on the receiver when each PID appears

### B. Link-Button HID Check (Core Gesture)

1. Launch `".build/Vibe Mic 2S.app"`.
2. Turn **off** both power-button toggles (`Tap Power` and `Double-tap Power`) so the app operates in pure USB HID mode.
3. Grant **Input Monitoring** and **Accessibility** permissions when prompted. (After updating or rebuilding an ad-hoc signed app, remove and re-add the entry—see [Code Signing & macOS Permissions](README.md#code-signing--macos-permissions-updating--rebuilding), or build with `CODESIGN_IDENTITY="Your Cert Name" ./build.sh`.)
4. Click **Start listening**.
5. Verify the status shows **Connected and listening** (and Power button shows **Off**).
6. Single-tap the transmitter **Link** button in a text field or dictation app:
   - Confirm it emits a single `Fn` press cleanly on release.
   - Verify no duplicate events or stuck modifier keys occur.
7. Double-tap the **Link** button and confirm Vibe Mic 2S does **not** intercept or map it (it is reserved by hardware for switching Bluetooth/Receiver wireless mode).

### C. Power-Button Gesture & Telemetry Check (Optional)

> [!WARNING]
> Power-button gestures rely on DUML telemetry parsers inherited from `SanMurakami/mic3-bridge` for DJI Mic 3. Behavior on DJI Mic Mini 2S has **not yet been confirmed on real hardware**.

Before enabling power-button gestures, stop any recording you want to keep.

1. Keep the Link toggle **on** and enable `Tap Power` / `Double-tap Power`.
2. Watch the **Power button** status inside **Device and access**:
   - Note whether it connects (`Connected`), stays at `Waiting for transmitter`, or reports `Unrecognized` / `Unsafe settings`.
   - Confirm that even if telemetry does not match 2S, the **Link** button single-tap (`Fn`) keeps working independently.
3. If the receiver connects cleanly:
   - Single-tap Power and verify whether recording starts/stops cleanly and posts `Return` (in a verified text input field only).
   - Double-tap Power and verify whether noise cancellation toggles/restores cleanly and posts `⌘Z`.
   - If any restore fails, pause immediately and verify the transmitter's recording LED and noise-cancellation state manually.

### D. Safety Checks

- **Single-receiver rule:** Connect two receivers simultaneously (including one `0x4015` and one `0x4115`) and verify the app reports **Connect one receiver** and refuses to seize either device.
- **Upstream conflict safety:** Launch `dji-vibe-mic`, `Vibe Mic 3`, or `Mic3 Power` while Vibe Mic 2S is open and confirm Vibe Mic 2S pauses automatically and shows the conflict warning.
- **Sleep/wake and unplug:** Unplug the receiver or sleep/wake the Mac and verify Vibe Mic 2S reconnects cleanly without stuck keys.

## 3. What to Include in a Hardware Report

When opening an issue at [moio-studio/dji-vibe-mic-2s/issues](https://github.com/moio-studio/dji-vibe-mic-2s/issues), please share:
- macOS version and Mac architecture
- Receiver firmware version (optional) and observed USB PID (`0x4015` or `0x4115`) and channel mode
- Link-button HID single-tap (`Fn`) result
- Power-button telemetry status (`Connected`, `Waiting for transmitter`, or error text)
- Any `Mic2SButton` console log excerpts (with serial numbers redacted)
