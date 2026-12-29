import AppKit
import Combine
import IOKit.hid
import RemoteCore

nonisolated func uptimeMS() -> Int { Int(ProcessInfo.processInfo.systemUptime * 1000) }

/// A preview never touches permissions, user bindings, USB or keyboard output.
final class AppModel: ObservableObject {
  @Published private(set) var bindings: Bindings
  @Published private(set) var running = false
  @Published private(set) var recording = false
  @Published private(set) var conflict = false
  @Published private(set) var trusted = false
  @Published private(set) var monitored = false
  @Published private(set) var language: AppLanguage
  @Published private(set) var lastTrigger: TapAction?
  @Published private(set) var triggerCount: UInt = 0
  @Published private(set) var detectCount: UInt = 0
  @Published private(set) var lastPress: LivePress?
  @Published private(set) var receiverState: DeviceStatus = .idle
  @Published private(set) var powerState: DeviceStatus = .idle
  @Published private var event: LastEvent = .none
  var receiver: String { receiverState.text(in: language) }
  var power: String { powerState.text(in: language) }
  var lastEvent: String { event.text(in: language) }
  var receiverConnected: Bool { receiverState == .connected }
  var powerConnected: Bool { powerState == .connected }
  let preview: Bool
  private let defaults: UserDefaults?
  private var sleeping = false
  private var shuttingDown = false
  private var inMenu = false
  private var pending: (action: TapAction, focus: Focus?, reason: FocusBlockReason)?
  private var nextSend = 0
  private let loop = PowerLoop()
  private lazy var hid = Receiver(
    status: { [weak self] status in
      self?.receiverState = status
      mic2sLog.notice("HID receiver state: \(String(describing: status), privacy: .public)")
    },
    tap: { [weak self] in self?.pair() })
  static let previousIDs: Set<String> = Instance.conflictingIDs

  init(preview: Bool = false, defaults: UserDefaults? = nil) {
    self.preview = preview
    let storage = preview ? nil : (defaults ?? UserDefaults.standard)
    self.defaults = storage
    language = storage?.string(forKey: AppLanguage.defaultsKey)
      .flatMap(AppLanguage.init(rawValue:)) ?? .preferred()
    bindings = storage.map(Bindings.load(from:)) ?? Bindings()
    if preview {
      receiverState = .preview
      powerState = .preview
    } else {
      refresh()
    }
  }

  func setLanguage(_ value: AppLanguage) {
    language = value
    defaults?.set(value.rawValue, forKey: AppLanguage.defaultsKey)
  }

  var needsHID: Bool { bindings.enabled(.dictate) }
  var anyPower: Bool { bindings.enabled(.send) || bindings.enabled(.undo) }
  var permitted: Bool { trusted && (!needsHID || monitored) }
  private var active: Bool {
    running && !preview && !shuttingDown && !sleeping && !conflict && !recording && permitted
  }

  static var legacyRunning: Bool { Instance.conflictingRunning }

  func refresh() {
    guard !preview, !shuttingDown else { return }
    let busy = Self.legacyRunning
    if busy {
      if !conflict || running {
        conflict = true
        running = false
        reconnect()
      }
      return
    }
    let access = Focus.allowed
    let monitor = IOHIDCheckAccess(kIOHIDRequestTypeListenEvent) == kIOHIDAccessTypeGranted
    guard busy != conflict || access != trusted || monitor != monitored else { return }
    conflict = busy
    trusted = access
    monitored = monitor
    if busy || !permitted { running = false }
    reconnect()
  }

  func requestAccess() {
    refresh()
    guard !preview, !conflict, !shuttingDown else { return }
    if needsHID && !monitored {
      if IOHIDCheckAccess(kIOHIDRequestTypeListenEvent) == kIOHIDAccessTypeUnknown {
        _ = IOHIDRequestAccess(kIOHIDRequestTypeListenEvent)
      } else {
        openPrivacy("ListenEvent")
      }
    } else if !trusted {
      Focus.request()
      if !Focus.allowed { openPrivacy("Accessibility") }
    }
  }

  private func openPrivacy(_ section: String) {
    if let url = URL(
      string: "x-apple.systempreferences:com.apple.preference.security?Privacy_" + section)
    {
      NSWorkspace.shared.open(url)
    }
  }

  func toggle() {
    refresh()
    guard !preview, !shuttingDown, !conflict, !recording else { return }
    if !running {
      guard anyPower || needsHID else {
        event = .needsAction
        return
      }
      guard permitted else {
        requestAccess()
        return
      }
    }
    running.toggle()
    reconnect()
    event = running ? .listening : .paused
  }

  func setEnabled(_ enabled: Bool, for action: TapAction) {
    bindings.setEnabled(enabled, for: action)
    save()
  }

