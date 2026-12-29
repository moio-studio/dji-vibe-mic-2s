import Foundation
import RemoteCore

nonisolated enum AppLanguage: String, CaseIterable, Identifiable {
  case english = "en"
  case japanese = "ja"
  case chinese = "zh-Hans"

  var id: String { rawValue }
  static let defaultsKey = "appLanguage"

  var displayName: String {
    switch self {
    case .english: "English"
    case .japanese: "日本語"
    case .chinese: "中文"
    }
  }

  static func preferred(_ identifiers: [String] = Locale.preferredLanguages) -> Self {
    for identifier in identifiers {
      switch Locale.Language(identifier: identifier).languageCode?.identifier {
      case "ja": return .japanese
      case "zh": return .chinese
      case "en": return .english
      default: continue
      }
    }
    return .english
  }

  func text(_ zh: String, _ en: String, ja: String) -> String {
    switch self {
    case .chinese: zh
    case .english: en
    case .japanese: ja
    }
  }
}

enum DeviceStatus: CaseIterable {
  case idle, preview, conflict, recordingShortcut, paused, disabled
  case waitingForReceiver, waitingForTransmitter, connecting, connected
  case inputMonitoring, multipleReceivers, unavailable, retrying
  case recording, unsafeSettings, full, wrongDevice, restoreFailed

  func text(in language: AppLanguage) -> String {
    switch self {
    case .idle: language.text("未启动", "Not started", ja: "未開始")
    case .preview: language.text("离线预览", "Offline preview", ja: "オフラインプレビュー")
    case .conflict: language.text("旧版运行中", "Previous version running", ja: "他のアプリが起動中")
    case .recordingShortcut: language.text("录制快捷键中", "Recording shortcut", ja: "ショートカット記録中")
    case .paused: language.text("已暂停", "Paused", ja: "一時停止中")
    case .disabled: language.text("已关闭", "Off", ja: "オフ")
    case .waitingForReceiver: language.text("等待接收器", "Waiting for receiver", ja: "受信機を待機中")
    case .waitingForTransmitter: language.text("等待发射器", "Waiting for transmitter", ja: "送信機を待機中")
    case .connecting: language.text("连接中", "Connecting", ja: "接続中")
    case .connected: language.text("已连接", "Connected", ja: "接続済み")
    case .inputMonitoring: language.text("需要输入监控权限", "Input Monitoring required", ja: "入力監視の権限が必要")
    case .multipleReceivers: language.text("仅连接一个接收器", "Connect one receiver", ja: "受信機は1台のみ接続")
    case .unavailable: language.text("未识别，重试中", "Unrecognized, retrying", ja: "未認識のため再試行中")
    case .retrying: language.text("连接失败，重试中", "Retrying connection", ja: "接続を再試行中")
    case .recording: language.text("内录结束后重试", "Retrying after recording", ja: "本体録音後に再試行")
    case .unsafeSettings:
      language.text(
        "请在发射器设置中启用按键内录或降噪",
        "Enable the record or noise reduction button on the transmitter.",
        ja: "送信機の設定で録音ボタンまたはノイズキャンセリングボタンを有効にしてください。"
      )
    case .full: language.text("内录空间不足", "Recording storage full", ja: "録音容量が不足しています")
    case .wrongDevice: language.text("仅连接一个接收器和一个发射器", "Connect one receiver and one transmitter", ja: "受信機1台と送信機1台のみ接続してください")
    case .restoreFailed:
      language.text("恢复失败，请检查内录和降噪", "Restore failed. Check recording and noise reduction.", ja: "復元に失敗しました。録音状態とノイズキャンセリングを確認してください。")
    }
  }
}

enum LastEvent {
  case none, needsAction, listening, paused, invalidShortcut, reset, previewOnly, saved
  case checkTransmitter, inputChanged, skipped
  case sent(Shortcut)

  func text(in language: AppLanguage) -> String {
    switch self {
    case .none: ""
    case .needsAction: language.text("请先启用按键", "Enable a button first", ja: "先にボタンを有効にしてください")
    case .listening: language.text("等待按键", "Waiting for a press", ja: "ボタン入力を待機中")
    case .paused: language.text("已暂停", "Paused", ja: "一時停止中")
    case .invalidShortcut: language.text("快捷键无效或已占用", "Invalid or duplicate shortcut", ja: "無効または重複したショートカット")
    case .reset: language.text("已恢复默认快捷键", "Shortcuts reset", ja: "デフォルトに戻しました")
    case .previewOnly: language.text("仅本次预览生效", "Preview only", ja: "プレビュー中のみ有効")
    case .saved: language.text("已保存", "Saved", ja: "保存しました")
    case .checkTransmitter: language.text("请检查发射器后重试", "Check the transmitter before retrying", ja: "送信機を確認してから再試行してください")
    case .inputChanged: language.text("输入已变化，已跳过", "Skipped after input changed", ja: "入力状態の変化によりスキップ")
    case .skipped: language.text("按键未确认，已跳过", "Unconfirmed press skipped", ja: "未確認の押下をスキップ")
    case .sent(let key): language.text("已发送 ", "Sent ", ja: "送信済み: ") + key.keycaps(in: language).joined()
    }
  }
}

