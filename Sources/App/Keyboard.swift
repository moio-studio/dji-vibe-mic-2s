import AppKit
@preconcurrency import ApplicationServices
import Carbon.HIToolbox
import OSLog
import RemoteCore

let mic2sLog = Logger(subsystem: "studio.moio.vibemic2s", category: "Mic2SButton")

extension Shortcut {
  func keycaps(in language: AppLanguage) -> [String] {
    if standalone != nil {
      if key == 63 { return [doubleTap ? "fn ×2" : "fn"] }
      let side =
        [54, 60, 61, 62].contains(key) ? language.text("右", "Right", ja: "右") : language.text("左", "Left", ja: "左")
      let symbol =
        switch key {
        case 54, 55: "⌘"
        case 56, 60: "⇧"
        case 58, 61: "⌥"
        default: "⌃"
        }
      return [side + " " + symbol]
    }
    var caps: [String] = []
    if flags.contains(.maskControl) { caps.append("⌃") }
    if flags.contains(.maskAlternate) { caps.append("⌥") }
    if flags.contains(.maskShift) { caps.append("⇧") }
    if flags.contains(.maskCommand) { caps.append("⌘") }
    let symbols: [UInt16: String] = [
      36: "↩", 48: "⇥", 49: language.text("空格", "Space", ja: "スペース"), 51: "⌫", 53: "Esc", 64: "F17",
      71: language.text("清除", "Clear", ja: "クリア"),
      76: "⌤",
      79: "F18", 80: "F19",
      90: "F20",
      96: "F5", 97: "F6", 98: "F7", 99: "F3", 100: "F8", 101: "F9", 103: "F11", 105: "F13",
      106: "F16",
      107: "F14", 109: "F10", 111: "F12", 113: "F15", 114: language.text("帮助", "Help", ja: "ヘルプ"),
      115: "↖", 116: "⇞", 117: "⌦",
      118: "F4", 119: "↘", 120: "F2", 121: "⇟", 122: "F1", 123: "←", 124: "→", 125: "↓", 126: "↑",
    ]
    return caps + [symbols[key] ?? translatedKey(in: language)]
  }

  /// VoiceOver should pronounce a shortcut even when its punctuation
  /// setting skips the modifier glyphs or the Return arrow.
  func spoken(in language: AppLanguage) -> String {
    if isDoubleFn {
      return language.text("连按两次 Fn", "Double-tap Fn", ja: "Fn 2回押し")
    }
    let names: [Character: String] = [
      "⌃": "Control", "⌥": "Option", "⇧": "Shift", "⌘": "Command",
      "↩": language.text("回车", "Return", ja: "リターン"), "⌤": language.text("数字键盘回车", "Enter", ja: "エンター"),
      "⇥": language.text("制表", "Tab", ja: "タブ"), "⌫": language.text("删除", "Delete", ja: "デリート"),
      "⌦": language.text("向前删除", "Forward Delete", ja: "フォワードデリート"), "↖": "Home", "↘": "End",
      "⇞": language.text("上一页", "Page Up", ja: "ページアップ"), "⇟": language.text("下一页", "Page Down", ja: "ページダウン"),
      "←": language.text("向左", "Left Arrow", ja: "左矢印"), "→": language.text("向右", "Right Arrow", ja: "右矢印"),
      "↓": language.text("向下", "Down Arrow", ja: "下矢印"), "↑": language.text("向上", "Up Arrow", ja: "上矢印"),
    ]
    return keycaps(in: language).map { cap in
      cap.map { names[$0] ?? String($0) }.joined()
    }.joined(separator: language.text("，", ", ", ja: "、"))
  }

  private func translatedKey(in language: AppLanguage) -> String {
    let fallback = language.text("键 \(key)", "Key \(key)", ja: "キー \(key)")
    guard let input = TISCopyCurrentASCIICapableKeyboardLayoutInputSource()?.takeRetainedValue(),
      let raw = TISGetInputSourceProperty(input, kTISPropertyUnicodeKeyLayoutData)
    else { return fallback }
    let data = Unmanaged<CFData>.fromOpaque(raw).takeUnretainedValue()
    guard let bytes = CFDataGetBytePtr(data) else { return fallback }
    let layout = UnsafeRawPointer(bytes).assumingMemoryBound(to: UCKeyboardLayout.self)
    var state: UInt32 = 0
    var length = 0
    var result = [UniChar](repeating: 0, count: 8)
    let status = UCKeyTranslate(
      layout, key, UInt16(kUCKeyActionDisplay), 0, UInt32(LMGetKbdType()),
      OptionBits(kUCKeyTranslateNoDeadKeysMask), &state, result.count, &length, &result)
    guard status == noErr, length > 0 else { return fallback }
    let label = String(utf16CodeUnits: result, count: length).uppercased()
    guard label.rangeOfCharacter(from: .controlCharacters) == nil else { return fallback }
    return label
  }
}