  func assign(_ shortcut: Shortcut, to action: TapAction) -> Bool {
    guard bindings.assign(shortcut, to: action) else {
      event = .invalidShortcut
      return false
    }
    save()
    return true
  }

  func reset() {
    bindings = Bindings()
    save()
    event = .reset
  }

  private func save() {
    guard let defaults else {
      event = .previewOnly
      return
    }
    bindings.save(to: defaults)
    if !permitted || (!anyPower && !needsHID) { running = false }
    reconnect()
    event = .saved
  }

  func setRecording(_ value: Bool) {
    guard recording != value else { return }
    recording = value
    reconnect()
  }

  func suspend(_ value: Bool) {
    sleeping = value
    reconnect()
  }

  func menuVisible(_ visible: Bool) {
    inMenu = visible
    pending = nil
  }

  func shutdown(_ done: @escaping @MainActor () -> Void) {
    shuttingDown = true
    running = false
    reconnect()
    loop.drain(done)
  }

  private func reconnect() {
    guard !preview else { return }
    pending = nil
    loop.stop()
    hid.stop()
    guard active else {
      let reason: DeviceStatus = conflict ? .conflict : recording ? .recordingShortcut : .paused
      receiverState = reason
      powerState = reason
      return
    }
    receiverState = needsHID ? .waitingForReceiver : .disabled
    powerState = anyPower ? .waitingForTransmitter : .disabled
    if needsHID { hid.start() }
    if anyPower { loop.start(self) }
  }

  func updatePower(_ status: Int32) {
    let next: DeviceStatus
    switch Int(status) {
    case Ready: next = .connected
    case Busy: next = .recording
    case Unsafe: next = .unsafeSettings
    case NoSpace: next = .full
    case WrongDevice: next = .wrongDevice
    case HardwareError:
      running = false
      reconnect()
      powerState = .restoreFailed
      event = .checkTransmitter
      mic2sLog.notice("Power telemetry state: restoreFailed (code=\(status, privacy: .public))")
      return
    default: next = .waitingForTransmitter
    }
    if powerState != next {
      mic2sLog.notice("Power telemetry state: \(String(describing: next), privacy: .public) (code=\(status, privacy: .public))")
    }
    powerState = next
  }

  private func target(_ action: TapAction, at time: Int) -> (focus: Focus?, reason: FocusBlockReason) {
    guard active, !inMenu, bindings.enabled(action), time >= nextSend else { return (nil, .noFocus) }
    let key = bindings[action]
    let isReturn = key == Shortcut(36)
    return Focus.locate(since: time, forFn: key.isFn, forReturn: isReturn, requireElement: isReturn)
  }

  private func post(_ action: TapAction, to focus: Focus?, blockReason: FocusBlockReason = .noFocus) {
    let key = bindings[action]
    guard active, !inMenu, uptimeMS() >= nextSend, let focus, focus.send(key) else {
      let reason: FocusBlockReason = focus != nil ? .concurrentInput : blockReason
      didDetect(action, outcome: .skipped(reason))
      event = .inputChanged
      mic2sLog.notice("Button detected (\(action.rawValue, privacy: .public)), key skipped: \(String(describing: reason), privacy: .public)")
      return
    }
    if key.isDoubleFn {
      nextSend = uptimeMS() + 165
    } else if key.isFn {
      nextSend = uptimeMS() + 25
    }
    didSend(action, key: key)
  }

  private func didDetect(_ action: TapAction, outcome: PressOutcome) {
    lastPress = LivePress(action: action, outcome: outcome, timestamp: Date())
    lastTrigger = action
    detectCount &+= 1
  }

  func didSend(_ action: TapAction, key: Shortcut) {
    event = .sent(key)
    didDetect(action, outcome: .sent(key))
    triggerCount &+= 1
    mic2sLog.notice("Button detected (\(action.rawValue, privacy: .public)), sent keycode=\(key.key, privacy: .public)")
  }

  private func pair() {
    pending = nil
    let hit = target(.dictate, at: uptimeMS())
    post(.dictate, to: hit.focus, blockReason: hit.reason)
  }

  func capture(_ action: TapAction, at stamp: Int) {
    let hit = target(action, at: stamp)
    pending = (action, hit.focus, hit.reason)
  }

  func finish(_ action: TapAction, at stamp: Int, result: Int32) {
    defer { pending = nil }
    guard
      PowerDecision.mayPost(result: result, elapsed: uptimeMS() - stamp, active: active && !inMenu)
    else {
      didDetect(action, outcome: .unconfirmed)
      event = .skipped
      return
    }
    if let pending, pending.action == action {
      post(action, to: pending.focus, blockReason: pending.reason)
    } else {
      post(action, to: nil, blockReason: .noFocus)
    }
  }
}
