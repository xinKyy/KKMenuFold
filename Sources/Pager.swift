import AppKit
import SwiftUI

@MainActor
final class Pager: NSObject, ObservableObject {
    @Published private(set) var items: [Extra] = []
    @Published private(set) var page = 0
    @Published private(set) var loading = false
    @Published private(set) var authorized = false
    @Published private(set) var failure: Extra?
    private(set) var panel: PagePanel?
    private var scan: Task<[Extra], Never>?
    private var generation = 0
    private var permissionTimer: Timer?
    private let capacity = 7
    var count: Int { max(1, (items.count + capacity - 1) / capacity) }
    var visible: ArraySlice<Extra> { items.dropFirst(page * capacity).prefix(capacity) }
    var isOpen: Bool { panel?.isVisible == true }
    var onClose: (() -> Void)?
    var onSettings: (() -> Void)?

    #if SCREENSHOTS
    func previewItems(_ examples: [Extra]) {
        authorized = true
        items = examples
    }
    #endif

    func show(anchor: CGRect?, error: Extra? = nil) {
        if panel == nil {
            let content = NSHostingView(rootView: PageView(model: self))
            let window = PagePanel(contentRect: NSRect(origin: .zero, size: content.fittingSize),
                                   styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
            window.owner = self
            window.title = "KKMenuFold 图标分页"
            window.contentView = content
            window.level = .popUpMenu
            window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
            window.isOpaque = false
            window.backgroundColor = .clear
            window.hasShadow = true
            window.hidesOnDeactivate = false
            window.isReleasedWhenClosed = false
            panel = window
        }
        guard let panel else { return }
        let cursor = NSEvent.mouseLocation
        let screen = NSScreen.screens.first(where: { $0.frame.contains(cursor) }) ?? NSScreen.main
        if let screen {
            let frame = screen.frame
            let top = max(screen.safeAreaInsets.top, NSStatusBar.system.thickness, frame.maxY - screen.visibleFrame.maxY)
            let center = anchor.flatMap { frame.intersects($0) ? $0.midX : nil } ?? frame.maxX - 228
            let x = max(frame.minX + 8, min(center - panel.frame.width / 2, frame.maxX - panel.frame.width - 8))
            panel.setFrameTopLeftPoint(NSPoint(x: x, y: frame.maxY - top - 6))
        }
        failure = error
        page = 0
        panel.makeKeyAndOrderFront(nil)
        if error == nil { reload() }
    }

    func hide() {
        guard isOpen else { return }
        stop()
        panel?.orderOut(nil)
        onClose?()
    }

    private func stop() {
        generation += 1
        scan?.cancel()
        scan = nil
        permissionTimer?.invalidate()
        permissionTimer = nil
        loading = false
    }

    func reload() {
        stop()
        failure = nil
        authorized = AXIsProcessTrusted()
        guard authorized else {
            items = []
            permissionTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated {
                    if AXIsProcessTrusted() { self?.reload() }
                }
            }
            return
        }
        loading = true
        let token = generation
        let pids = NSWorkspace.shared.runningApplications.filter {
            $0.processIdentifier != getpid() && !$0.isTerminated &&
            ($0.activationPolicy != .prohibited || $0.bundleIdentifier == "com.apple.controlcenter")
        }.map(\.processIdentifier)
        let work = Task.detached(priority: .userInitiated) { Extra.discover(pids: pids) }
        scan = work
        Task { [weak self] in
            let found = await work.value
            guard let self, token == self.generation else { return }
            self.items = found
            self.page = min(self.page, self.count - 1)
            self.loading = false
        }
    }

    func move(_ delta: Int) {
        guard failure == nil, !loading, authorized else { return }
        page = min(count - 1, max(0, page + delta))
    }

    func activate(_ item: Extra) {
        guard AXIsProcessTrusted() else { reload(); return }
        if NSEvent.modifierFlags.contains(.option) { openApp(item); return }
        hide()
        let token = generation
        Task { [weak self] in
            let ok = await Task.detached(priority: .userInitiated) { item.press() }.value
            guard let self, token == self.generation, !ok else { return }
            self.show(anchor: nil, error: item)
        }
    }

    func openApp(_ item: Extra) {
        if let app = NSRunningApplication(processIdentifier: item.pid), app.activate() {
            hide()
        } else { NSSound.beep() }
    }

    func requestPermission() {
        // Ask only when the user clicks the button. The system handles consent.
        let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
        if AXIsProcessTrustedWithOptions(options) { reload(); return }
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }
}

final class PagePanel: NSPanel {
    weak var owner: Pager?
    override var canBecomeKey: Bool { true }
    private var distance: CGFloat = 0
    private var lastTurn: TimeInterval = 0
    private var lastEvent: TimeInterval = 0
    private var turned = false

    override func resignKey() {
        super.resignKey()
        #if SMOKE
        return
        #else
        DispatchQueue.main.async { [weak self] in
            guard let self, !self.isKeyWindow, self.isVisible else { return }
            self.owner?.hide()
        }
        #endif
    }

    override func sendEvent(_ event: NSEvent) {
        switch event.type {
        case .keyDown:
            switch event.keyCode {
            case 53: owner?.hide(); return
            case 123, 116: owner?.move(-1); return
            case 124, 121: owner?.move(1); return
            default: break
            }
        case .scrollWheel:
            guard event.momentumPhase.isEmpty else { return }
            let x = event.scrollingDeltaX, y = event.scrollingDeltaY
            let delta = abs(x) > abs(y) ? x : y
            guard delta != 0 else { return }
            if event.phase.contains(.began) || event.timestamp - lastEvent > 0.28 {
                distance = 0
                turned = false
            }
            lastEvent = event.timestamp
            if event.hasPreciseScrollingDeltas {
                distance += delta
                guard abs(distance) >= 22, !turned else { return }
                turned = true
            } else {
                guard event.timestamp - lastTurn > 0.14 else { return }
                distance = delta
            }
            lastTurn = event.timestamp
            owner?.move(distance < 0 ? 1 : -1)
            return
        default: break
        }
        super.sendEvent(event)
    }
}
