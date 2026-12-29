<p align="center">
  <a href="README.md">English</a> | <a href="README.ja.md">日本語</a> | 简体中文 | <a href="TESTING.md">验证方法</a> | <a href="NOTICE.md">来源与许可</a>
</p>

<h1 align="center">Vibe Mic 2S</h1>

<p align="center">
  通过 USB 将 DJI Mic Mini 2S 发射器按键映射为可自定义 macOS 快捷键的菜单栏工具。
</p>

<p align="center"><strong><a href="https://github.com/moio-studio/dji-vibe-mic-2s/releases/download/v1.0.0/Vibe-Mic-2S-1.0.0-macOS-arm64-adhoc.zip">下载 v1.0.0（Apple silicon / 本地临时签名）</a></strong> <sub> macOS 26 及以上 | <a href="https://github.com/moio-studio/dji-vibe-mic-2s/releases/tag/v1.0.0">发布说明</a> | <a href="#代码签名与-macos-权限更新--重新构建">签名与权限说明</a></sub></p>

<p align="center">
  <img src="https://img.shields.io/badge/Vibe_Mic_2S-1.0.0-ef8118" alt="Vibe Mic 2S 1.0.0">
  <img src="https://img.shields.io/badge/macOS-26%2B-26282b" alt="macOS 26 及以上">
  <img src="https://img.shields.io/badge/USB_PID-4015_%7C_4115-26282b" alt="USB PID 0x4015 与 0x4115">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-26282b" alt="MIT 许可"></a>
</p>

