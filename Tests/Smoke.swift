import AppKit
import SwiftUI

extension Controller {
    func runSmokeTest() {
        func testSpacing() throws {
            let suite = "io.github.xinkyy.KKMenuFoldTest." + UUID().uuidString
            let prefs = UserDefaults(suiteName: suite)!
            let domain = suite as CFString
            let spacing = Spacing(domain: domain, storage: prefs)
            func set(_ value: Int?) {
                CFPreferencesSetValue("NSStatusItemSpacing" as CFString, value as NSNumber?, domain,
                                      kCFPreferencesCurrentUser, kCFPreferencesCurrentHost)
            }
            defer {
                set(nil)
                CFPreferencesSynchronize(domain, kCFPreferencesCurrentUser, kCFPreferencesCurrentHost)
                prefs.removePersistentDomain(forName: suite)
            }
            try spacing.apply()
            let compact = try spacing.read()
            precondition(compact == ["NSStatusItemSpacing": 8, "NSStatusItemSelectionPadding": 6])
            try spacing.restore()
            let empty = try spacing.read()
            precondition(empty.isEmpty && !spacing.hasBackup)
            set(11)
            try spacing.apply()
            try spacing.apply()
            try spacing.restore()
            let restored = try spacing.read()
            precondition(restored == ["NSStatusItemSpacing": 11])
            try spacing.apply()
            set(13)
            try spacing.restore()
            let modified = try spacing.read()
            precondition(modified == ["NSStatusItemSpacing": 13])
            print("Spacing backup / restore / external changes OK")
        }
        func countVisible() -> Int {
            let windows = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as? [[String: Any]] ?? []
            return windows.filter { $0[kCGWindowLayer as String] as? Int == NSWindow.Level.statusBar.rawValue }.count
        }
        func resetWindowCounts() -> [Int] {
            // Tahoe hosts the primary menu bar under item names, and the
            // mirrored windows under their owning application's bundle ID.
            let windows = CGWindowListCopyWindowInfo(.optionAll, kCGNullWindowID) as? [[String: Any]] ?? []
            let names = windows.compactMap { w -> String? in
                guard w[kCGWindowLayer as String] as? Int == NSWindow.Level.statusBar.rawValue else { return nil }
                return w[kCGWindowName as String] as? String
            }
            return ["Item-0", "Toggle", "Divider", Bundle.main.bundleIdentifier!].map { name in
                names.filter { $0 == name }.count
            }
        }
        func preview(_ name: String) {
            guard let view = NSApp.windows.first(where: { $0.title == "KKMenuFold" })?.contentView else {
                fatalError("No settings window")
            }
            let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
            view.cacheDisplay(in: view.bounds, to: bitmap)
            try! bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "build/\(name).png"))
        }
        try! testSpacing()
        delay = 0
        showSettings()
        Task { @MainActor in
            try await Task.sleep(for: .seconds(1))
            if ProcessInfo.processInfo.environment["MF_FIXTURE"] == nil {
                let initial = countVisible()
                print("Shortcut registered:", shortcutReady, "Visible:", initial)
                preview("expanded")
                toggleFold()
                try await Task.sleep(for: .seconds(1))
                let fewer = countVisible()
                print("Collapsed:", fewer)
                precondition(folded && fewer < initial)
                preview("folded")
                toggleFold()
                try await Task.sleep(for: .seconds(1))
                for _ in 0..<20 where countVisible() <= fewer { try await Task.sleep(for: .milliseconds(100)) }
                print("Expanded:", countVisible())
                precondition(!folded && countVisible() > fewer)
                let baseline = resetWindowCounts()
                for round in 1...10 {
                    if round == 5 {
                        toggleFold()
                        try await Task.sleep(for: .milliseconds(350))
                    }
                    resetPositions()
                    try await Task.sleep(for: .milliseconds(350))
                    precondition(!folded)
                    let prefs = UserDefaults.standard
                    precondition(prefs.integer(forKey: "NSStatusItem Preferred Position Toggle") == 210)
                    precondition(prefs.integer(forKey: "NSStatusItem Preferred Position Divider") == 410)
                    let after = resetWindowCounts()
                    print("Reset", round, "window counts", baseline, "->", after)
                    if baseline.contains(where: { $0 > 0 }) {
                        precondition(after == baseline, "Status windows changed after reset")
                    } else {
                        precondition(countVisible() == initial, "Visible item count changed after reset")
                    }
                }
                delay = 1
                try await Task.sleep(for: .seconds(2))
                if !folded {
                    // Hovering or dragging can legitimately postpone the first deadline.
                    try await Task.sleep(for: .seconds(3))
                }
                print("Auto fold:", folded)
                precondition(folded, "Keep the pointer outside the menu bar during this test")
                if folded { toggleFold() }
                delay = 0
            }
            pager.show(anchor: nil)
            for _ in 0..<100 where pager.loading { try await Task.sleep(for: .milliseconds(100)) }
            print("AX:", pager.authorized, "Icons:", pager.items.count, "Pages:", pager.count)
            let view = pager.panel!.contentView!
            @MainActor func capture(_ name: String) async throws {
                try await Task.sleep(for: .milliseconds(250))
                let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
                view.cacheDisplay(in: view.bounds, to: bitmap)
                try bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "build/\(name).png"))
            }
            try await capture("page1")
            if pager.authorized {
                let first = pager.visible.map(\.id)
                var visited = first
                for _ in 1..<pager.count {
                    pager.move(1)
                    visited += pager.visible.map(\.id)
                }
                precondition(visited == pager.items.map(\.id))
                pager.move(1)
                precondition(pager.page == pager.count - 1)
                try await capture("last")
                pager.move(-pager.count)
                precondition(pager.visible.map(\.id) == first)
                if let pidString = ProcessInfo.processInfo.environment["MF_FIXTURE"], let pid = Int32(pidString),
                   let extra = pager.items.first(where: { $0.pid == pid }) {
                    print("Fixture x:", extra.x)
                    pager.activate(extra)
                    try await Task.sleep(for: .seconds(1.5))
                }
            }
            pager.hide()
            NSApp.terminate(nil)
        }
    }
}