/// This only holds object identities for one gesture. No value, selected text,
/// screen contents or clipboard is requested from any application.
enum FocusBlockReason: Equatable {
  case none
  case selfFocused
  case secureInput
  case modifierHeld
  case accessDenied
  case concurrentInput
  case noFocus
}

struct Focus {
  let pid: pid_t
  private let window: AXUIElement?
  private let element: AXUIElement?
  private var globalFn: Bool { window == nil && element == nil }

  // Counts and elapsed time only. No key codes or mouse coordinates.
  // This also catches edits inside one shared accessibility element.
  private let inputStamp: [UInt32]
  private static let interactions: [CGEventType] = [
    .leftMouseDown, .rightMouseDown, .otherMouseDown, .keyDown, .keyUp, .flagsChanged, .scrollWheel,
  ]
  private static func activity() -> [UInt32] {
    interactions.map {
      CGEventSource.counterForEventType(.combinedSessionState, eventType: $0)
    }
  }

  // A button report may have been waiting behind a user interaction on
  // the main queue. Reject it even if both focus snapshots would match.
  static func quiet(since arrival: Int, now: Int, age: (CGEventType) -> TimeInterval) -> Bool {
    guard arrival >= 0, arrival <= now + 1, now - arrival < 170 else { return false }
    let elapsed = Double(max(0, now - arrival) + 1) / 1000
    return interactions.allSatisfy { age($0) > elapsed }
  }

