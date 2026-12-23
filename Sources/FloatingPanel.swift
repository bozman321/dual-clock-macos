import AppKit

final class FloatingWidgetPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }

    init(contentRect: NSRect) {
        super.init(
            contentRect: contentRect,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        self.isOpaque = false
        self.backgroundColor = .clear
        self.hasShadow = true
        self.isMovableByWindowBackground = true
        self.hidesOnDeactivate = false
        self.animationBehavior = .utilityWindow
        self.isReleasedWhenClosed = false
    }

    func applyPinMode(_ mode: WindowPinMode) {
        switch mode {
        case .floating:
            self.level = .floating
            self.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        case .desktop:
            let desktopLevel = Int(CGWindowLevelForKey(.desktopIconWindow)) + 1
            self.level = NSWindow.Level(rawValue: desktopLevel)
            self.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        case .normal:
            self.level = .normal
            self.collectionBehavior = [.managed]
        }
    }

    func saveFramePosition() {
        let origin = self.frame.origin
        UserDefaults.standard.set(Double(origin.x), forKey: "DualClock.windowX")
        UserDefaults.standard.set(Double(origin.y), forKey: "DualClock.windowY")
    }

    func restoreFramePosition() {
        let defaults = UserDefaults.standard
        if defaults.object(forKey: "DualClock.windowX") != nil,
           defaults.object(forKey: "DualClock.windowY") != nil {
            let x = defaults.double(forKey: "DualClock.windowX")
            let y = defaults.double(forKey: "DualClock.windowY")
            let candidate = NSPoint(x: x, y: y)
            // Make sure saved position is still visible on at least one screen
            let isOnScreen = NSScreen.screens.contains { screen in
                screen.visibleFrame.insetBy(dx: -120, dy: -120).contains(candidate)
            }
            if isOnScreen {
                self.setFrameOrigin(candidate)
                return
            }
        }

        // Default: top-right corner of main screen (like macOS desktop widgets)
        if let screen = NSScreen.main {
            let visible = screen.visibleFrame
            let x = visible.maxX - self.frame.width - 24
            let y = visible.maxY - self.frame.height - 24
            self.setFrameOrigin(NSPoint(x: x, y: y))
        }
    }
}
