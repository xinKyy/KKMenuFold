import AppKit

// AX references are opaque. Each one passes from discovery to a user-initiated
// press, never polled or mutated by the view.
struct Extra: Identifiable, @unchecked Sendable {
    let id: String
    let pid: pid_t
    let name: String
    let detail: String
    let symbol: String?
    let x: CGFloat
    let element: AXUIElement

    static func discover(pids: [pid_t]) -> [Extra] {
        var results: [Extra] = []
        for pid in pids {
            if Task.isCancelled { break }
            guard let app = NSRunningApplication(processIdentifier: pid), !app.isTerminated else { continue }
            let system = app.bundleIdentifier == "com.apple.controlcenter"
            let root = AXUIElementCreateApplication(pid)
            AXUIElementSetMessagingTimeout(root, 0.15)
            guard let bar = attribute(root, kAXExtrasMenuBarAttribute),
                  CFGetTypeID(bar) == AXUIElementGetTypeID(),
                  let entries = attribute(bar as! AXUIElement, kAXChildrenAttribute) as? [AXUIElement] else { continue }
            var untitled = 0
            for (index, item) in entries.enumerated() {
                if Task.isCancelled { break }
                AXUIElementSetMessagingTimeout(item, 0.15)
                var position = CGPoint.zero, size = CGSize.zero
                if let value = attribute(item, kAXPositionAttribute), CFGetTypeID(value) == AXValueGetTypeID() {
                    AXValueGetValue(value as! AXValue, .cgPoint, &position)
                }
                if let value = attribute(item, kAXSizeAttribute), CFGetTypeID(value) == AXValueGetTypeID() {
                    AXValueGetValue(value as! AXValue, .cgSize, &size)
                }
                // Control Center advertises unused, zero-sized slots too.
                if system && (size.width < 1 || size.height < 1) { continue }
                let identifier = attribute(item, kAXIdentifierAttribute) as? String ?? ""
                let description = (attribute(item, kAXDescriptionAttribute) as? String ?? "")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                let title = (attribute(item, kAXTitleAttribute) as? String ?? "")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                let label = description.isEmpty ? title : description
                let appName = app.localizedName ?? app.bundleURL?.deletingPathExtension().lastPathComponent ?? "应用"
                var name = ["Docker Desktop": "Docker", "WPS Office Service": "WPS", "Lark Helper": "飞书"][appName] ?? appName
                var symbol: String?
                if system {
                    let symbols = ["wifi": "wifi", "battery": "battery.75percent", "clock": "clock",
                        "controlcenter": "switch.2", "sound": "speaker.wave.2.fill",
                        "bluetooth": "wave.3.right", "display": "display", "focus": "moon.fill",
                        "airdrop": "airplayaudio", "spotlight": "magnifyingglass",
                        "screenmirroring": "rectangle.on.rectangle"]
                    let key = identifier.components(separatedBy: ".").last?.lowercased() ?? ""
                    if label.isEmpty {
                        untitled += 1
                        name = "系统项 \(untitled)"
                    } else {
                        name = label.components(separatedBy: CharacterSet(charactersIn: "，,\n")).first ?? label
                    }
                    symbol = symbols[key] ?? "menubar.rectangle"
                } else if app.bundleIdentifier == "com.apple.TextInputMenuAgent" {
                    name = "输入法"
                    symbol = "keyboard"
                } else if entries.count > 1 {
                    name = label.isEmpty ? "\(appName) \(index + 1)" : label
                }
                let detail = label.isEmpty || label == appName ? (system ? name : appName) : "\(appName) · \(label)"
                results.append(Extra(id: "\(pid):\(index)", pid: pid, name: name, detail: detail,
                                     symbol: symbol, x: position.x + size.width / 2, element: item))
            }
        }
        let sorted = results.sorted { $0.x == $1.x ? $0.id < $1.id : $0.x < $1.x }
        let groups = Dictionary(grouping: sorted, by: \.name)
        var occurrence = [String: Int]()
        return sorted.map { item in
            guard (groups[item.name]?.count ?? 0) > 1 else { return item }
            occurrence[item.name, default: 0] += 1
            return Extra(id: item.id, pid: item.pid, name: "\(item.name) \(occurrence[item.name]!)",
                         detail: item.detail, symbol: item.symbol, x: item.x, element: item.element)
        }
    }

    private static func attribute(_ item: AXUIElement, _ name: String) -> CFTypeRef? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(item, name as CFString, &value) == .success else { return nil }
        return value
    }

    func press() -> Bool {
        guard AXIsProcessTrusted() else { return false }
        AXUIElementSetMessagingTimeout(element, 0.8)
        let result = AXUIElementPerformAction(element, kAXPressAction as CFString)
        // A tracking NSMenu can keep the app's response pending until it closes.
        // Never send a second click on timeout.
        if result == .actionUnsupported {
            let fallback = AXUIElementPerformAction(element, kAXShowMenuAction as CFString)
            return fallback == .success || fallback == .cannotComplete
        }
        return result == .success || result == .cannotComplete
    }
}