> [!IMPORTANT]
> **致谢与上游项目**
> - Fork 自 [**JosssphZhou/dji-vibe-mic**](https://github.com/JosssphZhou/dji-vibe-mic)（Vibe Mic 3）
> - 基于 [**Misakago/dji-vibe-mic**](https://github.com/Misakago/dji-vibe-mic)（DJI Mic Mini）
> - 状态解析头文件来自 [**SanMurakami/mic3-bridge**](https://github.com/SanMurakami/mic3-bridge)
> - Mic Mini 2S USB PID 与协议参考自 [**Misakago/dji-vibe-mic PR #1**](https://github.com/Misakago/dji-vibe-mic/pull/1)（`taka-stack`）、[**qubik89/MicControl-APP**](https://github.com/qubik89/MicControl-APP) 与 [**usokawa/dji-mic-mo**](https://github.com/usokawa/dji-mic-mo)
>
> 所有上游版权声明与许可文件均完整保留于 [LICENSE](LICENSE)、[NOTICE.md](NOTICE.md) 和 `Licenses/`。

> [!NOTE]
> **使用前提：** 需要将 **DJI Mic Mini 2S USB 接收器（RX）通过 USB-C 连接到 Mac**。全部三组默认手势已在 **DJI Mic Mini 2S 真机（`0x2ca3:0x4015`，固件 `10.00.03.02`）上完成验证**，无需关闭发射器上的循环录音或自动录音。同时匹配 `0x2ca3:0x4115`（4 声道模式），欢迎在 [Issues](https://github.com/moio-studio/dji-vibe-mic-2s/issues) 反馈实机报告。

<p align="center">
  <img src="docs/images/settings-zh.png" width="800" alt="Vibe Mic 2S v1.0.0 中文离线预览界面，展示可旋转发射器模型、English/日本語/中文切换、fn ×2 按钮和三组默认启用的快捷键。">
</p>

## 按键手势映射与 2S 原生行为对照

| 发射器手势 | 2S 原生行为 | Vibe Mic 2S 映射 | 状态 |
| --- | --- | --- | --- |
| 配对键单击 | Consumer HID 脉冲（`0xe9`/`0xea`） | **`Fn`** / **`Fn ×2`**（macOS 听写） | 已实机验证（`0x4015`） |
| 配对键双击 | 切换无线模式（蓝牙 / 接收器） | 刻意不映射 | 保留硬件功能 |
| 配对键长按 | 配对 | 不映射 | 保留硬件功能 |
| 电源键单击 | 开始内录（应用自动停录恢复） | **`Return`** | 已实机验证（`0x4015`） |
| 电源键双击 | 切换降噪（应用自动还原） | **`⌘Z`** | 已实机验证（`0x4015`） |
| 电源键长按 | 开关机 | 不映射 | 保留硬件功能 |

## 为什么选择 USB 接收器（RX）而非蓝牙直连

| 连接方式 | 音质与延迟 | 按键控制 | 发射器槽位 | 状态 |
| --- | --- | --- | --- | --- |
| **USB 接收器（USB-C）** | 高音质、低延迟 USB 音频 | 已验证 USB HID + USB Bulk（`0x84`/`0x04`） | 最多 4 个 | **支持并推荐** |
| 蓝牙直连 | macOS 下会退化为 HFP 通话音质 | 仅 BLE 协议 | 1 个 | v1.0.0 暂不支持 |

## 功能亮点

- **三组手势默认全部开启：** 配对键单击（`Fn`，点击 **`fn ×2`** 或录制时连按两次 `Fn` 可切换为 **macOS 内置听写**）、电源键单击（`Return`）、电源键双击（`⌘Z`）。
- **无需修改 DJI Mimo 设置：** 发射器上的循环录音、低电量自动录音和开机自动录音均可保持开启，只需确保发射器按键功能启用即可。
- **支持两个 2S USB PID：** 通过 `IOUSBHostDevice` 枚举和 `IOHIDManagerSetDeviceMatchingMultiple` 同时支持 `0x2ca3:0x4015`（2 声道）和 `0x2ca3:0x4115`（4 声道模式），并严格保持单接收器限制。
- **实时实机反馈：** 按下物理按键时 3D 模型会立即高亮，并显示最近一次操作和时间戳（即使当前焦点在 Vibe Mic 2S 自身导致跳过按键也会提示）。
- **全快捷键统一安全规则：** 只需辅助功能已授权、非安全输入、当前前台应用不是 Vibe Mic 2S、未按住物理修饰键且前台应用保持稳定，避免 Electron/Chromium 应用因 AX 元素查询失败而丢键。
- **支持 English / 日本語 / 中文实时切换**，检测到 `dji-vibe-mic`、`Vibe Mic 3` 或 `Mic3 Power` 运行时自动保持暂停。

> [!IMPORTANT]
> 如需进行正式内录，请先暂停监听。单击电源键会短暂触发内录后再由应用自动停录，可能会留下极短的录音文件。本应用不会删除任何录音。

## 安装与从源码构建

Apple silicon 预编译包：[**Vibe-Mic-2S-1.0.0-macOS-arm64-adhoc.zip**](https://github.com/moio-studio/dji-vibe-mic-2s/releases/download/v1.0.0/Vibe-Mic-2S-1.0.0-macOS-arm64-adhoc.zip)（**临时签名 ad-hoc**，未公证；详见[代码签名与 macOS 权限](#代码签名与-macos-权限更新--重新构建)）。

从源码构建需要 macOS 26 及以上与 Xcode Command Line Tools：

```sh
git clone https://github.com/moio-studio/dji-vibe-mic-2s.git
cd dji-vibe-mic-2s
./test.sh
./build.sh
```

脚本会校验 `Dependencies/libusb-1.0.30.tar.bz2` 的 SHA-256，编译可替换的 `libusb`、`RemoteCore`、C++ 桥接与 Swift 应用，并输出 `.build/Vibe Mic 2S.app`。如需自定义 `libusb`，可先设置 `LIBUSB_PREFIX` 指向包含 `include/` 和 `lib/` 的目录。

### 运行离线预览或自检

```sh
".build/Vibe Mic 2S.app/Contents/MacOS/VibeMic2S" --preview
".build/Vibe Mic 2S.app/Contents/MacOS/VibeMic2S" --self-test
```

完整的离线测试与实机验证清单见 [TESTING.md](TESTING.md)。

## 代码签名与 macOS 权限（更新 / 重新构建）

Vibe Mic 2S 当前使用 **本地临时签名（ad-hoc，`-`）**，尚未使用付费的 Apple Developer ID 签名或公证。

macOS 会将临时签名应用的权限绑定到二进制哈希，因此更新版本或从源码重新构建后，之前授予的权限可能会失效。更新或重新构建后请按以下步骤重新授权：

1. 打开 **系统设置 → 隐私与安全性 → 辅助功能** 和 **输入监控**。
2. **在「辅助功能」和「输入监控」两项中都**选中旧的 **Vibe Mic 2S** 条目并点击 **`-`** 删除，然后点击 **`+`**（或拖放）重新添加新的 **Vibe Mic 2S.app**。对于临时签名更新，仅关闭再打开开关通常**无法**生效。
3. 退出并重新启动 **Vibe Mic 2S**。

> [!TIP]
> **本地频繁构建的可选技巧：** 可在 **钥匙串访问** 中创建免费的自签名代码签名证书（证书助理 → 创建证书…，证书类型选择「代码签名」），然后执行：
> ```sh
> CODESIGN_IDENTITY="你的证书名称" ./build.sh
> ```
> 使用同一本地证书签名后，重新构建通常可以保留 macOS 权限，无需每次重新授权。

## 许可

MIT — 详见 [LICENSE](LICENSE)。第三方声明与上游许可文件位于 [NOTICE.md](NOTICE.md) 和 `Licenses/`。本项目与 DJI 无官方关联。
