import Foundation

public enum TapAction: String, Codable, CaseIterable, Sendable {
    case dictate, send, undo
}

public struct Bindings: Equatable, Sendable {
    private struct Entry: Codable, Equatable, Sendable {
        var shortcut: Shortcut
        var enabled: Bool
    }

    private static let storageKey = "bindings.v1"
    private var entries = Dictionary(uniqueKeysWithValues: TapAction.allCases.map {
        ($0.rawValue, Entry(shortcut: .standard($0), enabled: $0 == .dictate))
    })

    public init() {}

    public subscript(_ action: TapAction) -> Shortcut { entries[action.rawValue]!.shortcut }

    public func enabled(_ action: TapAction) -> Bool { entries[action.rawValue]!.enabled }

    public mutating func setEnabled(_ enabled: Bool, for action: TapAction) {
        entries[action.rawValue]?.enabled = enabled
    }

    public mutating func assign(_ shortcut: Shortcut, to gesture: TapAction) -> Bool {
        guard shortcut.valid,
            !TapAction.allCases.contains(where: { $0 != gesture && self[$0] == shortcut })
        else { return false }
        entries[gesture.rawValue]?.shortcut = shortcut
        return true
    }

    public static func load(from defaults: UserDefaults) -> Bindings {
        var bindings = Bindings()
        guard defaults.object(forKey: storageKey) != nil else { return bindings }
        guard let data = defaults.data(forKey: storageKey),
            let saved = try? JSONDecoder().decode([String: Entry].self, from: data),
            Set(saved.keys) == Set(TapAction.allCases.map(\.rawValue)),
            saved.values.allSatisfy({ $0.shortcut.valid }),
            Set(saved.values.map(\.shortcut)).count == saved.count
        else {
            // A corrupt preference must not silently re-enable an action such as Return.
            for action in TapAction.allCases { bindings.setEnabled(false, for: action) }
            return bindings
        }
        bindings.entries = saved
        return bindings
    }

    public func save(to defaults: UserDefaults) {
        if let data = try? JSONEncoder().encode(entries) { defaults.set(data, forKey: Self.storageKey) }
    }
}
