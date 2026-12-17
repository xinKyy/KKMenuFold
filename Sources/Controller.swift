import AppKit
import Carbon.HIToolbox
import ServiceManagement
import SwiftUI

@MainActor
final class Controller: NSObject, NSApplicationDelegate, ObservableObject {
    @Published private(set) var folded = false
    @Published private(set) var shortcutReady = false
    @Published private(set) var loginEnabled = false
    @Published private(set) var compact = false
    @Published var delay = UserDefaults.standard.integer(forKey: "delay") {
        didSet {
            UserDefaults.standard.set(delay, forKey: "delay")
            scheduleFold()
        }
    }

    private let spacing = Spacing()
    private var window: NSWindow?
    let pager = Pager()
    private var pending: DispatchWorkItem?
    private var arrow: NSStatusItem!
    private var divider: NSStatusItem!
    private var timer: Timer?
    private var hotKey: EventHotKeyRef?
    private var handler: EventHandlerRef?
    private let narrow: CGFloat = 5
    private let wide: CGFloat = 10000

    func applicationDidFinishLaunching(_ notification: Notification) {
        #if SCREENSHOTS
        shortcutReady = true
        captureScreenshots()
        #else
        pager.onSettings = { [weak self] in self?.showSettings() }
        pager.onClose = { [weak self] in self?.scheduleFold() }
        installItems()
        installShortcut()
        refresh()
        #if SMOKE
        runSmokeTest()
        #else
        if !UserDefaults.standard.bool(forKey: "shownPager") {
            UserDefaults.standard.set(true, forKey: "shownPager")
            showSettings()
            togglePager()
        } else if UserDefaults.standard.bool(forKey: "folded") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
                self?.setFolded(true)
            }
        } else {
            scheduleFold()
        }
        #endif
        #endif
    }

    #if SCREENSHOTS
    func previewFold(_ value: Bool) { folded = value }
    #endif

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showSettings()
        return true
    }

    func applicationDidBecomeActive(_ notification: Notification) { refresh() }

    private func refresh() {
        loginEnabled = SMAppService.mainApp.status == .enabled
        compact = spacing.hasBackup
    }

    private enum Position {
        static let arrow = "Toggle"
        static let divider = "Divider"

        static func applyDefaults(reset: Bool) {
            let prefs = UserDefaults.standard
            for (name, fromRight) in [(arrow, 210), (divider, 410)] {
                let key = "NSStatusItem Preferred Position " + name
                if reset || prefs.object(forKey: key) == nil {
                    prefs.set(fromRight, forKey: key)
                }
            }
        }
    }

    private func installItems() {
        func item(_ name: String, length: CGFloat) -> NSStatusItem {
            let item = NSStatusBar.system.statusItem(withLength: length)
            item.autosaveName = NSStatusItem.AutosaveName(name)
            item.isVisible = true
            item.button?.target = self
            item.button?.action = #selector(clicked(_:))
            item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
            return item
        }
        Position.applyDefaults(reset: false)
        arrow = item(Position.arrow, length: 14)
        divider = item(Position.divider, length: narrow)
        render()
    }

    func resetPositions() {
        setFolded(false)
        timer?.invalidate()
        // Keep both identifiers stable. Clearing autosaveName before removal
        // leaves an empty Item-0 in Control Center on macOS 26.4.
        divider.isVisible = false
        arrow.isVisible = false
        Position.applyDefaults(reset: true)
        arrow.isVisible = true
        divider.isVisible = true
        render()
    }

    private func render() {
        arrow.button?.image = NSImage(systemSymbolName: "chevron.down",
                                      accessibilityDescription: "浏览菜单栏图标")?
            .withSymbolConfiguration(.init(pointSize: 13, weight: .bold))
        arrow.button?.toolTip = "KKMenuFold · 点按浏览，⌥ 点按折叠或展开，右键打开设置"
        divider.length = folded ? wide : narrow
        divider.button?.isEnabled = !folded
        divider.button?.toolTip = folded ? nil : "按住 ⌘ 拖动分隔线，左边的图标会一起收起"
        divider.button?.image = folded ? nil : Self.line
        divider.button?.setAccessibilityLabel("KKMenuFold 分隔线")
    }

    private static let line: NSImage = {
        let image = NSImage(size: NSSize(width: 4, height: 16), flipped: false) { _ in
            NSColor.black.setFill()
            NSBezierPath(roundedRect: NSRect(x: 1, y: 0, width: 2, height: 16),
                         xRadius: 1, yRadius: 1).fill()
            return true
        }
        image.isTemplate = true
        return image
    }()

    @objc private func clicked(_ button: NSStatusBarButton) {
        if NSApp.currentEvent?.type == .rightMouseUp ||
            NSApp.currentEvent?.modifierFlags.contains(.control) == true {
            showSettings()
        } else if button === divider.button || NSApp.currentEvent?.modifierFlags.contains(.option) == true {
            toggleFold()
        } else {
            togglePager()
        }
    }

    @objc func togglePager() {
        if pager.isOpen || pending != nil {
            setFolded(true)
            return
        }
        let needsLayout = folded
        if folded { setFolded(false) }
        timer?.invalidate()
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.pending = nil
            self.pager.show(anchor: self.arrow.button?.window?.frame)
        }
        pending = work
        DispatchQueue.main.asyncAfter(deadline: .now() + (needsLayout ? 0.25 : 0), execute: work)
    }

    @objc func toggleFold() { setFolded(!folded) }

    private var reversed: Bool {
        guard let a = arrow.button?.window?.frame, let d = divider.button?.window?.frame,
              a.width > 0, d.width > 0 else { return false }
        return d.minX > a.minX
    }

    private func setFolded(_ value: Bool) {
        pending?.cancel()
        pending = nil
        pager.hide()
        timer?.invalidate()
        if value && reversed {
            showSettings()
            message("请把竖线移到箭头左边", "按住 ⌘ 拖动菜单栏里的竖线，或点「重置位置」。")
            return
        }
        folded = value
        UserDefaults.standard.set(value, forKey: "folded")
        render()
        if value {
            // Never strand the user if the system moves the arrow behind the divider.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                guard let self, self.folded else { return }
                if let frame = self.arrow.button?.window?.frame,
                   !NSScreen.screens.contains(where: { $0.frame.intersects(frame) }) {
                    self.setFolded(false)
                    self.timer?.invalidate()
                    self.showSettings()
                    self.message("箭头超出了菜单栏", "点「重置位置」，再试一次。")
                }
            }
        } else {
            scheduleFold()
        }
    }

    private func scheduleFold() {
        timer?.invalidate()
        guard !folded, !pager.isOpen, delay > 0 else { return }
        timer = Timer.scheduledTimer(withTimeInterval: Double(delay), repeats: false) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                let point = NSEvent.mouseLocation
                if NSEvent.pressedMouseButtons != 0 || NSEvent.modifierFlags.contains(.command) ||
                    NSScreen.screens.contains(where: { $0.frame.contains(point) &&
                        $0.frame.maxY - point.y <= max($0.safeAreaInsets.top, NSStatusBar.system.thickness) }) {
                    self.scheduleFold()
                } else {
                    self.setFolded(true)
                }
            }
        }
    }

    private func installShortcut() {
        var type = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        guard InstallEventHandler(GetApplicationEventTarget(), { _, event, _ in
            var id = EventHotKeyID()
            guard let event, GetEventParameter(event, EventParamName(kEventParamDirectObject),
                EventParamType(typeEventHotKeyID), nil, MemoryLayout<EventHotKeyID>.size, nil, &id) == noErr,
                id.signature == 0x4D464C44, id.id == 1 else { return OSStatus(eventNotHandledErr) }
            DispatchQueue.main.async { (NSApp.delegate as? Controller)?.togglePager() }
            return noErr
        }, 1, &type, nil, &handler) == noErr else { return }
        shortcutReady = RegisterEventHotKey(UInt32(kVK_ANSI_M), UInt32(controlKey | optionKey),
            EventHotKeyID(signature: 0x4D464C44, id: 1), GetApplicationEventTarget(), 0, &hotKey) == noErr
    }

    @objc func showSettings() {
        pager.hide()
        refresh()
        if window == nil {
            let panel = NSWindow(contentViewController: NSHostingController(rootView: SettingsView(model: self)))
            panel.styleMask = [.titled, .closable, .fullSizeContentView]
            panel.title = "KKMenuFold"
            panel.titleVisibility = .hidden
            panel.titlebarAppearsTransparent = true
            panel.isReleasedWhenClosed = false
            panel.setContentSize(panel.contentView!.fittingSize)
            panel.center()
            window = panel
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    func toggleLogin(_ enabled: Bool) {
        defer { refresh() }
        do {
            let service = SMAppService.mainApp
            if enabled {
                if service.status != .requiresApproval { try service.register() }
                if service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
            } else {
                try service.unregister()
            }
        } catch { message("无法更改登录项", error.localizedDescription) }
    }

    func changeSpacing() {
        let prompt = NSAlert()
        prompt.messageText = compact ? "恢复之前的图标间距？" : "缩小菜单栏图标间距？"
        prompt.informativeText = "这会修改本机当前账户的菜单栏设置。退出 KKMenuFold 后仍然有效，部分图标需重新登录才会更新。可在这里恢复原间距。"
        prompt.addButton(withTitle: compact ? "恢复间距" : "使用紧凑间距")
        prompt.addButton(withTitle: "取消")
        guard prompt.runModal() == .alertFirstButtonReturn else { return }
        defer { refresh() }
        do {
            if compact { try spacing.restore() } else { try spacing.apply() }
            message("间距设置已保存", "如果图标间距没有变化，请在方便时注销并重新登录 Mac。")
        } catch { message("间距设置", error.localizedDescription) }
    }

    private func message(_ title: String, _ text: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = text
        alert.runModal()
    }

    func applicationWillTerminate(_ notification: Notification) {
        timer?.invalidate()
        if let hotKey { UnregisterEventHotKey(hotKey) }
        if let handler { RemoveEventHandler(handler) }
        divider?.length = narrow
    }
}