  static var allowed: Bool {
    #if DVM_SDK_27_3 || (SWIFT_PACKAGE && compiler(>=6.4.4))
      if #available(macOS 27.3, *) {
        let scope = kAXTrustedCheckOptionTargetBundleIdentifier as String
        return AXIsProcessTrustedWithOptions(
          [scope: kAXTrustedCheckTargetAllApplications] as CFDictionary)
          || CGPreflightPostEventAccess()
      }
    #endif
    return AXIsProcessTrusted() || CGPreflightPostEventAccess()
  }

  static func request() {
    let prompt = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
    var options: [String: Any] = [prompt: true]
    #if DVM_SDK_27_3 || (SWIFT_PACKAGE && compiler(>=6.4.4))
      if #available(macOS 27.3, *) {
        options[kAXTrustedCheckOptionTargetBundleIdentifier as String] =
          kAXTrustedCheckTargetAllApplications
      }
    #endif
    _ = AXIsProcessTrustedWithOptions(options as CFDictionary)
  }

  // Dictation clients may leave a non-Fn modifier latched after pasting.
  // Only a standalone Fn can use an isolated event source in that case.
  static func modifiersPermit(
    _ flags: CGEventFlags, standaloneFn: Bool,
    hardware: CGEventFlags = [],
    age: (CGEventType) -> TimeInterval
  ) -> Bool {
    // NX_DEVICE L/R Control, Shift, Command, Option bits from IOLLEvent.h.
    // A real held modifier can stay quiet indefinitely. Do not bypass
    // side-specific keyboard flags, an Fn hold, or a new HID transition.
    if !standaloneFn { return flags.intersection(Shortcut.mask.union(.maskSecondaryFn)).isEmpty }
    let all = flags.union(hardware)
    guard !all.contains(.maskSecondaryFn), all.rawValue & 0x207f == 0 else { return false }
    if all.intersection(Shortcut.mask).isEmpty { return true }
    guard !flags.intersection(Shortcut.mask).isEmpty else { return false }
    return [CGEventType.keyDown, .keyUp, .flagsChanged].allSatisfy { age($0) > 0.25 }
  }

  static func residualCommand(
    _ combined: CGEventFlags, _ hardware: CGEventFlags,
    forReturn: Bool, commandDown: Bool, quietFor: Double
  ) -> Bool {
    let all = combined.union(hardware)
    let keys = Shortcut.mask.union(.maskSecondaryFn)
    return forReturn && !commandDown && quietFor >= 0.25
      && combined.intersection(keys) == .maskCommand
      && all.intersection(keys) == .maskCommand && all.rawValue & 0x207f == 0
  }

  static func supportsReturn(role: String?, subrole: String?, subroleStatus: AXError) -> Bool {
    guard role == kAXTextAreaRole || role == kAXTextFieldRole || role == kAXComboBoxRole else {
      return false
    }
    switch subroleStatus {
    case .success:
      guard let subrole else { return false }
      return subrole != kAXSecureTextFieldSubrole
    case .attributeUnsupported, .noValue:
      return true
    default:
      return false
    }
  }

  static func current(
    since arrival: Int? = nil, forFn: Bool = false, forReturn: Bool = false,
    requireElement: Bool = true
  ) -> Focus? {
    locate(since: arrival, forFn: forFn, forReturn: forReturn, requireElement: requireElement).focus
  }

  static func locate(
    since arrival: Int? = nil, forFn: Bool = false, forReturn: Bool = false,
    requireElement: Bool = true
  ) -> (focus: Focus?, reason: FocusBlockReason) {
    let started = uptimeMS()
    guard allowed else {
      if forFn { mic2sLog.notice("Fn blocked: accessibility denied") }
      return (nil, .accessDenied)
    }
    guard !IsSecureEventInputEnabled() else {
      if forFn { mic2sLog.notice("Fn blocked: secure input enabled") }
      return (nil, .secureInput)
    }
    guard let app = NSWorkspace.shared.frontmostApplication, !app.isTerminated else {
      if forFn { mic2sLog.notice("Fn blocked: no frontmost app") }
      return (nil, .noFocus)
    }
    guard app.processIdentifier != getpid() else {
      if forFn { mic2sLog.notice("Fn blocked: Vibe Mic 2S is focused") }
      return (nil, .selfFocused)
    }
    let combined = CGEventSource.flagsState(.combinedSessionState)
    let hardware = CGEventSource.flagsState(.hidSystemState)
    let ordinary = modifiersPermit(
      combined, standaloneFn: forFn && CGPreflightPostEventAccess(),
      hardware: hardware,
      age: { CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: $0) })
    // Dictation may also leave CGEventSource.keyState(.hidSystemState, 55) set.
    // Only the sided NX_DEVICE bits distinguished that state from the keyboard.
    let held = forReturn && combined.union(hardware).rawValue & 0x207f != 0
    let special =
      !ordinary
      && residualCommand(
        combined, hardware, forReturn: forReturn,
        commandDown: held,
        quietFor: [CGEventType.flagsChanged, .keyDown, .keyUp].map {
          CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: $0)
        }.min() ?? 0)
    guard !held, ordinary || special else {
      mic2sLog.notice("Blocked modifier, command held: \(held,privacy:.public)")
      return (nil, .modifierHeld)
    }
    let stamp = activity()
    if let arrival,
      !quiet(
        since: arrival, now: uptimeMS(),
        age: {
          CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: $0)
        })
    {
      if forFn { mic2sLog.notice("Fn blocked: concurrent input") }
      return (nil, .concurrentInput)
    }
    // A global Fn tap has no text target. Only skip querying the editor
    // when macOS specifically authorizes event posting. Keep all other
    // shortcuts on the original window + focused-element checks.
    if forFn && CGPreflightPostEventAccess() {
      return (Focus(pid: app.processIdentifier, window: nil, element: nil, inputStamp: stamp), .none)
    }
    let target = AXUIElementCreateApplication(app.processIdentifier)
    AXUIElementSetMessagingTimeout(target, forReturn ? 0.15 : 0.12)
    var trustworthy = true
    func identity(_ name: String) -> AXUIElement? {
      var ref: CFTypeRef?
      let code = AXUIElementCopyAttributeValue(target, name as CFString, &ref)
      if code == .apiDisabled || code == .cannotComplete || code == .invalidUIElement {
        trustworthy = false
      }
      guard code == .success, let ref, CFGetTypeID(ref) == AXUIElementGetTypeID() else {
        return nil
      }
      return (ref as! AXUIElement)
    }
    let window = identity(kAXFocusedWindowAttribute)
    let element = identity(kAXFocusedUIElementAttribute)
    let budget = forReturn ? 250 : 220
    let alive = stamp == activity()
      && uptimeMS() - started < budget
      && NSWorkspace.shared.frontmostApplication?.processIdentifier == app.processIdentifier
    guard alive else {
      mic2sLog.notice("Focus check expired or input changed (elapsed=\(uptimeMS() - started, privacy: .public)ms)")
      return (nil, .concurrentInput)
    }
    // Allow ordinary shortcuts (including Return and Cmd+Z) in apps whose
    // Accessibility tree is slow or omits kAXFocusedUIElementAttribute (Electron,
    // Chromium, Orca, canvas views), as long as the frontmost app, window, and
    // input stamp stay stable. Residual-command Return still requires a verified
    // non-secure text element.
    if requireElement || special {
      guard trustworthy, let window, let element else {
        mic2sLog.notice("No stable input focus (return=\(forReturn, privacy: .public), special=\(special, privacy: .public), trust=\(trustworthy, privacy: .public), win=\(window != nil, privacy: .public), el=\(element != nil, privacy: .public))")
        return (nil, .noFocus)
      }
      if special {
        var role: CFTypeRef?
        var subrole: CFTypeRef?
        let rc = AXUIElementCopyAttributeValue(element, kAXRoleAttribute as CFString, &role)
        let subrc = AXUIElementCopyAttributeValue(element, kAXSubroleAttribute as CFString, &subrole)
        guard rc == .success,
          supportsReturn(role: role as? String, subrole: subrole as? String, subroleStatus: subrc),
          !IsSecureEventInputEnabled(), activity() == stamp, uptimeMS() - started < budget,
          NSWorkspace.shared.frontmostApplication?.processIdentifier == app.processIdentifier
        else {
          mic2sLog.notice("Residual command outside verified text field")
          return (nil, .noFocus)
        }
        mic2sLog.notice("Text input: isolated Return")
      }
    }
    return (Focus(pid: app.processIdentifier, window: window, element: element, inputStamp: stamp), .none)

  }

  /// Construct the entire chord before posting anything, including releases.
  static func events(for shortcut: Shortcut, isolate: Bool = false) -> [CGEvent] {
    let state: CGEventSourceStateID =
      shortcut.isFn && !isolate ? .combinedSessionState : .privateState
    guard let source = CGEventSource(stateID: state) else { return [] }
    var sequence: [CGEvent] = []
    for step in shortcut.strokes {
      guard
        let event = CGEvent(
          keyboardEventSource: source, virtualKey: step.key,
          keyDown: step.pressed)
      else { return [] }
      if step.modifier { event.type = .flagsChanged }
      event.flags = step.flags
      sequence.append(event)
    }
    return sequence
  }

  // Enqueue Fn releases independently of gesture cancellation.
  // Single Fn: down at 0ms, up at 24ms.
  // Double Fn (macOS built-in Dictation): 0ms down, 28ms up, 120ms down, 148ms up.
  static func post(
    _ sequence: [CGEvent], for shortcut: Shortcut,
    emit: @escaping (CGEvent) -> Void,
    later: (Int, @escaping @MainActor () -> Void) -> Void
  ) {
    if shortcut.isDoubleFn, sequence.count == 4 {
      let up1 = sequence[1]
      let down2 = sequence[2]
      let up2 = sequence[3]
      emit(sequence[0])
      later(28) { emit(up1) }
      later(120) { emit(down2) }
      later(148) { emit(up2) }
      return
    }
    guard shortcut == .fnSingle, sequence.count == 2 else {
      sequence.forEach(emit)
      return
    }
    let release = sequence[1]
    emit(sequence[0])
    later(24) { emit(release) }
  }

  func send(_ shortcut: Shortcut) -> Bool {
    let started = uptimeMS()
    let isReturn = shortcut == Shortcut(36)
    let isFn = shortcut.isFn
    guard !globalFn || isFn,
      let end = Self.current(
        forFn: globalFn, forReturn: isReturn, requireElement: false),
      pid == end.pid, inputStamp == end.inputStamp,
      (window == nil || end.window == nil || window == end.window),
      (element == nil || end.element == nil || element == end.element)
    else { return false }
    let isolate =
      globalFn && isFn
      && !CGEventSource.flagsState(.combinedSessionState).intersection(Shortcut.mask).isEmpty
    let sequence = Self.events(for: shortcut, isolate: isolate)
    if isolate { mic2sLog.notice("Isolated standalone Fn") }
    guard !sequence.isEmpty, Self.activity() == inputStamp,
      NSWorkspace.shared.frontmostApplication?.processIdentifier == pid,
      !IsSecureEventInputEnabled(), uptimeMS() - started < (isReturn ? 250 : 220)
    else { return false }
    Self.post(sequence, for: shortcut, emit: { $0.post(tap: .cghidEventTap) }) { delay, step in
      DispatchQueue.main.asyncAfter(deadline: .now() + .milliseconds(delay)) {
        step()
        if shortcut.isDoubleFn && delay == 148 {
          mic2sLog.notice("Double Fn sequence completed")
        } else if !shortcut.isDoubleFn {
          mic2sLog.notice("Fn up posted")
        }
      }
      if delay == 24 || delay == 28 {
        if shortcut.isDoubleFn {
          mic2sLog.notice("Double Fn sequence started")
        } else {
          mic2sLog.notice("Fn down posted")
        }
      }
    }
    if !isFn {
      mic2sLog.notice("Chord posted: key=\(shortcut.key, privacy: .public) mods=\(shortcut.modifiers, privacy: .public) strokes=\(sequence.count, privacy: .public)")
    }
    return true
  }
}
