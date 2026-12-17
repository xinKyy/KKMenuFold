import Foundation

/// Only touches the current user's host-specific settings, and only on request.
/// Keep the absence of a setting distinct from an explicit system default.
struct Spacing {
    let domain: CFString
    let storage: UserDefaults
    private let key = "spacingBackup"
    private let compact = ["NSStatusItemSpacing": 8, "NSStatusItemSelectionPadding": 6]

    init(domain: CFString = kCFPreferencesAnyApplication, storage: UserDefaults = .standard) {
        self.domain = domain
        self.storage = storage
    }

    var hasBackup: Bool { storage.dictionary(forKey: key) != nil }

    func read() throws -> [String: Int] {
        guard CFPreferencesSynchronize(domain, kCFPreferencesCurrentUser, kCFPreferencesCurrentHost)
        else { throw Problem.sync }
        var values: [String: Int] = [:]
        for name in compact.keys {
            if let value = CFPreferencesCopyValue(name as CFString, domain,
                                                  kCFPreferencesCurrentUser, kCFPreferencesCurrentHost) {
                guard let n = value as? Int else { throw Problem.invalid }
                values[name] = n
            }
        }
        return values
    }

    private func write(_ values: [String: Int]) throws {
        let removed = compact.keys.filter { values[$0] == nil }
        CFPreferencesSetMultiple(values as CFDictionary, removed as CFArray, domain,
                                 kCFPreferencesCurrentUser, kCFPreferencesCurrentHost)
        guard try read() == values else { throw Problem.sync }
    }

    func apply() throws {
        guard !hasBackup else { return }
        let original = try read()
        var target = compact
        for (name, value) in original { target[name] = min(value, compact[name]!) }
        guard original != target else { throw Problem.alreadyCompact }
        storage.set(original, forKey: key)
        guard storage.synchronize() else {
            storage.removeObject(forKey: key)
            throw Problem.sync
        }
        do {
            try write(target)
        } catch {
            if (try? write(original)) != nil { storage.removeObject(forKey: key) }
            throw error
        }
    }

    func restore() throws {
        guard let original = storage.dictionary(forKey: key) as? [String: Int] else { return }
        var current = try read()
        // Leave values edited by the user or other utilities alone.
        for (name, value) in compact where current[name] == value {
            current[name] = original[name]
        }
        try write(current)
        storage.removeObject(forKey: key)
    }

    enum Problem: String, LocalizedError {
        case sync = "无法保存间距设置，请重试。"
        case invalid = "已有自定义间距，无法安全备份。"
        case alreadyCompact = "目前的间距已经足够紧凑。"
        var errorDescription: String? { rawValue }
    }
}
