import CoreGraphics
import Foundation
import RemoteCore

@main
struct BindingChecks {
    static func main() throws {
        let domain = "bindings.tests." + UUID().uuidString
        let defaults = UserDefaults(suiteName: domain)!
        defer { defaults.removePersistentDomain(forName: domain) }

        var bindings = Bindings.load(from: defaults)
        precondition(bindings == Bindings())
        precondition(bindings.enabled(.dictate))
        precondition(!bindings.enabled(.send))
        precondition(!bindings.enabled(.undo))
        precondition(bindings[.dictate].strokes.map(\.key) == [63, 63])
        precondition(bindings[.send] == Shortcut(36))
        precondition(bindings[.undo] == Shortcut(6, .maskCommand))
        bindings.save(to: defaults)
        precondition(Bindings.load(from: defaults) == bindings)

        for (key, modifier) in Shortcut.modifierKeys {
            let strokes = Shortcut(key).strokes
            precondition(strokes.map(\.pressed) == [true, false])
            precondition(strokes.map(\.flags) == [modifier, []])
            precondition(strokes.allSatisfy(\.modifier))
        }
        bindings.setEnabled(false, for: .send)
        precondition(!bindings.assign(Shortcut(36), to: .dictate))
        precondition(!bindings.assign(Shortcut(0), to: .dictate))
        precondition(!bindings.assign(Shortcut(63, .maskCommand), to: .send))
        precondition(bindings[.dictate] == Shortcut(63))
        precondition(bindings.assign(Shortcut(2, [.maskControl, .maskAlternate]), to: .dictate))
        precondition(bindings[.dictate].strokes.map(\.key) == [59, 58, 2, 2, 58, 59])
        precondition(bindings.assign(Shortcut(61), to: .send))
        precondition(!bindings.enabled(.send))
        bindings.save(to: defaults)
        precondition(Bindings.load(from: defaults) == bindings)

        let key = "bindings.v1"
        let data = defaults.data(forKey: key)!
        let saved = try JSONSerialization.jsonObject(with: data) as! [String: Any]
        var duplicate = saved
        duplicate["dictate"] = saved["send"]
        var missing = saved
        missing.removeValue(forKey: "undo")
        var invalid = saved
        invalid["undo"] = ["enabled": true, "shortcut": ["key": 2, "modifiers": 1]]
        for bad in [duplicate, missing, invalid] {
            defaults.set(try JSONSerialization.data(withJSONObject: bad), forKey: key)
            checkSafeFallback(defaults)
        }
        defaults.set(Data([0xff]), forKey: key)
        checkSafeFallback(defaults)
        defaults.set("wrong type", forKey: key)
        checkSafeFallback(defaults)
        print("Bindings passed: defaults, chords, toggles, conflicts, persistence, corrupt preferences")
    }

    static func checkSafeFallback(_ defaults: UserDefaults) {
        let safe = Bindings.load(from: defaults)
        for action in TapAction.allCases {
            precondition(!safe.enabled(action) && safe[action] == .standard(action))
        }
    }
}
