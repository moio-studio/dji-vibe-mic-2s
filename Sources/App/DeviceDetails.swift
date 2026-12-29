import SwiftUI

extension AppModel {
  /// A connected receiver does not by itself prove that a transmitter is ready.
  var summary: (text: String, color: Color) {
    let l = language
    if recording { return (l.text("录入快捷键中", "Recording shortcut", ja: "ショートカット記録中"), Studio.blue) }
    if preview { return (receiver, Studio.blue) }
    if conflict { return (l.text("请先退出旧版", "Quit the other app first", ja: "他のアプリを終了してください"), Studio.amber) }
    if powerState == .restoreFailed {
      return (l.text("请检查内录和降噪", "Check recording and noise reduction", ja: "録音とノイズキャンセリングを確認"), Studio.amber)
    }
    if !needsHID && !anyPower {
      return (l.text("请启用按键", "Enable a button first", ja: "ボタンを有効にしてください"), Studio.silver)
    }
    if !permitted { return (l.text("需要系统权限", "Permission required", ja: "システム権限が必要"), Studio.amber) }
    if !running { return (l.text("监听已暂停", "Paused", ja: "一時停止中"), Studio.silver) }
    if needsHID && !receiverConnected { return (receiver, Studio.amber) }
    if anyPower && !powerConnected {
      switch powerState {
      case .unsafeSettings, .wrongDevice:
        return (l.text("请检查发射器设置", "Check transmitter settings", ja: "送信機の設定を確認"), Studio.amber)
      default: return (power, Studio.amber)
      }
    }
    return (l.text("已连接，正在监听", "Connected and listening", ja: "接続済み・待機中"), Studio.green)
  }
}

struct DeviceDetails: View {
  @ObservedObject var model: AppModel
  private var lang: AppLanguage { model.language }

  var body: some View {
    VStack(alignment: .leading, spacing: 14) {
      HStack {
        Text(lang.text("设备与权限", "Device and access", ja: "デバイスと権限")).font(.headline)
        Spacer()
        if !model.preview {
          Button(lang.text("重新检查", "Check again", ja: "再確認")) { model.refresh() }
            .disabled(model.recording)
        }
      }
      if model.preview {
        Text(
          lang.text(
            "离线演示不连接设备，不发快捷键，设置仅本次生效。",
            "Preview stays offline. No keys are sent or settings saved.",
            ja: "オフラインプレビューはデバイスに接続せず、キーも送信しません。設定はこのセッションのみ有効です。"))
      } else if model.conflict {
        Text(
          lang.text(
            "请退出其他 Mic 监听程序（dji-vibe-mic、Vibe Mic 3、Mic3 Power），再重新检查。",
            "Quit other Mic listeners (dji-vibe-mic, Vibe Mic 3, Mic3 Power), then check again.",
            ja: "他の Mic アプリ（dji-vibe-mic、Vibe Mic 3、Mic3 Power）を終了してから再確認してください。"))
      } else {
        line(lang.text("USB 接收器", "USB receiver", ja: "USB 受信機"), model.receiver)
        line(lang.text("电源键", "Power button", ja: "電源ボタン"), model.power)
        Divider()
        permission(lang.text("辅助功能", "Accessibility", ja: "アクセシビリティ"), granted: model.trusted)
        if model.needsHID {
          permission(lang.text("输入监控", "Input Monitoring", ja: "入力監視"), granted: model.monitored)
        }
        if !model.permitted {
          Button(lang.text("允许访问…", "Allow access…", ja: "アクセスを許可…")) { model.requestAccess() }
            .disabled(model.recording)
        }
      }
      if !model.lastEvent.isEmpty {
        line(lang.text("最近操作", "Last action", ja: "直近の操作"), model.lastEvent)
      }
      Divider()
      VStack(alignment: .leading, spacing: 8) {
        Text(
          lang.text(
            "快捷键在所有应用生效，回车可能直接发送消息。配对键双击用于切换无线模式，本应用不映射该手势。",
            "Shortcuts work across apps. Return can send a message. Link double-tap switches wireless mode and is never mapped.",
            ja: "ショートカットは全アプリで有効です。リターンキーでメッセージが送信される場合があります。リンクボタンの2回押しは無線モード切替のため割り当てません。"))
        if model.anyPower {
          Text(
            lang.text(
              "内录前请先暂停监听。单击电源键会短暂开始内录并自动停录（可能留下短录音）；双击电源键会自动还原降噪状态。无需关闭发射器上的循环录音或自动录音。",
              "Pause listening before making a recording you want to keep. Tapping Power briefly starts recording and stops it automatically (may leave a short clip); double-tapping restores noise reduction. Loop and auto-recording can remain enabled on the transmitter.",
              ja: "録音を残したい場合は事前に一時停止してください。電源ボタン単押しは一時的に録音を開始してから自動停止します（短い録音ファイルが残る場合があります）。2回押しはノイズキャンセリングを自動で元に戻します。ループ録音や自動録音はオンのままで構いません。"
            ))
        }
      }
      .font(.callout)
      .foregroundStyle(.secondary)
    }
    .fixedSize(horizontal: false, vertical: true)
    .padding(20)
    .frame(width: 364)
    .environment(\.colorScheme, .dark)
  }

  private func line(_ title: String, _ value: String) -> some View {
    HStack(alignment: .firstTextBaseline, spacing: 12) {
      Text(title).frame(width: 104, alignment: .leading)
      Text(value).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
    }
  }

  private func permission(_ title: String, granted: Bool) -> some View {
    HStack {
      Text(title)
      Spacer()
      Image(systemName: granted ? "checkmark.circle.fill" : "exclamationmark.circle")
        .foregroundStyle(granted ? Studio.green : Studio.amber)
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(title)
    .accessibilityValue(granted ? lang.text("已允许", "Allowed", ja: "許可済み") : lang.text("未允许", "Not allowed", ja: "未許可"))
  }
}
