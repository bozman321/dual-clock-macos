import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private var panel: FloatingWidgetPanel!
    private var hostingView: NSHostingView<ContentView>!
    private var statusItem: NSStatusItem!
    private var contextMenu: NSMenu!
    private let store = ClockStore()

    private var toggleWidgetMenuItem: NSMenuItem?
    private var pinModeMenuItem: NSMenuItem?
    private var swapMenuItem: NSMenuItem?
    private var formatMenuItem: NSMenuItem?
    private var languageMenuItem: NSMenuItem?
    private var opacityMenuItem: NSMenuItem?
    private var resetPosMenuItem: NSMenuItem?
    private var quitMenuItem: NSMenuItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)

        setupPanel()
        setupStatusBar()

        store.onPinModeChanged = { [weak self] mode in
            self?.panel.applyPinMode(mode)
            self?.refreshMenuState()
        }

        store.onOpacityChanged = { [weak self] value in
            self?.panel.alphaValue = CGFloat(value)
        }

        store.onCompactChanged = { [weak self] in
            DispatchQueue.main.async {
                self?.resizePanelToFit(keepTopAnchored: true)
            }
        }

        store.onLanguageChanged = { [weak self] in
            self?.refreshMenuState()
        }

        store.onTick = { [weak self] in
            self?.updateStatusBarTitle()
        }

        updateStatusBarTitle()
        refreshMenuState()
    }

    private func setupPanel() {
        let initialRect = NSRect(x: 0, y: 0, width: 454, height: 280)
        panel = FloatingWidgetPanel(contentRect: initialRect)
        panel.delegate = self

        let contentView = ContentView(
            store: store,
            onHideRequested: { [weak self] in
                self?.minimizeToMenuBar()
            }
        )

        hostingView = NSHostingView(rootView: contentView)
        hostingView.sizingOptions = [.intrinsicContentSize]

        panel.contentView = hostingView
        resizePanelToFit(keepTopAnchored: false)
        panel.applyPinMode(store.pinMode)
        panel.alphaValue = CGFloat(store.windowOpacity)
        panel.restoreFramePosition()
        panel.orderFrontRegardless()
    }

    private func resizePanelToFit(keepTopAnchored: Bool) {
        guard let panel, let hostingView else { return }
        hostingView.layoutSubtreeIfNeeded()
        let targetSize = hostingView.fittingSize
        guard targetSize.width > 0, targetSize.height > 0 else { return }

        var frame = panel.frame
        if keepTopAnchored {
            let oldTop = frame.maxY
            frame.size = targetSize
            frame.origin.y = oldTop - targetSize.height
        } else {
            frame.size = targetSize
        }
        panel.setFrame(frame, display: true, animate: false)
    }

    private func minimizeToMenuBar() {
        panel.orderOut(nil)
        refreshMenuState()
    }

    private func showPanelFromMenuBarOrDock() {
        resizePanelToFit(keepTopAnchored: true)
        panel.orderFrontRegardless()
        NSApp.activate(ignoringOtherApps: true)
        refreshMenuState()
    }

    private func setupStatusBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.font = NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .medium)
            button.target = self
            button.action = #selector(statusItemClicked(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }

        let menu = NSMenu()

        let toggleItem = NSMenuItem(title: "", action: #selector(togglePanel), keyEquivalent: "w")
        toggleItem.target = self
        menu.addItem(toggleItem)
        self.toggleWidgetMenuItem = toggleItem

        let pinItem = NSMenuItem(title: "", action: #selector(togglePinMode), keyEquivalent: "p")
        pinItem.target = self
        menu.addItem(pinItem)
        self.pinModeMenuItem = pinItem

        let swapItem = NSMenuItem(title: "", action: #selector(swapCities), keyEquivalent: "s")
        swapItem.target = self
        menu.addItem(swapItem)
        self.swapMenuItem = swapItem

        let formatItem = NSMenuItem(title: "", action: #selector(toggleHourFormat), keyEquivalent: "t")
        formatItem.target = self
        menu.addItem(formatItem)
        self.formatMenuItem = formatItem

        let langItem = NSMenuItem(title: "", action: #selector(toggleLanguage), keyEquivalent: "l")
        langItem.target = self
        menu.addItem(langItem)
        self.languageMenuItem = langItem

        let opacityParent = NSMenuItem(title: "", action: nil, keyEquivalent: "")
        let opacitySubmenu = NSMenu()
        for pct in [100, 85, 70, 55, 40] {
            let item = NSMenuItem(title: "\(pct)%", action: #selector(setOpacityFromMenu(_:)), keyEquivalent: "")
            item.target = self
            item.tag = pct
            opacitySubmenu.addItem(item)
        }
        opacityParent.submenu = opacitySubmenu
        menu.addItem(opacityParent)
        self.opacityMenuItem = opacityParent

        menu.addItem(NSMenuItem.separator())

        let resetPosItem = NSMenuItem(title: "", action: #selector(resetPosition), keyEquivalent: "")
        resetPosItem.target = self
        menu.addItem(resetPosItem)
        self.resetPosMenuItem = resetPosItem

        menu.addItem(NSMenuItem.separator())

        let quitItem = NSMenuItem(title: "", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)
        self.quitMenuItem = quitItem

        self.contextMenu = menu
    }

    @objc private func statusItemClicked(_ sender: NSStatusBarButton) {
        guard let event = NSApp.currentEvent else {
            togglePanel()
            return
        }
        if event.type == .rightMouseUp || event.modifierFlags.contains(.control) {
            refreshMenuState()
            statusItem.menu = contextMenu
            statusItem.button?.performClick(nil)
            statusItem.menu = nil
        } else {
            togglePanel()
        }
    }

    private func updateStatusBarTitle() {
        statusItem?.button?.title = store.menuBarTitle()
    }

    private func refreshMenuState() {
        let isVisible = panel?.isVisible ?? false
        let isEN = store.language.isEnglish

        statusItem?.button?.toolTip = isEN
            ? "Left-click: Show/Hide DualClock · Right-click: Settings"
            : "左键：显示/隐藏双城时钟小组件 · 右键：打开设置菜单"

        toggleWidgetMenuItem?.title = isVisible
            ? (isEN ? "Minimize to Menu Bar" : "最小化到顶部菜单栏")
            : (isEN ? "Show Desktop Widget" : "显示桌面小组件")

        pinModeMenuItem?.title = store.pinMode == .floating
            ? (isEN ? "Switch to: Stick to Desktop" : "切换为：贴在桌面（不遮挡窗口）")
            : (isEN ? "Switch to: Always on Top" : "切换为：悬浮置顶")

        swapMenuItem?.title = isEN ? "Swap Cities" : "互换两地城市"

        formatMenuItem?.title = store.use24Hour
            ? (isEN ? "Switch to 12-Hour (AM/PM)" : "切换为 12 小时制 (AM/PM)")
            : (isEN ? "Switch to 24-Hour" : "切换为 24 小时制")

        languageMenuItem?.title = isEN ? "切换为中文 (Chinese)" : "Switch to English"
        opacityMenuItem?.title = isEN ? "Window Opacity" : "窗口透明度"
        resetPosMenuItem?.title = isEN ? "Reset Position to Top-Right" : "重置小组件位置到右上角"
        quitMenuItem?.title = isEN ? "Quit DualClock" : "退出双城时钟"
    }

    @objc private func togglePanel() {
        if panel.isVisible {
            minimizeToMenuBar()
        } else {
            showPanelFromMenuBarOrDock()
        }
    }

    @objc private func togglePinMode() {
        store.pinMode = store.pinMode.next
        if !panel.isVisible {
            showPanelFromMenuBarOrDock()
        }
        refreshMenuState()
    }

    @objc private func swapCities() {
        store.swapCities()
        updateStatusBarTitle()
    }

    @objc private func toggleHourFormat() {
        store.use24Hour.toggle()
        updateStatusBarTitle()
        refreshMenuState()
    }

    @objc private func toggleLanguage() {
        store.language = store.language.toggled
        refreshMenuState()
    }

    @objc private func setOpacityFromMenu(_ sender: NSMenuItem) {
        store.windowOpacity = Double(sender.tag) / 100.0
    }

    @objc private func resetPosition() {
        UserDefaults.standard.removeObject(forKey: "DualClock.windowX")
        UserDefaults.standard.removeObject(forKey: "DualClock.windowY")
        resizePanelToFit(keepTopAnchored: false)
        panel.restoreFramePosition()
        showPanelFromMenuBarOrDock()
    }

    @objc private func quitApp() {
        NSApp.terminate(nil)
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showPanelFromMenuBarOrDock()
        return true
    }

    func windowDidMove(_ notification: Notification) {
        panel.saveFramePosition()
    }
}
