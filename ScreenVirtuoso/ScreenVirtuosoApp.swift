//
//  ScreenVirtuosoApp.swift
//  ScreenVirtuoso
//
//  Created by hero on 2026/1/11.
//  屏幕画板应用 - 可悬浮在任意应用窗口之上的透明画板工具
//

import SwiftUI
import Carbon

@main
struct ScreenVirtuosoApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}

// MARK: - 支持局部穿透的内容视图
class PassThroughContentView: NSView {
    var toolbarFrame: CGRect = .zero
    var isPassThroughMode: Bool = false
    
    override func hitTest(_ point: NSPoint) -> NSView? {
        if isPassThroughMode {
            // 检查点是否在工具栏区域内（考虑一些边距）
            let expandedToolbarFrame = toolbarFrame.insetBy(dx: -20, dy: -20)
            if expandedToolbarFrame.contains(point) {
                // 在工具栏区域，正常处理点击
                return super.hitTest(point)
            } else {
                // 不在工具栏区域，返回 nil 让点击穿透
                return nil
            }
        }
        return super.hitTest(point)
    }
}

// MARK: - 支持局部穿透的窗口
class PassThroughWindow: NSWindow {
    var passThroughContentView: PassThroughContentView?
    
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
    
    func setupPassThroughContentView() {
        let contentView = PassThroughContentView(frame: self.frame)
        contentView.autoresizingMask = [.width, .height]
        self.contentView = contentView
        self.passThroughContentView = contentView
    }
    
    func setPassThroughMode(_ enabled: Bool, toolbarFrame: CGRect) {
        passThroughContentView?.isPassThroughMode = enabled
        passThroughContentView?.toolbarFrame = toolbarFrame
        // 设置窗口级别的鼠标事件穿透
        self.ignoresMouseEvents = enabled
    }
}

// MARK: - 应用委托
class AppDelegate: NSObject, NSApplicationDelegate {
    private var drawingWindow: PassThroughWindow?
    private var statusItem: NSStatusItem?
    private var hotKeyID: UInt32 = 0

    func applicationDidFinishLaunching(_ notification: Notification) {
        createMainMenu()
        createDrawingWindow()
        createStatusBarItem()

        // 注册全局快捷键
        registerGlobalHotKey()
    }

    func applicationWillTerminate(_ notification: Notification) {
        // 注销快捷键
        unregisterAllHotKeys()
        drawingWindow?.close()
    }

