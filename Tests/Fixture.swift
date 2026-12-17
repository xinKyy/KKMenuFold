import AppKit

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let item = NSStatusBar.system.statusItem(withLength: 24)
UserDefaults.standard.set(1050, forKey: "NSStatusItem Preferred Position Test")
item.autosaveName = NSStatusItem.AutosaveName("Test")
item.button?.title = "MF"
item.button?.setAccessibilityLabel("MF Fixture")
let menu = NSMenu()
menu.addItem(withTitle: "KKMenuFold 测试图标", action: nil, keyEquivalent: "")
final class Delegate: NSObject, NSMenuDelegate {
    func menuWillOpen(_ menu: NSMenu) {
        let message = "Opened \(String(describing: item.button?.window?.frame))"
        try? message.write(toFile: CommandLine.arguments[1], atomically: true, encoding: .utf8)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { menu.cancelTracking() }
    }
}
let delegate = Delegate()
menu.delegate = delegate
item.menu = menu
DispatchQueue.main.asyncAfter(deadline: .now() + 25) { app.terminate(nil) }
app.run()
