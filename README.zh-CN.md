<p align="center">
  <a href="README.md">English</a> | <a href="README.ja.md">日本語</a> | 简体中文 | <a href="TESTING.md">验证方法</a> | <a href="NOTICE.md">来源与许可</a>
</p>

<h1 align="center">Vibe Mic 2S</h1>

<p align="center">
  通过 USB 将 DJI Mic Mini 2S 发射器按键映射为可自定义 macOS 快捷键的菜单栏工具。
</p>

<p align="center"><strong><a href="https://github.com/moio-studio/dji-vibe-mic-2s/releases/download/v0.1.0/Vibe-Mic-2S-0.1.0-macOS-arm64-adhoc.zip">下载 v0.1.0（Apple silicon / 本地临时签名）</a></strong> <sub> macOS 26 及以上 | <a href="https://github.com/moio-studio/dji-vibe-mic-2s/releases/tag/v0.1.0">发布说明</a> | <a href="#代码签名与-macos-权限更新--重新构建">签名与权限说明</a></sub></p>

<p align="center">
  <img src="https://img.shields.io/badge/Vibe_Mic_2S-0.1.0-ef8118" alt="Vibe Mic 2S 0.1.0">
  <img src="https://img.shields.io/badge/macOS-26%2B-26282b" alt="macOS 26 及以上">
  <img src="https://img.shields.io/badge/USB_PID-4015_%7C_4115-26282b" alt="USB PID 0x4015 与 0x4115">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-26282b" alt="MIT 许可"></a>
</p>

