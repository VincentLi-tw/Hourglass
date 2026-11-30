import AppKit

/// 無邊框、圓角、浮在最上層的小彈窗。
final class PopupPanel: NSPanel {
    var onCancel: (() -> Void)?

    init(size: NSSize) {
        super.init(contentRect: NSRect(origin: .zero, size: size),
                   styleMask: [.borderless, .fullSizeContentView],
                   backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        level = .floating
        isMovable = false
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        // 隱私：螢幕分享、截圖、錄影都拍不到這個視窗
        sharingType = ProcessInfo.processInfo.environment["HOURGLASS_ALLOW_CAPTURE"] == "1" ? .readOnly : .none
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }

    override func cancelOperation(_ sender: Any?) { onCancel?() }

    /// 依滑鼠所在的 Dock 位置（下 / 左 / 右）放在圖示旁邊。
    func positionNearDock(mouse: NSPoint) {
        let screen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main
        guard let screen else { return }
        let full = screen.frame, visible = screen.visibleFrame
        let size = frame.size
        let gap: CGFloat = 10
        var origin: NSPoint

        if mouse.x < visible.minX {                 // Dock 在左
            origin = NSPoint(x: visible.minX + gap, y: mouse.y - size.height / 2)
        } else if mouse.x > visible.maxX {          // Dock 在右
            origin = NSPoint(x: visible.maxX - size.width - gap, y: mouse.y - size.height / 2)
        } else if mouse.y < visible.minY || mouse.y < full.minY + 90 {  // Dock 在下（或自動隱藏）
            origin = NSPoint(x: mouse.x - size.width / 2, y: visible.minY + gap)
        } else {                                    // 其他情況：螢幕下方置中
            origin = NSPoint(x: visible.midX - size.width / 2, y: visible.minY + gap + 40)
        }
        origin.x = min(max(origin.x, visible.minX + gap), visible.maxX - size.width - gap)
        origin.y = min(max(origin.y, visible.minY + gap), visible.maxY - size.height - gap)
        setFrameOrigin(origin)
    }
}
