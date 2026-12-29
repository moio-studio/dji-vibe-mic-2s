# Credits and Licenses

Vibe Mic 2S is an independent open-source macOS utility adapted for the DJI Mic Mini 2S over USB. It preserves upstream MIT licenses and copyright notices; see [LICENSE](LICENSE).

## Upstream Projects

- [JosssphZhou/dji-vibe-mic](https://github.com/JosssphZhou/dji-vibe-mic) (Vibe Mic 3, v0.2.0, MIT) — Direct fork parent. Provides the macOS app architecture, SwiftUI/AppKit interface, Metal transmitter view, live language switching, shortcut recorder, and USB bridge integration.
- [Misakago/dji-vibe-mic](https://github.com/Misakago/dji-vibe-mic) (DJI Mic Mini, v0.3.3, MIT, © 2026 Misakago) — Original project. Provides the app icon, `Inlay.json` nameplate contour reference, and the adapted `Shortcut`, `Keyboard`, `Instance`, `Pulse`, `Receiver`, and key recorder implementations. Preserved license: [Licenses/dji-vibe-mic.txt](Licenses/dji-vibe-mic.txt).
- [SanMurakami/mic3-bridge](https://github.com/SanMurakami/mic3-bridge) (MIT, © 2026 MurakamiSan) — Provides the three C++ telemetry/identity headers in `Sources/Bridge/bridge/` (`DeviceSettings.hpp`, `MicIdentity.hpp`, `MicTelemetry.hpp`). This utility uses only the stop-recording and noise-cancellation-restore control packets when optional power-button gestures are enabled. Preserved license: [Licenses/mic3-bridge.txt](Licenses/mic3-bridge.txt).
- [libusb](https://github.com/libusb/libusb) (LGPL 2.1 or later) — Replaceable dynamic library used for USB communication. Preserved license: [Licenses/libusb.txt](Licenses/libusb.txt). Builds use the bundled [libusb 1.0.30](https://github.com/libusb/libusb/tree/v1.0.30) source archive in `Dependencies/` with SHA-256 verification. You can substitute your own build by setting `LIBUSB_PREFIX` to a directory containing `include/` and `lib/` before running `./build.sh`.

## DJI Mic Mini 2S USB PID References

- [Misakago/dji-vibe-mic PR #1](https://github.com/Misakago/dji-vibe-mic/pull/1) (`taka-stack`)
- [qubik89/MicControl-APP](https://github.com/qubik89/MicControl-APP)
- [usokawa/dji-mic-mo](https://github.com/usokawa/dji-mic-mo)

These references document the DJI Mic Mini 2S USB vendor and product IDs (`0x2ca3:0x4015` for 2-channel mode and `0x2ca3:0x4115` for 4-channel / quadraphonic mode).

## Artwork and Trademarks

The in-app transmitter preview is rendered procedurally by Metal shaders inherited from Vibe Mic 3. The nameplate texture derives from upstream [Artwork/Inlay.json](https://github.com/Misakago/dji-vibe-mic/blob/6e6e709974ea10b351b5349d309ed8d8cd697956/Artwork/Inlay.json) under MIT.

Settings screenshots in `docs/images/` come from this app's offline preview mode (`--self-test --render`). This project is not affiliated with or endorsed by DJI; the code license grants no trademark rights.
