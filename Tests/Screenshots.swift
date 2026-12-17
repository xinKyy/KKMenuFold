import AppKit
import SwiftUI

// Capture only our own views. No desktop pixels, permissions or running app list.
extension Controller {
    func captureScreenshots() {
        NSApp.activate(ignoringOtherApps: true)
        let samples = [
            ("日历", "calendar"), ("备忘录", "note.text"), ("邮件", "envelope.fill"),
            ("专注模式", "moon.fill"), ("耳机", "headphones"), ("云盘", "cloud.fill"),
            ("屏幕镜像", "rectangle.on.rectangle"), ("输入法", "keyboard"), ("音量", "speaker.wave.2.fill"),
            ("显示器", "display"), ("电池", "battery.75percent"), ("Wi-Fi", "wifi"),
            ("控制中心", "switch.2"), ("时钟", "clock")
        ]
        pager.previewItems(samples.enumerated().map { index, example in
            Extra(id: String(index), pid: getpid(), name: example.0, detail: example.0,
                  symbol: example.1, x: CGFloat(index), element: AXUIElementCreateApplication(getpid()))
        })
        Task { @MainActor in
            do {
                try FileManager.default.createDirectory(atPath: "docs/images", withIntermediateDirectories: true)
                for dark in [false, true] {
                    let theme = dark ? "dark" : "light"
                    let appearance = NSAppearance(named: dark ? .darkAqua : .aqua)!
                    NSApp.appearance = appearance
                    previewFold(dark)
                    let panel = PageView(model: pager)
                        .shadow(color: .black.opacity(0.23), radius: 14, y: 8)
                        .padding(.horizontal, 36).padding(.vertical, 30)
                        .background(LinearGradient(colors: [.indigo, .blue, .mint],
                                                   startPoint: .topLeading, endPoint: .bottomTrailing))
                    try await saveView(panel, name: "pager-\(theme)", appearance: appearance)
                    try await saveView(SettingsView(model: self), name: "settings-\(theme)", appearance: appearance)
                }
                NSApp.terminate(nil)
            } catch {
                print(error)
                exit(1)
            }
        }
    }

    private func saveView<V: View>(_ root: V, name: String, appearance: NSAppearance) async throws {
        let view = NSHostingView(rootView: root)
        let window = NSWindow(contentRect: NSRect(origin: .zero, size: view.fittingSize),
                              styleMask: name.hasPrefix("settings") ? [.titled, .closable] : [.borderless], backing: .buffered, defer: false)
        window.contentView = view
        window.appearance = appearance
        window.isReleasedWhenClosed = false
        window.makeKeyAndOrderFront(nil)
        defer { window.orderOut(nil) }
        try await Task.sleep(for: .milliseconds(500))
        let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
        view.cacheDisplay(in: view.bounds, to: bitmap)
        try bitmap.representation(using: .png, properties: [:])!.write(
            to: URL(fileURLWithPath: "docs/images/\(name).png"))
    }
}
