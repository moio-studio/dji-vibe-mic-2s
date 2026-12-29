import AppKit
import RemoteCore
import SwiftUI

extension MenuApp {
  static func check() {
    func allows(
      _ combined: CGEventFlags, _ hardware: CGEventFlags, _ forReturn: Bool = true,
      _ held: Bool = false, _ age: Double = 1.5
    ) -> Bool {
      Focus.residualCommand(
        combined, hardware, forReturn: forReturn, commandDown: held, quietFor: age)
    }
    precondition(
      !Focus.modifiersPermit(
        .maskCommand, standaloneFn: false, hardware: .maskCommand, age: { _ in 1.5 }))
    precondition(allows(.maskCommand, .maskCommand))
    let stuck = CGEventFlags(rawValue: 0x100100)
    let sideBits = stuck.rawValue & 0x207f
    precondition(allows(stuck, stuck, true, sideBits != 0))
    for raw: UInt64 in [0x100108, 0x100110, 0x100118] {
      let real = CGEventFlags(rawValue: raw)
      precondition(!allows(real, stuck, true, real.rawValue & 0x207f != 0))
    }
    precondition(!allows(.maskCommand, .maskCommand, false))
    precondition(!allows(.maskCommand, .maskCommand, true, true))
    precondition(!allows(.maskCommand, .maskCommand, true, false, 0.1))
    for bit: UInt64 in [1, 2, 4, 8, 16, 32, 64, 8192, 0x800000, 0x20000, 0x40000, 0x80000] {
      let flags = CGEventFlags(rawValue: bit)
      precondition(!allows(.maskCommand, flags))
      precondition(!allows(.maskCommand.union(flags), []))
    }
    precondition(
      Focus.supportsReturn(role: "AXTextArea", subrole: "AXUnknown", subroleStatus: .success))
    precondition(
      Focus.supportsReturn(role: "AXTextArea", subrole: nil, subroleStatus: .attributeUnsupported))
    precondition(Focus.supportsReturn(role: "AXTextField", subrole: nil, subroleStatus: .noValue))
    precondition(
      Focus.supportsReturn(role: "AXComboBox", subrole: "AXUnknown", subroleStatus: .success))
    for role in ["AXTextArea", "AXTextField", "AXComboBox"] {
      precondition(
        !Focus.supportsReturn(role: role, subrole: "AXSecureTextField", subroleStatus: .success))
      precondition(!Focus.supportsReturn(role: role, subrole: nil, subroleStatus: .cannotComplete))
    }
    for role in ["AXButton", "AXGroup", "AXWebArea", "AXWindow", "AXMenuItem", "AXStaticText"] {
      precondition(!Focus.supportsReturn(role: role, subrole: nil, subroleStatus: .noValue))
    }
    let events = Focus.events(for: .standard(.send))
    precondition(events.count == 2 && events[0].type == .keyDown && events[1].type == .keyUp)
    precondition(
      events.allSatisfy { $0.flags.isEmpty && $0.getIntegerValueField(.keyboardEventKeycode) == 36 }
    )
    let cmdZEvents = Focus.events(for: .standard(.undo))
    precondition(cmdZEvents.count == 4)
    precondition(cmdZEvents.map(\.type) == [.flagsChanged, .keyDown, .keyUp, .flagsChanged])
    precondition(cmdZEvents[1].flags.contains(.maskCommand) && cmdZEvents[1].getIntegerValueField(.keyboardEventKeycode) == 6)
    if AppModel.legacyRunning {
      let blocked = AppModel()
      precondition(blocked.conflict && !blocked.running)
      print("PASS existing listener detected. No USB or permissions acquired")
    }
    precondition(Receiver.vendor == 0x2ca3)
    precondition(Receiver.productIDs == [0x4015, 0x4115])
    precondition(Receiver.isSupportedProduct(0x4015))
    precondition(Receiver.isSupportedProduct(0x4115))
    precondition(!Receiver.isSupportedProduct(0x4014))
    precondition(!Receiver.isSupportedProduct(0x9999))
    let matchDicts = Receiver.matchingDictionaries(location: 0x123456)
    precondition(matchDicts.count == 2)
    precondition(matchDicts.map { $0[kIOHIDProductIDKey] as? Int } == [0x4015, 0x4115])
    precondition(matchDicts.allSatisfy {
      ($0[kIOHIDVendorIDKey] as? Int) == 0x2ca3
        && ($0[kIOHIDLocationIDKey] as? UInt32) == 0x123456
        && ($0[kIOHIDTransportKey] as? String) == "USB"
        && ($0[kIOHIDPrimaryUsagePageKey] as? Int) == 12
        && ($0[kIOHIDPrimaryUsageKey] as? Int) == 1
    })
    precondition(Instance.conflictingIDs.contains("local.dji-vibe-mic"))
    precondition(Instance.conflictingIDs.contains("io.github.dji-vibe-mic.mic3"))
    precondition(Instance.conflictingIDs.contains("io.github.dji-vibe-mic.mic3.power"))
    precondition(Instance.conflictingNames.contains("Vibe Mic 3"))
    precondition(Instance.conflictingNames.contains("Mic3 Power"))
    let model = AppModel(preview: true)
    model.toggle()
    model.requestAccess()
    model.refresh()
    precondition(!model.running && !model.monitored && !model.trusted)
    precondition(!model.assign(Shortcut(36), to: .dictate))
    precondition(model.assign(Shortcut(2, [.maskControl, .maskAlternate]), to: .dictate))
    precondition(model.needsHID && !model.anyPower)
    model.setEnabled(true, for: .send)
    precondition(model.bindings.enabled(.send) && model.anyPower && model.needsHID)
    model.setEnabled(false, for: .send)
    precondition(!model.bindings.enabled(.send) && !model.anyPower && model.needsHID)
    model.reset()
    precondition(model.bindings == Bindings())
    precondition(PowerDecision.action(2) == .send && PowerDecision.action(3) == .undo)
    for code in [0, 1, 4, 5, 6, 7, 8, 9] { precondition(PowerDecision.action(Int32(code)) == nil) }
    for code in 0...9 {
      for age in [-1, 0, 649, 650] {
        for active in [true, false] {
          let permit = PowerDecision.mayPost(result: Int32(code), elapsed: age, active: active)
          precondition(permit == (active && code == 1 && age >= 0 && age < 650))
        }
      }
    }
    var emitted: [CGEventType] = []
    var scheduled: (() -> Void)?
    Focus.post(
      Focus.events(for: Shortcut(63)), for: Shortcut(63), emit: { emitted.append($0.type) }
    ) {
      delay, release in
      precondition(delay == 24)
      scheduled = release
    }
    precondition(emitted == [.flagsChanged])
    scheduled?()
    precondition(emitted == [.flagsChanged, .flagsChanged])
    var doubleEvents: [(CGEventType, Int)] = []
    var doubleTasks: [(Int, () -> Void)] = []
    let doubleSeq = Focus.events(for: .fnDouble)
    precondition(doubleSeq.count == 4 && doubleSeq.allSatisfy { $0.type == .flagsChanged })
    Focus.post(
      doubleSeq, for: .fnDouble, emit: { doubleEvents.append(($0.type, Int($0.flags.contains(.maskSecondaryFn) ? 1 : 0))) }
    ) { delay, step in
      doubleTasks.append((delay, step))
    }
    precondition(doubleEvents.count == 1 && doubleEvents[0].1 == 1)
    precondition(doubleTasks.map(\.0) == [28, 120, 148])
    for task in doubleTasks { task.1() }
    precondition(doubleEvents.map(\.1) == [1, 0, 1, 0])
    print(
      "PASS focus, modifiers, text roles, secure fields, Return, Fn/Double-Fn timing, action routing, expiry, preview isolation"
    )
    checkLanguage()
    if CommandLine.arguments.contains("--render") { render() }
  }

