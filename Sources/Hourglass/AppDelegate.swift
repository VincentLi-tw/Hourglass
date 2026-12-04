import AppKit
import SwiftUI
import HourglassCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let store = ScheduleStore()
    let presentation = PresentationState()
    private var panel: PopupPanel!
    private var outsideClickMonitor: Any?
    private var lastShown = Date.distantPast
    private var lastHidden = Date.distantPast
    /// 開發用：HOURGLASS_DEBUG_PIN=1 時不自動關閉，方便截圖檢查 UI
    private let debugPin = ProcessInfo.processInfo.environment["HOURGLASS_DEBUG_PIN"] == "1"

    func applicationDidFinishLaunching(_ notification: Notification) {
        if ProcessInfo.processInfo.environment["HOURGLASS_SNAPSHOT_TAB"] != nil {
            showOffscreenSnapshotWindow()
            return
        }
        NSApp.mainMenu = makeMinimalMenu()

        panel = PopupPanel(size: NSSize(width: 380, height: 560))
        let root = RootView(onClose: { [weak self] in self?.hidePanel() })
            .environmentObject(store)
            .environmentObject(presentation)
        panel.contentView = NSHostingView(rootView: root)
        panel.onCancel = { [weak self] in self?.hidePanel() }

        showPanel()
    }

    /// 點 Dock 圖示：沒開就開，開著就關。
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        let now = Date()
        if panel.isVisible, now.timeIntervalSince(lastShown) > 0.35 {
            hidePanel()
        } else if !panel.isVisible, now.timeIntervalSince(lastHidden) > 0.35 {
            // 剛剛因為「點了 Dock（外部區域）」被關掉的話，這次點擊視為關閉，不再打開
            showPanel()
        }
        return false
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        // 例如用 ⌘Tab 切回來
        if !panel.isVisible, Date().timeIntervalSince(lastHidden) > 0.35 { showPanel() }
    }

    func applicationDidResignActive(_ notification: Notification) {
        guard !debugPin else { return }
        // 滑鼠正按在彈窗上時，是系統短暫把焦點切走，不是使用者點了外面
        if NSEvent.pressedMouseButtons != 0,
           !DismissPolicy.shouldDismiss(clickAt: NSEvent.mouseLocation, panelFrame: panel.frame) {
            forceActivate()
            return
        }
        hidePanel()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    // MARK: - 顯示 / 隱藏

    func showPanel() {
        guard !panel.isVisible else { return }
        lastShown = Date()
        panel.positionNearDock(mouse: NSEvent.mouseLocation)
        panel.alphaValue = 0
        forceActivate()
        panel.makeKeyAndOrderFront(nil)
        presentation.isPresented = true
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.18
            panel.animator().alphaValue = 1
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self] in self?.panel.invalidateShadow() }

        // 點到任何其他 App / 桌面 / Dock 就關閉
        outsideClickMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown]
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, !self.debugPin else { return }
                // App 不在前景時，點彈窗本身也會被全域監聽收到；點在彈窗內就不關，並把 App 拉回前景
                guard DismissPolicy.shouldDismiss(clickAt: NSEvent.mouseLocation, panelFrame: self.panel.frame) else {
                    if !NSApp.isActive { self.forceActivate() }
                    self.panel.makeKey()
                    return
                }
                self.hidePanel()
            }
        }
    }

    /// macOS 14 起 NSApp.activate() 可能被系統拒絕；用舊的強制版本確保 App 真的到前景
    private func forceActivate() {
        NSApp.activate(ignoringOtherApps: true)
    }

    func hidePanel() {
        guard panel.isVisible, presentation.isPresented else { return }
        lastHidden = Date()
        if let m = outsideClickMonitor { NSEvent.removeMonitor(m); outsideClickMonitor = nil }
        presentation.isPresented = false
        presentation.showSettings = false
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.12
            panel.animator().alphaValue = 0
        }, completionHandler: { [weak self] in
            MainActor.assumeIsolated {
                guard let self, !self.presentation.isPresented else { return }
                self.panel.orderOut(nil)
                if NSApp.isActive { NSApp.hide(nil) }   // 把焦點還給原本的 App
            }
        })
    }

    /// 開發用：把設定頁畫在螢幕外的視窗，只供截圖檢查，不會出現在畫面上、也不搶焦點
    private func showOffscreenSnapshotWindow() {
        NSApp.setActivationPolicy(.prohibited)
        presentation.isPresented = true
        presentation.showSettings = ProcessInfo.processInfo.environment["HOURGLASS_SNAPSHOT_TAB"] != "dashboard"
        if !presentation.showSettings { store.hasConfigured = true }
        let w = NSWindow(contentRect: NSRect(x: -10000, y: -10000, width: 380, height: 560),
                         styleMask: [.borderless], backing: .buffered, defer: false)
        w.isOpaque = false
        w.backgroundColor = .clear
        w.contentView = NSHostingView(rootView: RootView(onClose: {})
            .environmentObject(store).environmentObject(presentation))
        w.setFrameOrigin(NSPoint(x: -10000, y: -10000))
        w.orderFrontRegardless()
        snapshotWindow = w
        let out = ProcessInfo.processInfo.environment["HOURGLASS_SNAPSHOT_OUT"] ?? "/tmp/hourglass_snapshot.png"
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            guard let view = w.contentView, let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { exit(1) }
            view.cacheDisplay(in: view.bounds, to: rep)
            try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: out))
            exit(0)
        }
    }
    private var snapshotWindow: NSWindow?

    // MARK: - 選單（只保留必要的：結束、文字編輯快捷鍵）

    private func makeMinimalMenu() -> NSMenu {
        let main = NSMenu()
        let appItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "結束 Hourglass", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu
        main.addItem(appItem)

        let editItem = NSMenuItem()
        let edit = NSMenu(title: "編輯")
        edit.addItem(withTitle: "剪下", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "拷貝", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "貼上", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "全選", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editItem.submenu = edit
        main.addItem(editItem)
        return main
    }
}

@MainActor
final class PresentationState: ObservableObject {
    @Published var isPresented = false
    @Published var showSettings = false
}
