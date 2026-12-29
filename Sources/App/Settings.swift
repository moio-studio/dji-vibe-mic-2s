import RemoteCore
import SwiftUI

struct SettingsView: View {
  @ObservedObject var model: AppModel
  @StateObject private var feedback: ButtonPreview
  @State private var showingDetails = false
  @Environment(\.accessibilityReduceMotion) private var reduced

  init(model: AppModel, feedback: ButtonPreview = ButtonPreview()) {
    self.model = model
    _feedback = StateObject(wrappedValue: feedback)
  }

  private var lang: AppLanguage { model.language }
  private var enabled: [TapAction] { TapAction.allCases.filter(model.bindings.enabled) }

  var body: some View {
    HStack(spacing: 0) {
      stage
      VStack(spacing: 0) {
        header.frame(height: 32).padding(.top, 50)
        VStack(spacing: 0) {
          ForEach(TapAction.allCases, id: \.self) { action in
            shortcut(action)
              .overlay(alignment: .bottom) {
                if action != .undo { Rectangle().fill(Studio.rule).frame(height: 1) }
              }
          }
        }
        .padding(.top, 27)
        Spacer(minLength: 0)
        footer.frame(height: 40).padding(.bottom, 29)
      }
      .padding(.horizontal, 32)
    }
    .frame(width: Studio.size.width, height: Studio.size.height)
    .background(Studio.panel)
    .foregroundStyle(Studio.white)
    .preferredColorScheme(.dark)
    .environment(\.colorScheme, .dark)
    .onChange(of: model.triggerCount) {
      guard let action = model.lastTrigger else { return }
      feedback.play([action], reduced: reduced)
    }
    .onChange(of: model.bindings) { feedback.stop() }
    .onChange(of: model.recording) { feedback.stop() }
    .onDisappear {
      feedback.stop()
      feedback.interruptRotation()
    }
  }