> [!IMPORTANT]
> **致谢与上游项目**
> - Fork 自 [**JosssphZhou/dji-vibe-mic**](https://github.com/JosssphZhou/dji-vibe-mic)（Vibe Mic 3）
> - 基于 [**Misakago/dji-vibe-mic**](https://github.com/Misakago/dji-vibe-mic)（DJI Mic Mini）
> - 状态解析头文件来自 [**SanMurakami/mic3-bridge**](https://github.com/SanMurakami/mic3-bridge)
> - Mic Mini 2S USB PID 参考自 [**Misakago/dji-vibe-mic PR #1**](https://github.com/Misakago/dji-vibe-mic/pull/1)（`taka-stack`）、[**qubik89/MicControl-APP**](https://github.com/qubik89/MicControl-APP) 与 [**usokawa/dji-mic-mo**](https://github.com/usokawa/dji-mic-mo)
>
> 所有上游版权声明与许可文件均完整保留于 [LICENSE](LICENSE)、[NOTICE.md](NOTICE.md) 和 `Licenses/`。

> [!NOTE]
> **实机验证状态（v0.1.0）：**
> - **已实机验证（DJI Mic Mini 2S / `0x2ca3:0x4015`）：** 配对键单击（`Fn`）通过 USB HID 在真机上工作正常。
> - **实验中（默认关闭）：** 电源键单击（`Return`）与双击（`⌘Z`）通过 Interface 4 Alt 1（`0x84`/`0x04`）工作。在 DJI Mic Mini 2S 上**无需**在 DJI Mimo 中关闭循环录音、低电量自动录音或开机自动录音，保持发射器按键功能开启即可。欢迎在 [Issues](https://github.com/moio-studio/dji-vibe-mic-2s/issues) 提交 `0x4015` / `0x4115` 实机测试报告。

<p align="center">
  <img src="docs/images/settings-zh.png" width="800" alt="Vibe Mic 2S 中文离线预览界面，展示可旋转发射器模型、English/日本語/中文切换和三组可编辑快捷键。">
</p>

## 功能说明

| 发射器按键 | 默认快捷键 | 说明 |
| --- | --- | --- |
| 单击配对键 | `Fn` / `Fn ×2` | **已实机验证（`0x2ca3:0x4015`，同时匹配 `0x4115`）。** 默认开启，松开即触发。点击 **`fn ×2`** 按钮（或在快捷键录制时连按两次 `Fn`）即可支持 **macOS 内置听写**。**配对键双击在 Mic Mini 2S 上用于切换无线模式（蓝牙 / 接收器），本应用不映射该手势。** |
| 单击电源键 | `Return` | **实验中（默认关闭）。** 2S 真机上当前会触发内录（`unsafeSettings` 排查中）。 |
| 双击电源键 | `⌘Z` | **实验中（默认关闭）。** 复用来自 `mic3-bridge` 的遥测解析（2S 排查中）。 |

- **支持两个 2S USB PID：** 在 `IOUSBHostDevice` 枚举与 `IOHIDManagerSetDeviceMatchingMultiple` 中同时支持 `0x2ca3:0x4015`（2 声道）和 `0x2ca3:0x4115`（4 声道 / 四声道模式），并保持单接收器安全限制（同时插入 `0x4015` 与 `0x4115` 也会拒绝连接）。
- **纯 USB HID 模式：** 关闭两个电源键开关后，不会启动遥测循环，仅通过 USB HID 使用配对键单击 `Fn`。即使 Mic 3 遥测与 2S 存在差异，核心手势仍可独立工作。
- **自定义快捷键与实时多语言：** 点击快捷键胶囊即可重新录制（按 `Esc` 取消），可在窗口右上角或菜单栏实时切换 **English** / **日本語** / **中文**。
- **安全共存：** 检测到 `dji-vibe-mic`、`Vibe Mic 3` 或 `Mic3 Power` 正在运行时自动保持暂停。
- **焦点与修饰键保护：** 发送前检查输入焦点，避免在非文本区域或密码框发送 `Return`，且不会删除任何录音文件。

## 从源码构建

Apple silicon 预编译包：[**Vibe-Mic-2S-0.1.0-macOS-arm64-adhoc.zip**](https://github.com/moio-studio/dji-vibe-mic-2s/releases/download/v0.1.0/Vibe-Mic-2S-0.1.0-macOS-arm64-adhoc.zip)（**临时签名 ad-hoc**，未公证；详见[代码签名与 macOS 权限](#代码签名与-macos-权限更新--重新构建)）。

从源码构建需要 macOS 26 及以上与 Xcode Command Line Tools。

```sh
git clone https://github.com/moio-studio/dji-vibe-mic-2s.git
cd dji-vibe-mic-2s
./test.sh
./build.sh
```

脚本会校验 `Dependencies/libusb-1.0.30.tar.bz2` 的 SHA-256，编译可替换的 `libusb`、`RemoteCore`、C++ 桥接与 Swift 应用，最终输出本地签名应用：

```text
.build/Vibe Mic 2S.app
```

如需使用自定义的 `libusb`，可在运行 `./build.sh` 前将 `LIBUSB_PREFIX` 指向包含 `include/` 和 `lib/` 的目录。

### 运行离线预览

无需连接设备，也不申请权限或发送键盘事件：

```sh
".build/Vibe Mic 2S.app/Contents/MacOS/VibeMic2S" --preview
```

### 运行自检

```sh
".build/Vibe Mic 2S.app/Contents/MacOS/VibeMic2S" --self-test
```

完整的离线测试与 DJI Mic Mini 2S 实机验证清单见 [TESTING.md](TESTING.md)。

## 代码签名与 macOS 权限（更新 / 重新构建）

Vibe Mic 2S 当前使用 **本地临时签名（ad-hoc，`-`）**，尚未使用付费的 Apple Developer ID 签名或公证。

macOS 会将临时签名应用的权限绑定到二进制哈希，因此更新版本或从源码重新构建后，之前授予的权限可能会失效。更新或重新构建后请按以下步骤重新授权：

1. 打开 **系统设置 → 隐私与安全性 → 辅助功能** 和 **输入监控**。
2. 选中旧的 **Vibe Mic 2S** 条目并点击 **`-`** 移除，然后重新添加新的 **Vibe Mic 2S.app**（或先关闭开关再重新开启）。
3. 退出并重新启动 **Vibe Mic 2S**。

> [!TIP]
> **本地频繁构建的可选技巧：** 可在 **钥匙串访问** 中创建免费的自签名代码签名证书（证书助理 → 创建证书…，证书类型选择「代码签名」），然后执行：
> ```sh
> CODESIGN_IDENTITY="你的证书名称" ./build.sh
> ```
> 使用同一本地证书签名后，重新构建通常可以保留 macOS 权限，无需每次重新授权。

## 许可

MIT — 详见 [LICENSE](LICENSE)。第三方声明与上游许可文件位于 [NOTICE.md](NOTICE.md) 和 `Licenses/`。本项目与 DJI 无官方关联。