extension TapAction {
  func title(_ language: AppLanguage) -> String {
    switch self {
    case .dictate: language.text("单击配对键", "Tap Link", ja: "リンクボタン単押し")
    case .send: language.text("单击电源键", "Tap Power", ja: "電源ボタン単押し")
    case .undo: language.text("双击电源键", "Double-tap Power", ja: "電源ボタン2回押し")
    }
  }

  var isExperimental: Bool { self != .dictate }

  func experimentalBadge(_ language: AppLanguage) -> String? {
    isExperimental ? language.text("实验中", "Experimental", ja: "検証中") : nil
  }

  func compactTitle(_ language: AppLanguage) -> String {
    switch self {
    case .dictate: language.text("配对键单击", "Link tap", ja: "リンク単押し")
    case .send: language.text("电源键单击", "Power tap", ja: "電源単押し")
    case .undo: language.text("电源键双击", "Power 2×", ja: "電源2回押し")
    }
  }
}

enum PressOutcome: Equatable {
  case sent(Shortcut)
  case skipped(FocusBlockReason)
  case unconfirmed
}

struct LivePress: Equatable {
  let action: TapAction
  let outcome: PressOutcome
  let timestamp: Date

  private static let clock: DateFormatter = {
    let formatter = DateFormatter()
    formatter.dateFormat = "HH:mm:ss"
    return formatter
  }()

  var wasSent: Bool {
    if case .sent = outcome { return true }
    return false
  }

  func text(in language: AppLanguage) -> String {
    let label = action.compactTitle(language)
    let time = Self.clock.string(from: timestamp)
    switch outcome {
    case .sent(let key):
      let keys = key.keycaps(in: language).joined()
      return "\(label) → \(keys) • \(time)"
    case .skipped(.selfFocused):
      return language.text(
        "\(label)已检测 • 切到其他应用后发送 • \(time)",
        "\(label) detected • focus another app to send • \(time)",
        ja: "\(label)を検知 • 他アプリ選択時に送信 • \(time)")
    case .skipped(.secureInput):
      return language.text(
        "\(label)已检测 • 安全输入中已跳过 • \(time)",
        "\(label) detected • skipped in secure input • \(time)",
        ja: "\(label)を検知 • 安全入力のためスキップ • \(time)")
    case .skipped(.modifierHeld):
      return language.text(
        "\(label)已检测 • 按住修饰键已跳过 • \(time)",
        "\(label) detected • skipped while modifier held • \(time)",
        ja: "\(label)を検知 • 修飾キー押下中のためスキップ • \(time)")
    case .skipped(.accessDenied):
      return language.text(
        "\(label)已检测 • 缺少辅助功能权限 • \(time)",
        "\(label) detected • Accessibility required • \(time)",
        ja: "\(label)を検知 • アクセシビリティ権限が必要 • \(time)")
    case .skipped(.concurrentInput):
      return language.text(
        "\(label)已检测 • 输入冲突已跳过 • \(time)",
        "\(label) detected • skipped during typing • \(time)",
        ja: "\(label)を検知 • 入力競合のためスキップ • \(time)")
    case .skipped(.noFocus), .skipped(.none):
      return language.text(
        "\(label)已检测 • 无输入焦点已跳过 • \(time)",
        "\(label) detected • no text focus • \(time)",
        ja: "\(label)を検知 • 入力フォーカスなし • \(time)")
    case .unconfirmed:
      return language.text(
        "\(label)未确认 • 已跳过 • \(time)",
        "\(label) unconfirmed • skipped • \(time)",
        ja: "\(label)未確認 • スキップ • \(time)")
    }
  }
}

extension Shortcut {
  /// Labels follow the assigned key, including when the user swaps gestures.
  func caption(_ language: AppLanguage) -> String {
    switch self {
    case .standard(.dictate): language.text("地球键", "Globe", ja: "地球儀キー")
    case .fnDouble: language.text("连按两次听写", "Dictation", ja: "音声入力")
    case .standard(.send): language.text("回车", "Return", ja: "リターン")
    case .standard(.undo): language.text("撤销", "Undo", ja: "取り消し")
    default: language.text("自定义", "Custom", ja: "カスタム")
    }
  }
}
