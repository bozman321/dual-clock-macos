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
    private var formatMenuItem: NSMenuItem?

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

        store.onTick = { [weak self] in
            self?.updateStatusBarTitle()
        }

        updateStatusBarTitle()
        refreshMenuState()
    }

    private func setupPanel() {
        let initialRect = NSRect(x: 0, y: 0, width: 444, height: 280)
        panel = FloatingWidgetPanel(contentRect: initialRect)
        panel.delegate = self

        let contentView = ContentView(
            store: store,
            onHideRequested: { [weak self] in
                self?.minimizeToMenuBar()
            },
            onLayoutChanged: { [weak self] in
                self?.resizePanelToFit(keepTopAnchored: true)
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
            button.toolTip = "左键：显示/隐藏双城时钟小组件 · 右键：打开设置菜单"
        }

        let menu = NSMenu()

        let toggleItem = NSMenuItem(title: "隐藏到顶部菜单栏", action: #selector(togglePanel), keyEquivalent: "w")
        toggleItem.target = self
        menu.addItem(toggleItem)
        self.toggleWidgetMenuItem = toggleItem

        let pinItem = NSMenuItem(title: "切换为：贴在桌面", action: #selector(togglePinMode), keyEquivalent: "p")
        pinItem.target = self
        menu.addItem(pinItem)
        self.pinModeMenuItem = pinItem

        let swapItem = NSMenuItem(title: "互换两地城市", action: #selector(swapCities), keyEquivalent: "s")
        swapItem.target = self
        menu.addItem(swapItem)

        let formatItem = NSMenuItem(title: "切换 12/24 小时制", action: #selector(toggleHourFormat), keyEquivalent: "t")
        formatItem.target = self
        menu.addItem(formatItem)
        self.formatMenuItem = formatItem

        let opacityParent = NSMenuItem(title: "窗口透明度", action: nil, keyEquivalent: "")
        let opacitySubmenu = NSMenu()
        for pct in [100, 85, 70, 55, 40] {
            let item = NSMenuItem(title: "\(pct)%", action: #selector(setOpacityFromMenu(_:)), keyEquivalent: "")
            item.target = self
            item.tag = pct
            opacitySubmenu.addItem(item)
        }
        opacityParent.submenu = opacitySubmenu
        menu.addItem(opacityParent)

        menu.addItem(NSMenuItem.separator())

        let resetPosItem = NSMenuItem(title: "重置小组件位置到右上角", action: #selector(resetPosition), keyEquivalent: "")
        resetPosItem.target = self
        menu.addItem(resetPosItem)

        menu.addItem(NSMenuItem.separator())

        let quitItem = NSMenuItem(title: "退出双城时钟", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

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
        toggleWidgetMenuItem?.title = isVisible ? "最小化到顶部菜单栏" : "显示桌面小组件"
        pinModeMenuItem?.title = store.pinMode == .floating ? "切换为：贴在桌面（不遮挡窗口）" : "切换为：悬浮置顶"
        formatMenuItem?.title = store.use24Hour ? "切换为 12 小时制 (AM/PM)" : "切换为 24 小时制"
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
