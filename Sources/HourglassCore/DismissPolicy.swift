import CoreGraphics

/// 判斷一次滑鼠點擊要不要關閉彈窗：點在彈窗範圍內（含邊緣）就不關。
public enum DismissPolicy {
    public static func shouldDismiss(clickAt point: CGPoint, panelFrame: CGRect) -> Bool {
        !panelFrame.insetBy(dx: -1, dy: -1).contains(point)
    }
}