  private var stage: some View {
    ZStack(alignment: .topLeading) {
      RadialGradient(
        colors: [
          Color(red: 0.204, green: 0.224, blue: 0.243),
          Color(red: 0.118, green: 0.129, blue: 0.145),
          Studio.ink,
        ], center: UnitPoint(x: 0.45, y: 0.54), startRadius: 0, endRadius: 300)
      TransmitterView(
        feedback: feedback, language: lang, connected: model.powerConnected)
      VStack(alignment: .leading, spacing: 4) {
        Text(verbatim: "Vibe Mic 2S").font(.system(size: 26, weight: .semibold))
          .frame(height: 30)
        let status = model.summary
        Button {
          showingDetails = true
        } label: {
          HStack(spacing: 8) {
            Circle().fill(status.color).frame(width: 7, height: 7)
            Text(status.text).lineLimit(1).minimumScaleFactor(0.9)
          }
          .font(.system(size: 13, weight: .medium))
          .foregroundStyle(Color(white: 0.76))
          .frame(height: 20)
          .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("device.status")
        .help(lang.text("查看设备和权限", "Show device and permissions", ja: "デバイスと権限を表示"))
      }
      .frame(width: 260, alignment: .leading)
      .padding(.leading, 28).padding(.top, 51)
    }
    .frame(width: Studio.stageWidth, height: Studio.size.height)
  }

  private var header: some View {
    HStack(spacing: 6) {
      Text(lang.text("快捷键", "Shortcuts", ja: "ショートカット")).font(.system(size: 22, weight: .semibold))
      Button {
        model.reset()
      } label: {
        Image(systemName: "arrow.counterclockwise")
          .font(.system(size: 13, weight: .medium))
          .foregroundStyle(Studio.silver)
          .frame(width: 28, height: 28)
          .contentShape(Rectangle())
      }
      .buttonStyle(.plain)
      .disabled(model.recording)
      .accessibilityIdentifier("shortcuts.reset")
      .accessibilityLabel(lang.text("恢复默认快捷键", "Reset shortcuts", ja: "デフォルトに戻す"))
      .help(lang.text("恢复默认快捷键", "Reset shortcuts", ja: "デフォルトに戻す"))
      Spacer(minLength: 12)
      LanguageSwitch(model: model)
    }
  }

  private func shortcut(_ action: TapAction) -> some View {
    let title = action.title(lang)
    let key = model.bindings[action]
    let on = model.bindings.enabled(action)
    let lit = feedback.highlight == action
    let hint = lang.text("仅演示按键", "Preview this press", ja: "押下動作のみプレビュー")
    return HStack(spacing: 0) {
      Button {
        feedback.play([action], reduced: reduced)
      } label: {
        HStack(spacing: 0) {
          Image(systemName: action == .dictate ? "link" : "power")
            .font(.system(size: 18, weight: .medium))
            .frame(width: 22)
            .padding(.trailing, 16)
            .foregroundStyle(lit ? Studio.blue : Color(white: 0.86))
          VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.system(size: 15, weight: .medium))
              .foregroundStyle(lit ? Studio.blue : Studio.white)
              .frame(height: 21)
            Text(on ? key.caption(lang) : lang.text("已关闭", "Off", ja: "オフ"))
              .font(.system(size: 12))
              .foregroundStyle(lit ? Studio.blue : Studio.silver)
              .frame(height: 17)
          }
          .lineLimit(1)
          .minimumScaleFactor(0.92)
        }
        .frame(maxWidth: .infinity, minHeight: 54, alignment: .leading)
        .contentShape(Rectangle())
        .opacity(on ? 1 : 0.68)
      }
      .buttonStyle(.plain)
      .accessibilityLabel(title + " " + hint)
      .accessibilityIdentifier("preview." + action.rawValue)
      .help(hint)
      .disabled(model.recording)
      ShortcutRecorder(
        shortcut: key, language: lang, lit: lit,
        onChange: { model.assign($0, to: action) },
        onRecording: { model.setRecording($0) }
      )
      .frame(width: 112, height: 32)
      .accessibilityIdentifier("shortcut." + action.rawValue)
      Toggle(
        title,
        isOn: Binding(
          get: { model.bindings.enabled(action) },
          set: { model.setEnabled($0, for: action) })
      )
      .toggleStyle(KeySwitch())
      .frame(width: 52, alignment: .trailing)
      .disabled(model.recording)
      .help((on ? lang.text("停用", "Disable ", ja: "無効にする: ") : lang.text("启用", "Enable ", ja: "有効にする: ")) + title)
      .accessibilityIdentifier("enabled." + action.rawValue)
    }
    .frame(height: 78)
    .contentShape(Rectangle())
    .onHover { inside in
      if inside {
        feedback.hover = action
      } else if feedback.hover == action {
        feedback.hover = nil
      }
    }
  }

  private var footer: some View {
    HStack(spacing: 12) {
      Button {
        showingDetails = true
      } label: {
        HStack(spacing: 7) {
          Image(systemName: "info.circle").font(.system(size: 15))
          Text(
            model.anyPower
              ? lang.text("内录前请暂停监听", "Pause before recording", ja: "録音前に一時停止")
              : lang.text("设备与权限", "Device and access", ja: "デバイスと権限")
          )
          .font(.system(size: 13))
          .lineLimit(1)
        }
        .foregroundStyle(Color(white: 0.74))
        .frame(height: 36)
        .contentShape(Rectangle())
      }
      .buttonStyle(.plain)
      .help(lang.text("设备、权限与录音说明", "Device, permissions and recording", ja: "デバイス・権限・録音の説明"))
      .accessibilityIdentifier("device.details")
      .popover(isPresented: $showingDetails, arrowEdge: .top) {
        DeviceDetails(model: model)
      }
      Spacer(minLength: 0)
      Button(action: mainAction) {
        HStack(spacing: 7) {
          if model.preview {
            Image(systemName: feedback.demonstrating ? "stop.fill" : "play.fill")
              .font(.system(size: 12))
          }
          Text(actionTitle)
        }
      }
      .buttonStyle(ActionStyle(secondary: model.running || feedback.demonstrating))
      .disabled(model.recording || (enabled.isEmpty && !model.conflict))
      .accessibilityIdentifier("controls.primary")
    }
  }

  private var actionTitle: String {
    if model.preview {
      return feedback.demonstrating
        ? lang.text("停止演示", "Stop demo", ja: "デモ停止") : lang.text("按键演示", "Play demo", ja: "デモ再生")
    }
    if model.conflict { return lang.text("重新检查", "Check again", ja: "再確認") }
    if model.running { return lang.text("暂停监听", "Pause", ja: "一時停止") }
    if !model.permitted { return lang.text("允许访问…", "Allow access…", ja: "アクセスを許可…") }
    return lang.text("开始监听", "Start listening", ja: "開始")
  }

  private func mainAction() {
    if model.preview {
      if feedback.demonstrating {
        feedback.stop()
      } else {
        feedback.play(enabled, demo: true, reduced: reduced)
      }
    } else if model.conflict {
      model.refresh()
      showingDetails = model.conflict
    } else if !model.running && !model.permitted {
      model.requestAccess()
    } else {
      model.toggle()
    }
  }
}
