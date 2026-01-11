import SwiftUI

// MARK: - 透明窗口委托
class TransparentWindowDelegate: NSObject, NSWindowDelegate {
    @Binding var isEditMode: Bool

    init(isEditMode: Binding<Bool>) {
        self._isEditMode = isEditMode
    }

    func windowDidChangeOcclusionState(_ notification: Notification) {
        // 窗口被遮挡时保持可见
    }

    func windowDidBecomeKey(_ notification: Notification) {
        // 窗口成为焦点时，确保鼠标事件处理正确
    }
}

// MARK: - 透明窗口包装器
struct TransparentWindowView<T: View>: NSViewRepresentable {
    let view: T
    @Binding var isEditMode: Bool

    func makeNSView(context: NSViewRepresentableContext<TransparentWindowView>) -> NSView {
        let hostingController = NSHostingController(rootView: view)
        hostingController.view.translatesAutoresizingMaskIntoConstraints = false
        hostingController.view.wantsLayer = true
        hostingController.view.layer?.backgroundColor = NSColor.clear.cgColor

        // 确保视图透明
        hostingController.view.alphaValue = 1.0

        return hostingController.view
    }

    func updateNSView(_ nsView: NSView, context: NSViewRepresentableContext<TransparentWindowView>) {
        // 更新窗口的鼠标事件穿透状态
        if let window = nsView.window {
            window.ignoresMouseEvents = !isEditMode
        }
    }
}

// MARK: - 使用 AppKit 创建透明窗口的辅助函数
final class TransparentWindowManager {
    static let shared = TransparentWindowManager()

    private var mainWindow: NSWindow?

    private init() {}

    func createTransparentWindow() -> NSWindow {
        // 获取主屏幕尺寸
        guard let screen = NSScreen.main else {
            fatalError("No main screen available")
        }

        let screenFrame = screen.frame

        // 创建透明窗口
        let window = NSWindow(
            contentRect: screenFrame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )

        // 设置窗口属性
        window.isOpaque = false
        window.backgroundColor = .clear
        window.level = .screenSaver // 悬浮在所有窗口之上
        window.ignoresMouseEvents = false
        window.hasShadow = false
        window.isMovable = false // 固定位置
        window.isMovableByWindowBackground = false

        // 禁用窗口装饰
        window.standardWindowButton(.closeButton)?.isHidden = true
        window.standardWindowButton(.miniaturizeButton)?.isHidden = true
        window.standardWindowButton(.zoomButton)?.isHidden = true

        mainWindow = window
        return window
    }

    func updateMouseEvents(enabled: Bool) {
        mainWindow?.ignoresMouseEvents = !enabled
    }

    func closeWindow() {
        mainWindow?.close()
        mainWindow = nil
    }
}
