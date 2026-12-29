import AppKit
import Combine
import RemoteCore
import SwiftUI

@main
final class MenuApp: NSObject, NSApplicationDelegate, NSMenuDelegate {
  static let delegate = MenuApp()
  private let instance = Instance()
  private let preview = CommandLine.arguments.contains("--preview")
  private lazy var model = AppModel(preview: preview)
  private lazy var item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
  private var window: NSWindow?
  private var languageObserver: AnyCancellable?
  private var sessionInactive = false
  private var asleep = false
  private var closing = false

  static func main() {
    if CommandLine.arguments.contains("--self-test") {
      Self.check()
      return
    }
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    app.delegate = delegate
    app.run()
  }

  func applicationDidFinishLaunching(_ notification: Notification) {
    guard preview || instance.acquire() else {
      instance.activateOwner()
      NSApp.terminate(nil)
      return
    }
    let menu = NSMenu()
    menu.delegate = self
    item.menu = menu
    languageObserver = model.$language.removeDuplicates().sink { [weak self] _ in
      DispatchQueue.main.async { [weak self] in
        guard let self else { return }
        self.window?.title = self.model.windowTitle
        self.updateIcon()
      }
    }
    updateIcon()
    show()
    guard !preview else { return }
    let center = NSWorkspace.shared.notificationCenter
    for event in [
      NSWorkspace.willSleepNotification, NSWorkspace.didWakeNotification,
      NSWorkspace.sessionDidResignActiveNotification,
      NSWorkspace.sessionDidBecomeActiveNotification,
      NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification,
    ] {
      center.addObserver(self, selector: #selector(workspaceChanged), name: event, object: nil)
    }
    Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
      MainActor.assumeIsolated {
        MenuApp.delegate.model.refresh()
        MenuApp.delegate.updateIcon()
      }
    }
  }

  @objc private func workspaceChanged(_ note: Notification) {
    switch note.name {
    case NSWorkspace.willSleepNotification: asleep = true
    case NSWorkspace.didWakeNotification: asleep = false
    case NSWorkspace.sessionDidResignActiveNotification: sessionInactive = true
    case NSWorkspace.sessionDidBecomeActiveNotification: sessionInactive = false
    default:
      model.refresh()
      return
    }
    model.suspend(asleep || sessionInactive)
  }

  private func updateIcon() {
    let symbol = model.running ? "mic.fill" : "pause.circle"
    item.button?.image = NSImage(systemSymbolName: symbol, accessibilityDescription: "Vibe Mic 2S")
    item.button?.toolTip = "Vibe Mic 2S\n" + model.receiver + "\n" + model.power
  }

  func menuWillOpen(_ menu: NSMenu) {
    model.menuVisible(true)
    menu.removeAllItems()
    func row(_ title: String, _ action: Selector? = nil, key: String = "") {
      menu.addItem(withTitle: title, action: action, keyEquivalent: key).target = self
    }
    let lang = model.language
    row("Vibe Mic 2S")
    row(lang.text("USB 接收器", "USB receiver", ja: "USB 受信機") + "    " + model.receiver)
    row(lang.text("电源键", "Power button", ja: "電源ボタン") + "    " + model.power)
    menu.addItem(.separator())
    for action in TapAction.allCases {
      let key =
        model.bindings.enabled(action)
        ? model.bindings[action].keycaps(in: lang).joined() : lang.text("已关闭", "Off", ja: "オフ")
      row(action.title(lang) + "    " + key)
    }
    menu.addItem(.separator())
    row(lang.text("按键设置…", "Shortcuts…", ja: "ショートカット設定…"), #selector(show), key: ",")
    let picker = NSMenu()
    for language in AppLanguage.allCases {
      let choice = picker.addItem(
        withTitle: language.displayName,
        action: #selector(changeLanguage(_:)), keyEquivalent: "")
      choice.target = self
      choice.representedObject = language.rawValue
      choice.state = language == lang ? .on : .off
    }
    let languageItem = menu.addItem(
      withTitle: lang.text("语言", "Language", ja: "言語"), action: nil, keyEquivalent: "")
    languageItem.submenu = picker
    if !model.conflict && !preview {
      row(
        model.running ? lang.text("暂停监听", "Pause", ja: "一時停止") : lang.text("开始监听", "Start listening", ja: "開始"),
        #selector(toggle))
    }
    row(lang.text("退出 Vibe Mic 2S", "Quit Vibe Mic 2S", ja: "Vibe Mic 2S を終了"), #selector(quit), key: "q")
  }

  @objc private func changeLanguage(_ item: NSMenuItem) {
    guard let raw = item.representedObject as? String, let lang = AppLanguage(rawValue: raw) else {
      return
    }
    model.setLanguage(lang)
  }

  func menuDidClose(_ menu: NSMenu) { model.menuVisible(false) }
  @objc private func toggle() {
    model.toggle()
    updateIcon()
  }
  @objc private func quit() { NSApp.terminate(nil) }

  static func makeWindow(model: AppModel) -> NSWindow {
    let rect = NSRect(origin: .zero, size: Studio.size)
    let pane = NSWindow(
      contentRect: rect,
      styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView],
      backing: .buffered, defer: false)
    pane.title = model.windowTitle
    pane.titleVisibility = .hidden
    pane.titlebarAppearsTransparent = true
    pane.titlebarSeparatorStyle = .none
    pane.appearance = NSAppearance(named: .darkAqua)
    pane.backgroundColor = .black
    pane.isReleasedWhenClosed = false
    let host = NSHostingView(rootView: SettingsView(model: model))
    host.safeAreaRegions = []
    host.sizingOptions = []
    host.frame = rect
    pane.contentView = host
    pane.setContentSize(Studio.size)
    return pane
  }

  @objc private func show() {
    if window == nil {
      window = Self.makeWindow(model: model)
      window?.center()
    }
    NSApp.activate(ignoringOtherApps: true)
    window?.makeKeyAndOrderFront(nil)
  }

  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool
  {
    show()
    return true
  }

  func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
    if closing { return .terminateLater }
    closing = true
    model.shutdown { NSApp.reply(toApplicationShouldTerminate: true) }
    return .terminateLater
  }
}

extension AppModel {
  var windowTitle: String {
    preview
      ? language.text("Vibe Mic 2S 离线预览", "Vibe Mic 2S Offline Preview", ja: "Vibe Mic 2S オフラインプレビュー")
      : language.text("Vibe Mic 2S 按键设置", "Vibe Mic 2S Shortcuts", ja: "Vibe Mic 2S ショートカット")
  }
}
