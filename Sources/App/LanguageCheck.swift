import Foundation
import RemoteCore

extension MenuApp {
  static func checkLanguage() {
    precondition(AppLanguage.preferred(["zh-Hans-CN", "en"]) == .chinese)
    precondition(AppLanguage.preferred(["ja-JP", "zh-HK"]) == .japanese)
    precondition(AppLanguage.preferred(["en-GB", "zh-Hans"]) == .english)
    precondition(AppLanguage.preferred(["ja-JP"]) == .japanese)
    precondition(AppLanguage.preferred(["fr-FR", "zh-HK"]) == .chinese)
    precondition(AppLanguage.preferred(["fr-FR"]) == .english)
    precondition(AppLanguage.preferred([]) == .english)
    precondition(AppLanguage.allCases == [.english, .japanese, .chinese])

    func hasHan(_ text: String) -> Bool {
      text.range(of: #"\p{Han}"#, options: .regularExpression) != nil
    }
    func hasJapanese(_ text: String) -> Bool {
      text.range(of: #"\p{Hiragana}|\p{Katakana}|\p{Han}"#, options: .regularExpression) != nil
    }
    func checkTriple(_ zh: String, _ en: String, _ ja: String) {
      precondition(hasHan(zh) && !hasHan(en) && !en.isEmpty && hasJapanese(ja) && !ja.isEmpty)
    }
    for code: UInt16 in [49, 54, 55, 71, 114] {
      let shortcut = Shortcut(code)
      checkTriple(
        shortcut.keycaps(in: .chinese).joined(),
        shortcut.keycaps(in: .english).joined(),
        shortcut.keycaps(in: .japanese).joined())
      checkTriple(
        shortcut.spoken(in: .chinese),
        shortcut.spoken(in: .english),
        shortcut.spoken(in: .japanese))
    }
    for code: UInt16 in [36, 48, 51, 76, 117, 123, 124, 125, 126] {
      let shortcut = Shortcut(code)
      checkTriple(
        shortcut.spoken(in: .chinese),
        shortcut.spoken(in: .english),
        shortcut.spoken(in: .japanese))
    }
    checkTriple(
      Shortcut.fnDouble.spoken(in: .chinese),
      Shortcut.fnDouble.spoken(in: .english),
      Shortcut.fnDouble.spoken(in: .japanese))
    checkTriple(
      Shortcut.fnDouble.caption(.chinese),
      Shortcut.fnDouble.caption(.english),
      Shortcut.fnDouble.caption(.japanese))
    for action in TapAction.allCases {
      checkTriple(action.title(.chinese), action.title(.english), action.title(.japanese))
      if action.isExperimental {
        checkTriple(
          action.experimentalBadge(.chinese)!,
          action.experimentalBadge(.english)!,
          action.experimentalBadge(.japanese)!)
      } else {
        precondition(action.experimentalBadge(.english) == nil)
      }
    }
    for status in DeviceStatus.allCases {
      checkTriple(status.text(in: .chinese), status.text(in: .english), status.text(in: .japanese))
    }
    for action in TapAction.allCases {
      checkTriple(
        action.compactTitle(.chinese), action.compactTitle(.english), action.compactTitle(.japanese))
      let sent = LivePress(action: action, outcome: .sent(Shortcut(63)), timestamp: Date(timeIntervalSince1970: 0))
      precondition(sent.wasSent)
      checkTriple(sent.text(in: .chinese), sent.text(in: .english), sent.text(in: .japanese))
      let selfFocus = LivePress(action: action, outcome: .skipped(.selfFocused), timestamp: Date(timeIntervalSince1970: 0))
      precondition(!selfFocus.wasSent)
      checkTriple(selfFocus.text(in: .chinese), selfFocus.text(in: .english), selfFocus.text(in: .japanese))
    }

    let suite = "VibeMic2S.LanguageCheck.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: suite)!
    defer { defaults.removePersistentDomain(forName: suite) }

    // Persist the opposite of the system choice to detect accidental fallback.
    let preferred = AppLanguage.preferred()
    let saved: AppLanguage = preferred == .chinese ? .english : .chinese
    let model = AppModel(defaults: defaults)
    precondition(!model.running && model.language == preferred)
    let space = Shortcut(49)
    precondition(model.assign(space, to: .dictate))
    model.setEnabled(false, for: .send)
    let bindings = model.bindings
    model.setLanguage(saved)
    precondition(defaults.string(forKey: AppLanguage.defaultsKey) == saved.rawValue)
    let reopened = AppModel(defaults: defaults)
    precondition(!reopened.running && reopened.language == saved && reopened.bindings == bindings)

    let stored = defaults.persistentDomain(forName: suite)! as NSDictionary
    func checkIsolation() {
      precondition(stored.isEqual(to: defaults.persistentDomain(forName: suite)!))
    }
    let preview = AppModel(preview: true, defaults: defaults)
    precondition(preview.language == preferred && preview.bindings == Bindings())
    precondition(!preview.receiverConnected && !preview.powerConnected)
    precondition(preview.triggerCount == 0 && preview.lastTrigger == nil)
    precondition(preview.assign(space, to: .dictate))
    preview.setEnabled(false, for: .send)
    preview.didSend(.dictate, key: space)

    // Change language after each simulated report without replaying the report or the press.
    for code in [Ready, Busy, Unsafe, NoSpace, WrongDevice, Interrupted, HardwareError] {
      preview.setLanguage(.chinese)
      preview.updatePower(Int32(code))
      let chinese = [preview.receiver, preview.power, preview.lastEvent]
      for _ in 0..<2 {
        preview.setLanguage(.english)
        checkIsolation()
        let english = [preview.receiver, preview.power, preview.lastEvent]
        preview.setLanguage(.japanese)
        checkIsolation()
        let japanese = [preview.receiver, preview.power, preview.lastEvent]
        for i in 0..<chinese.count { checkTriple(chinese[i], english[i], japanese[i]) }
        precondition(preview.powerConnected == (code == Ready) && !preview.receiverConnected)
        if code == Ready {
          precondition(preview.lastEvent.contains(space.keycaps(in: .japanese).joined()))
        }
        preview.setLanguage(.chinese)
        checkIsolation()
        precondition([preview.receiver, preview.power, preview.lastEvent] == chinese)
        precondition(preview.powerConnected == (code == Ready) && !preview.receiverConnected)
        precondition(preview.bindings == bindings && !preview.running)
        precondition(preview.triggerCount == 1 && preview.lastTrigger == .dictate)
      }
    }
    preview.reset()
    precondition(preview.language == .chinese && preview.bindings == Bindings())
    checkIsolation()

    reopened.reset()
    precondition(!reopened.running && reopened.language == saved && reopened.bindings == Bindings())
    precondition(defaults.string(forKey: AppLanguage.defaultsKey) == saved.rawValue)
    precondition(Bindings.load(from: defaults) == Bindings())
    print("PASS 3-language preference (en/ja/zh-Hans), preview isolation, live status, shortcut labels and reset")
  }
}