    // MARK: - 创建菜单栏
    private func createMainMenu() {
        let mainMenu = NSMenu()

        // 应用菜单
        let appMenuItem = NSMenuItem()
        appMenuItem.submenu = NSMenu(title: "Screen Virtuoso")

        let aboutItem = NSMenuItem(title: "关于 Screen Virtuoso", action: #selector(showAbout), keyEquivalent: "")
        aboutItem.target = self

        let separator1 = NSMenuItem.separator()

        let hideItem = NSMenuItem(title: "隐藏窗口", action: #selector(hideWindow), keyEquivalent: "h")
        hideItem.keyEquivalentModifierMask = [.command]
        hideItem.target = self

        let showItem = NSMenuItem(title: "显示窗口", action: #selector(showWindow), keyEquivalent: "w")
        showItem.keyEquivalentModifierMask = [.command]
        showItem.target = self

        let separator2 = NSMenuItem.separator()

        let quitItem = NSMenuItem(title: "退出 Screen Virtuoso", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.keyEquivalentModifierMask = [.command]
        quitItem.target = self

        appMenuItem.submenu?.addItem(aboutItem)
        appMenuItem.submenu?.addItem(separator1)
        appMenuItem.submenu?.addItem(hideItem)
        appMenuItem.submenu?.addItem(showItem)
        appMenuItem.submenu?.addItem(separator2)
        appMenuItem.submenu?.addItem(quitItem)

        mainMenu.addItem(appMenuItem)

        // 编辑菜单（撤销/重做快捷键）
        let editMenuItem = NSMenuItem()
        editMenuItem.submenu = NSMenu(title: "编辑")
        let undoItem = NSMenuItem(title: "撤销", action: nil, keyEquivalent: "z")
        let redoItem = NSMenuItem(title: "重做", action: nil, keyEquivalent: "Z")
        editMenuItem.submenu?.addItem(undoItem)
        editMenuItem.submenu?.addItem(redoItem)
        mainMenu.addItem(editMenuItem)

        NSApplication.shared.mainMenu = mainMenu
    }

    // MARK: - 创建绘制窗口
    private func createDrawingWindow() {
        // 获取主屏幕
        guard let screen = NSScreen.main else {
            print("Error: No main screen available")
            return
        }

        // 使用可见区域（排除状态栏和菜单栏）
        let visibleFrame = screen.visibleFrame
        let screenFrame = screen.frame

        // 创建 SwiftUI 视图
        let drawingView = DrawingBoardView()

        // 创建托管控制器
        let hostingController = NSHostingController(rootView: drawingView)
        hostingController.view.translatesAutoresizingMaskIntoConstraints = false

        // 创建窗口（使用自定义的 PassThroughWindow 支持局部穿透）
        // 使用全屏尺寸，但后续通过 contentView 的约束来控制实际可见区域
        drawingWindow = PassThroughWindow(
            contentRect: screenFrame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )

        guard let window = drawingWindow as? PassThroughWindow else { return }

        // 设置局部穿透内容视图
        window.setupPassThroughContentView()
        
        // 配置窗口
        configureWindow(window)

        // 计算状态栏高度（屏幕高度 - 可见区域高度）
        let menuBarHeight = screenFrame.height - visibleFrame.height - visibleFrame.origin.y
        
        // 设置内容视图
        window.contentView?.addSubview(hostingController.view)

        // 布局约束 - 填充窗口但在顶部留出状态栏空间
        if let contentView = window.contentView {
            NSLayoutConstraint.activate([
                hostingController.view.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
                hostingController.view.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
                hostingController.view.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
                // 顶部留出状态栏高度
                hostingController.view.topAnchor.constraint(equalTo: contentView.topAnchor, constant: menuBarHeight)
            ])
        }

        // 显示窗口
        window.orderFrontRegardless()
        window.makeKeyAndOrderFront(nil)
    }
    

    private func configureWindow(_ window: NSWindow) {
        // 透明背景
        window.isOpaque = false
        window.backgroundColor = .clear

        // 层级设置 - 悬浮在所有窗口之上
        window.level = .screenSaver

        // 始终允许鼠标事件，绘制区域通过 SwiftUI 的 allowsHitTesting 控制
        window.ignoresMouseEvents = false

        // 无阴影
        window.hasShadow = false

        // 禁用移动和调整大小
        window.isMovable = false
        // styleMask 不包含 .resizable 则不可调整大小

        // 隐藏标题栏按钮
        window.standardWindowButton(.closeButton)?.isHidden = true
        window.standardWindowButton(.miniaturizeButton)?.isHidden = true
        window.standardWindowButton(.zoomButton)?.isHidden = true

        // 禁用全屏
        window.collectionBehavior = [.canJoinAllSpaces, .ignoresCycle]

        // 设置委托
        window.delegate = self
    }

    // MARK: - 创建状态栏图标
    private func createStatusBarItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = statusItem?.button {
            button.image = NSImage(systemSymbolName: "pencil.and.outline", accessibilityDescription: "Screen Virtuoso")
            button.action = #selector(statusBarClicked)
            button.target = self
        }

        // 创建左键菜单
        let menu = NSMenu()
        menu.delegate = self  // 设置菜单代理，在显示前更新状态

        let showItem = NSMenuItem(title: "显示窗口", action: #selector(showWindow), keyEquivalent: "")
        showItem.target = self

        let hideItem = NSMenuItem(title: "隐藏窗口", action: #selector(hideWindow), keyEquivalent: "")
        hideItem.target = self

        menu.addItem(showItem)
        menu.addItem(hideItem)
        menu.addItem(NSMenuItem.separator())

        let editModeItem = NSMenuItem(title: "编辑模式", action: #selector(setEditMode), keyEquivalent: "e")
        editModeItem.state = .on
        editModeItem.tag = 1

        let passThroughItem = NSMenuItem(title: "穿透模式", action: #selector(setPassThroughMode), keyEquivalent: "p")
        passThroughItem.state = .off
        passThroughItem.tag = 2

        menu.addItem(editModeItem)
        menu.addItem(passThroughItem)
        menu.addItem(NSMenuItem.separator())

        let quitItem = NSMenuItem(title: "退出", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem?.menu = menu
    }

    // MARK: - 全局快捷键
    private func registerGlobalHotKey() {
        // Cmd+Shift+H: 隐藏窗口 (Cmd = 256, Shift = 512)
        let cmdShift = UInt32(256 | 512)
        registerHotKey(keyCode: UInt32(kVK_ANSI_H), modifiers: cmdShift, action: #selector(hideWindow))

        // Cmd+Shift+S: 显示窗口
        registerHotKey(keyCode: UInt32(kVK_ANSI_S), modifiers: cmdShift, action: #selector(showWindow))

        // Cmd+Shift+M: 切换编辑/穿透模式
        registerHotKey(keyCode: UInt32(kVK_ANSI_M), modifiers: cmdShift, action: #selector(toggleEditMode))
    }

    private func registerHotKey(keyCode: UInt32, modifiers: UInt32, action: Selector) {
        var hotKeyRef: EventHotKeyRef?
        // FourCC: 'SCRN' = 0x5343524E
        let signature = OSType(0x5343524E)
        let hotKeyID = EventHotKeyID(signature: signature, id: keyCode)

        // options 参数使用 0（普通注册）
        let status = RegisterEventHotKey(keyCode, modifiers, hotKeyID, GetApplicationEventTarget(), 0, &hotKeyRef)

        if status == noErr {
            print("Hotkey registered successfully for key code: \(keyCode)")
        } else {
            print("Failed to register hotkey: \(status)")
        }
    }

    private func unregisterAllHotKeys() {
        // 注销所有热键
    }

    // MARK: - Actions
    @objc private func statusBarClicked(sender: NSStatusBarButton) {
        // 左键点击显示窗口
        showWindow()
    }

    @objc private func toggleWindow() {
        drawingWindow?.orderFrontRegardless()
    }

    @objc private func showWindow() {
        drawingWindow?.orderFrontRegardless()
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func hideWindow() {
        drawingWindow?.orderOut(nil)
    }

    @objc private func toggleEditMode() {
        AppStateManager.shared.toggleMode()
        updateMenuState(editMode: AppStateManager.shared.isEditMode)
    }

    @objc private func showAbout() {
        NSApp.orderFrontStandardAboutPanel(nil)
    }

    @objc private func setEditMode() {
        AppStateManager.shared.setEditMode()
        updateMenuState(editMode: true)
    }

    @objc private func setPassThroughMode() {
        AppStateManager.shared.setPassThroughMode()
        updateMenuState(editMode: false)
    }

    @objc private func quitApp() {
        NSApplication.shared.terminate(nil)
    }

    private func updateMenuState(editMode: Bool) {
        statusItem?.menu?.items.forEach { item in
            if item.tag == 1 {
                item.state = editMode ? .on : .off
            } else if item.tag == 2 {
                item.state = editMode ? .off : .on
            }
        }
    }
}

// MARK: - NSWindowDelegate
extension AppDelegate: NSWindowDelegate {
    func windowDidBecomeKey(_ notification: Notification) {
        // 窗口获得焦点
    }

    func windowDidResignKey(_ notification: Notification) {
        // 窗口失去焦点
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        // 阻止窗口关闭，改为隐藏
        sender.orderOut(nil)
        return false
    }
}

// MARK: - NSMenuDelegate
extension AppDelegate: NSMenuDelegate {
    func menuWillOpen(_ menu: NSMenu) {
        // 菜单打开前，同步状态
        let isEditMode = AppStateManager.shared.isEditMode
        updateMenuState(editMode: isEditMode)
    }
}
