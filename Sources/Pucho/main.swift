import AppKit
import QuartzCore
import SwiftUI

/// Animates the main window when Pucho opens and closes.
final class WindowChrome: NSObject, NSWindowDelegate {
    static let shared = WindowChrome()
    private weak var window: NSWindow?
    private var originalDelegate: NSWindowDelegate?
    private var isClosing = false
    private var didOpen = false

    func attach(to window: NSWindow) {
        guard self.window !== window else { return }
        self.window = window
        originalDelegate = window.delegate
        window.delegate = self
        guard !didOpen else { return }
        didOpen = true

        let target = window.frame
        let insetX = target.width * 0.035
        let insetY = target.height * 0.035
        let start = NSRect(x: target.origin.x + insetX, y: target.origin.y + insetY,
                           width: target.width - insetX * 2, height: target.height - insetY * 2)
        window.alphaValue = 0
        window.setFrame(start, display: false)
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.42
            ctx.timingFunction = CAMediaTimingFunction(controlPoints: 0.16, 0.9, 0.24, 1.0)
            window.animator().alphaValue = 1
            window.animator().setFrame(target, display: true)
        }
    }

    func animateOutForQuit(_ window: NSWindow) {
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.2
            ctx.timingFunction = CAMediaTimingFunction(name: .easeIn)
            window.animator().alphaValue = 0
        }
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        if isClosing { return true }
        isClosing = true
        let frame = sender.frame
        let insetX = frame.width * 0.03
        let insetY = frame.height * 0.03
        let end = NSRect(x: frame.origin.x + insetX, y: frame.origin.y + insetY,
                         width: frame.width - insetX * 2, height: frame.height - insetY * 2)
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.22
            ctx.timingFunction = CAMediaTimingFunction(name: .easeIn)
            sender.animator().alphaValue = 0
            sender.animator().setFrame(end, display: true)
        } completionHandler: {
            sender.close()
        }
        return false
    }
}

struct WindowAccessor: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async {
            if let window = view.window { WindowChrome.shared.attach(to: window) }
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async {
            if let window = nsView.window { WindowChrome.shared.attach(to: window) }
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        OllamaProcess.shared.start()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        let visible = NSApp.windows.filter { $0.isVisible && !($0 is NSPanel) }
        guard !visible.isEmpty else { return .terminateNow }
        for window in visible {
            WindowChrome.shared.animateOutForQuit(window)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            sender.reply(toApplicationShouldTerminate: true)
        }
        return .terminateLater
    }

    func applicationWillTerminate(_ notification: Notification) {
        OllamaProcess.shared.stop()
    }
}

@main
struct PuchoApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    init() {
        if let url = Bundle.main.url(forResource: "AppIcon", withExtension: "icns"),
           let icon = NSImage(contentsOf: url) {
            NSApplication.shared.applicationIconImage = icon
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView(store: ChatStore.shared)
        }
    }
}