  // --render also exercises the real Metal pipeline instead of accepting the fallback image.
  private static func checkTransmitter() {
    precondition(MemoryLayout<MicPose>.stride == 8 * MemoryLayout<Float>.stride)
    let renderer: TransmitterRenderer
    do { renderer = try TransmitterRenderer() } catch {
      preconditionFailure("Metal unavailable: \(error)")
    }
    let neutral = MicPose()
    func pixels(_ pose: MicPose) -> Data {
      let image = renderer.render(pose, side: 224)!
      let data = image.dataProvider!.data! as Data
      precondition(data.count == 224 * 224 * 4)
      let opaque = stride(from: 3, to: data.count, by: 4).filter { data[$0] == 255 }.count
      precondition((9000...40000).contains(opaque))
      return data
    }
    let resting = pixels(neutral)
    let power = pixels(MicPose(power: 1))
    let link = pixels(MicPose(link: 1))
    precondition(resting != link && resting != power && power != link)
    let rear = MicPose(yaw: .pi - 0.6, pitch: -0.38)
    precondition(pixels(rear) != resting)
    precondition(pixels(MicPose(yaw: -.pi / 2)) != resting)
    let upper = CGPoint(x: 230, y: 164)
    let lower = CGPoint(x: 215, y: 221)
    precondition(neutral.button(at: upper, size: 296, double: false) == .send)
    precondition(neutral.button(at: upper, size: 296, double: true) == .undo)
    precondition(neutral.button(at: lower, size: 296, double: false) == .dictate)
    precondition(neutral.button(at: .zero, size: 296, double: false) == nil)
    precondition(rear.button(at: upper, size: 296, double: false) == nil)
    print("PASS Metal model, three orientations, distinct switches and projected hit targets")
  }

  // Render the real AppKit controls, without displaying a window or capturing the desktop.
  private static func render() {
    let app = NSApplication.shared
    app.setActivationPolicy(.prohibited)
    checkTransmitter()
    let model = AppModel(preview: true)
    let pane = makeWindow(model: model)
    let view = pane.contentView!
    let rect = NSRect(origin: .zero, size: Studio.size)
    for language in AppLanguage.allCases {
      model.setLanguage(language)
      view.layoutSubtreeIfNeeded()
      pane.displayIfNeeded()
      RunLoop.current.run(until: Date().addingTimeInterval(0.25))
      view.layoutSubtreeIfNeeded()
      precondition(view.bounds.size == Studio.size)
      let rep = view.bitmapImageRepForCachingDisplay(in: rect)!
      view.cacheDisplay(in: rect, to: rep)
      let data = rep.representation(using: .png, properties: [:])!
      let name = switch language {
      case .english: "preview-en.png"
      case .japanese: "preview-ja.png"
      case .chinese: "preview-zh.png"
      }
      let url = URL(fileURLWithPath: name)
      try! data.write(to: url, options: .atomic)
    }
    print("PASS native window size and all three preview renders")
  }
}
