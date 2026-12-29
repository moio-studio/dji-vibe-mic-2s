<p align="center">
  <a href="README.md">English</a> | <a href="README.ja.md">日本語</a> | 简体中文 | <a href="TESTING.md">验证方法</a> | <a href="NOTICE.md">来源与许可</a>
</p>

<h1 align="center">Vibe Mic 2S</h1>

<p align="center">
  通过 USB 将 DJI Mic Mini 2S 发射器按键映射为可自定义 macOS 快捷键的菜单栏工具。
</p>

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

> [!WARNING]
> **实机验证进行中。** 离线单元测试、USB 桥接模拟（覆盖 `0x4015` 与 `0x4115`）、应用构建和界面渲染已在本地通过，但 DJI Mic Mini 2S 真机验证仍在进行中。欢迎在 [Issues](https://github.com/moio-studio/dji-vibe-mic-2s/issues) 反馈实机测试结果（尤其是 `0x4015` / `0x4115` 识别、配对键 HID `Fn` 和电源键状态遥测情况）。

<p align="center">
  <img src="docs/images/settings-zh.png" width="800" alt="Vibe Mic 2S 中文离线预览界面，展示可旋转发射器模型、English/日本語/中文切换和三组可编辑快捷键。">
</p>

## 功能说明

| 发射器按键 | 默认快捷键 | 说明 |
| --- | --- | --- |
| 单击配对键 | `Fn` | 基于 USB HID（`0x2ca3:0x4015` 与 `0x2ca3:0x4115`）的核心手势，松开即触发。**配对键双击在 Mic Mini 2S 上用于切换无线模式（蓝牙 / 接收器），本应用不映射该手势。** |
| 单击电源键 | `Return` | 可选开关。复用来自 `mic3-bridge` 的遥测解析（2S 实机待验证）。 |
| 双击电源键 | `⌘Z` | 可选开关。复用来自 `mic3-bridge` 的遥测解析（2S 实机待验证）。 |

- **支持两个 2S USB PID：** 在 `IOUSBHostDevice` 枚举与 `IOHIDManagerSetDeviceMatchingMultiple` 中同时支持 `0x2ca3:0x4015`（2 声道）和 `0x2ca3:0x4115`（4 声道 / 四声道模式），并保持单接收器安全限制（同时插入 `0x4015` 与 `0x4115` 也会拒绝连接）。
- **纯 USB HID 模式：** 关闭两个电源键开关后，不会启动遥测循环，仅通过 USB HID 使用配对键单击 `Fn`。即使 Mic 3 遥测与 2S 存在差异，核心手势仍可独立工作。
- **自定义快捷键与实时多语言：** 点击快捷键胶囊即可重新录制（按 `Esc` 取消），可在窗口右上角或菜单栏实时切换 **English** / **日本語** / **中文**。
- **安全共存：** 检测到 `dji-vibe-mic`、`Vibe Mic 3` 或 `Mic3 Power` 正在运行时自动保持暂停。
- **焦点与修饰键保护：** 发送前检查输入焦点，避免在非文本区域或密码框发送 `Return`，且不会删除任何录音文件。

## 从源码构建

环境要求：macOS 26 及以上（需安装 Xcode Command Line Tools）。实机验证完成前暂不提供预编译安装包。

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

## 许可

MIT — 详见 [LICENSE](LICENSE)。第三方声明与上游许可文件位于 [NOTICE.md](NOTICE.md) 和 `Licenses/`。本项目与 DJI 无官方关联。
