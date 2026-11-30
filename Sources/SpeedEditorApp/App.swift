import SwiftUI
import SpeedEditorCore

@main
struct SpeedEditorKeysApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    var body: some Scene {
        MenuBarExtra {
            MenuContent(model: AppDelegate.model)
        } label: {
            StatusIcon(model: AppDelegate.model)
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    static let model = AppModel()
    private var window: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // `--render-window <file.png>`: draw the window to a picture and quit, without touching the
        // device. Used to make the manual's screenshots in any language (-AppleLanguages "(sv)").
        let args = CommandLine.arguments
        if let i = args.firstIndex(of: "--render-window"), i + 1 < args.count {
            Self.model.selectedKey = .cam2
            NSApp.appearance = NSAppearance(named: .aqua)   // the manual's pictures are light
            showWindow()
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                self.render(to: args[i + 1])
                NSApp.terminate(nil)
            }
            return
        }
        Self.model.showWindow = { [weak self] in self?.showWindow() }
        Self.model.renderWindow = { [weak self] path in self?.render(to: path) }
        Self.model.start()
        // First start (no saved profile yet): show the window so the user sees what the app is.
        if !FileManager.default.fileExists(atPath: AppModel.profileURL.path) {
            Self.model.saveProfile()
            // Starting before Resolve is what makes the keys work, so start at login from day one.
            Self.model.startsAtLogin = true
            showWindow()
        }
    }

    /// Double-clicking the app while it runs opens the window.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showWindow()
        return true
    }

    /// Test aid: draws the window's content to a PNG without needing screen recording permission.
    func render(to path: String) {
        guard let view = window?.contentView else { Log.write("render: no window"); return }
        guard let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return }
        view.cacheDisplay(in: view.bounds, to: rep)
        let ok = (try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))) != nil
        Log.write("render to \(path): \(ok)")
    }

    func showWindow() {
        if window == nil {
            let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1160, height: 660),
                             styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
            w.title = "Speed Editor Keys"
            w.contentView = NSHostingView(rootView: KeyboardWindow(model: Self.model))
            w.contentMinSize = NSSize(width: 1080, height: 600)
            w.isReleasedWhenClosed = false
            w.center()
            w.setFrameAutosaveName("KeysWindow")
            window = w
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}

struct StatusIcon: View {
    @ObservedObject var model: AppModel
    var body: some View { Image(systemName: model.statusSymbol) }
}

struct MenuContent: View {
    @ObservedObject var model: AppModel

    var body: some View {
        Text(model.statusText)
        if let b = model.battery {
            Text(b.charging ? LF("Battery %d %% (charging)", b.percent) : LF("Battery %d %%", b.percent))
        }
        if case .connected = model.status, model.resolveRunning {
            Button(L("Hand Speed Editor to Resolve (restarts Resolve)…")) { model.handOverToResolve() }
        }
        if (model.status == .takenByOther || model.status == .handedToResolve), model.resolveRunning {
            Button(L("Take back Speed Editor (restarts Resolve)…")) { model.takeBackFromResolve() }
        }
        Divider()
        Button(L("Edit keys…")) { model.showWindow?() }
        Toggle(L("Open at login"), isOn: Binding(get: { model.startsAtLogin }, set: { model.startsAtLogin = $0 }))
        Divider()
        Button(L("Quit Speed Editor Keys")) { model.quitApp() }
    }
}

extension AppModel {
    var statusText: String {
        switch status {
        case .searching: L("Looking for the Speed Editor")
        case .takenByOther: Resolve.isRunning ? L("Resolve has the Speed Editor") : L("Another app has the Speed Editor")
        case .connected(let t): LF("Connected via %@", t == "USB" ? "USB" : "Bluetooth")
        case .failed(let why): why
        case .handedToResolve: L("Handed to Resolve. Comes back when Resolve quits")
        }
    }
    var statusSymbol: String {
        switch status {
        case .connected: "dial.medium.fill"
        case .searching: "dial.low"
        case .handedToResolve: "pause.circle"
        default: "exclamationmark.triangle"
        }
    }
}
