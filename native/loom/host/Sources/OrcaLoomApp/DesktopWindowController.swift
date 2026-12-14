import AppKit
import LoomCompiler
import LoomCore
import LoomUI
import OrcaLoomBridge
import OrcaLoomCore

struct HostOptions {
    var document: URL
    var fixture: URL
    var socket: String?

    static func parse(_ arguments: [String] = CommandLine.arguments) -> HostOptions {
        let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        return HostOptions(
            document: URL(fileURLWithPath: value(arguments, "--document") ?? "Documents/shell.loom", relativeTo: root),
            fixture: URL(fileURLWithPath: value(arguments, "--fixture") ?? "fixtures/desktop-snapshot.json", relativeTo: root),
            socket: value(arguments, "--socket")
        )
    }
}

private func value(_ arguments: [String], _ name: String) -> String? {
    guard let index = arguments.firstIndex(of: name), index + 1 < arguments.count else {
        return nil
    }
    return arguments[index + 1]
}

final class DesktopWindowController: NSObject, NSWindowDelegate {
    private let window: NSWindow
    private let loomView: LoomView
    private let backing: NSView
    private var session: DesktopSession
    private var bridge: DaemonClient?
    private var commandCounter = 0

    init(options: HostOptions) throws {
        let snapshot = try loadDesktopSnapshot(from: Data(contentsOf: options.fixture))
        let source = try String(contentsOf: options.document, encoding: .utf8)
        let document = try LoomCompiler.compile(source, trust: .app)
        session = DesktopSession(snapshot: snapshot)
        let theme = Self.loomTheme(dark: snapshot.theme == .dark)
        let context = LoomUIContext(theme: theme, localize: { $0 })
        loomView = LoomView(
            document: document,
            context: context,
            initialState: LoomSlotEncoder.state(from: snapshot),
            trust: .app
        )
        loomView.routesKeys = true
        loomView.routesShortcutKeys = true
        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: snapshot.window.width, height: snapshot.window.height),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        backing = NSView(frame: window.contentView?.bounds ?? .zero)
        super.init()
        configureWindow(snapshot)
        loomView.onEmit = { [weak self] name, values in
            self?.handleEmit(name, values)
        }
        if let socket = options.socket {
            let client = DaemonClient(path: socket)
            client.onFailure = { [weak self] _ in
                self?.session.setBridge(.unverifiable)
                self?.push(["bridgeStatus", "settingsRows"])
            }
            client.onFrame = { [weak self] frame in
                self?.handleFrame(frame)
            }
            client.start()
            bridge = client
            client.send(DaemonFrame.hello(id: nextId()))
        }
    }

    func show() {
        window.center()
        window.makeKeyAndOrderFront(nil)
        placeTrafficLights()
    }

    func windowDidResize(_ notification: Notification) {
        placeTrafficLights()
        syncWindowSize()
    }

    func windowDidBecomeKey(_ notification: Notification) {
        placeTrafficLights()
    }

    private func syncWindowSize() {
        let bounds = backing.bounds
        session.snapshot.window.width = Int(bounds.width.rounded())
        session.snapshot.window.height = Int(bounds.height.rounded())
        push(["windowWidth", "windowHeight"])
    }

    private func configureWindow(_ snapshot: DesktopSnapshot) {
        window.title = "Orca"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = true
        window.collectionBehavior = [.fullScreenPrimary]
        window.minSize = NSSize(width: 640, height: 420)
        window.delegate = self
        let theme = DesktopTheme.orca(dark: snapshot.theme == .dark)
        window.backgroundColor = nsColor(theme.hex("background") ?? 0x0A0A0A)
        backing.frame = window.contentView?.bounds ?? .zero
        backing.autoresizingMask = [.width, .height]
        installMaterial(snapshot.material, in: backing)
        loomView.frame = backing.bounds
        loomView.autoresizingMask = [.width, .height]
        backing.addSubview(loomView)
        window.contentView = backing
    }

    private func installMaterial(_ material: WindowMaterialKind, in parent: NSView) {
        guard material != .off else {
            return
        }
        let effect = NSVisualEffectView(frame: parent.bounds)
        effect.autoresizingMask = [.width, .height]
        effect.blendingMode = .behindWindow
        effect.state = .active
        effect.material = material == .blur ? .underWindow : .hudWindow
        parent.addSubview(effect, positioned: .below, relativeTo: nil)
    }

    private func handleEmit(_ name: String, _ values: [Value]) {
        switch name {
        case "sidebarOpen":
            if let open = boolValue(values) {
                session.setSidebarOpen(open)
            }
        case "rightOpen":
            if let open = boolValue(values) {
                session.setRightOpen(open)
            }
        case "terminalOpen":
            if let open = boolValue(values) {
                session.setTerminalOpen(open)
            }
        case "settingsOpen":
            if let open = boolValue(values) {
                session.setSettingsOpen(open)
            }
        case "themeDark":
            if let dark = boolValue(values) {
                session.setTheme(dark: dark)
                loomView.replaceTheme(Self.loomTheme(dark: dark))
                window.backgroundColor = nsColor(DesktopTheme.orca(dark: dark).hex("background") ?? 0)
                push(["settingsRows", "themeDark"])
            }
        case "selectWorktree":
            if let id = stringValue(values) {
                session.selectWorktree(id: id)
                push(["activeWorktreeId", "activeProjectId"])
            }
        case "selectTab":
            if let id = stringValue(values) {
                session.selectTab(id: id)
                push(["activeTabId", "tabs", "rightOpen", "rightTab"])
            }
        case "selectDiff":
            if let id = stringValue(values) {
                session.selectDiff(id: id)
                push(["activeDiffId", "rightTab"])
            }
        case "rightTab":
            if let raw = stringValue(values), let page = RightSidebarPage(rawValue: raw) {
                session.setRightTab(page)
            }
        case "terminalHeight":
            if let height = intValue(values) {
                session.setTerminalHeight(height)
            }
        case "send":
            if let text = stringValue(values) {
                session.setDraft(text)
                forward(session.sendDraft())
                push(["draft", "messages"])
            }
        case "ptyInput":
            if let text = stringValue(values) {
                session.setTerminalDraft(text)
                forward(session.submitTerminalDraft())
                push(["terminalDraft", "terminalLines"])
            }
        case "createWorktree":
            forward(session.apply(.createWorktree))
        case "closeTab":
            _ = session.apply(.closeTab)
            push(["tabs", "activeTabId"])
        case "rail", "copy":
            break
        default:
            break
        }
    }

    private func handleFrame(_ frame: DaemonFrame) {
        guard frame.kind == .event, frame.name == "pty:data", let data = frame.args["data"] else {
            return
        }
        session.snapshot.terminalLines.append(
            TerminalLineRecord(id: nextId(), text: data)
        )
        push(["terminalLines"])
    }

    private func forward(_ effect: SessionEffect) {
        guard case let .forward(channel, args) = effect else {
            return
        }
        guard let bridge else {
            return
        }
        bridge.send(DaemonFrame.command(id: nextId(), channel: channel, args: args))
        if session.snapshot.bridge.status == .offline {
            session.setBridge(.live)
            push(["bridgeStatus", "settingsRows"])
        }
    }

    private func push(_ names: [String]) {
        let slots = LoomStateProjection.slots(from: session.snapshot)
        for name in names {
            if let slot = slots[name] {
                loomView.runtime.set(name, LoomSlotEncoder.encode(slot))
            }
        }
        _ = loomView.runtime.flush()
    }

    private func nextId() -> String {
        commandCounter += 1
        return "loom-\(commandCounter)"
    }

    private func placeTrafficLights() {
        let kinds: [NSWindow.ButtonType] = [.closeButton, .miniaturizeButton, .zoomButton]
        guard let container = window.standardWindowButton(.closeButton)?.superview else {
            return
        }
        var x = CGFloat(ChromeMetrics.trafficLightX)
        for kind in kinds {
            guard let button = window.standardWindowButton(kind) else {
                continue
            }
            let y: CGFloat
            if container.isFlipped {
                y = CGFloat(ChromeMetrics.trafficLightY)
            } else {
                y = container.bounds.height - CGFloat(ChromeMetrics.trafficLightY) - button.frame.height
            }
            button.setFrameOrigin(NSPoint(x: x, y: y))
            x += button.frame.width + 6
        }
    }

    private static func loomTheme(dark: Bool) -> LoomTheme {
        let desktop = DesktopTheme.orca(dark: dark)
        var colors: [String: CGColor] = [:]
        for (name, hex) in desktop.colors {
            let alpha: CGFloat
            if name == "clear" {
                alpha = 0
            } else if name == "overlay" {
                alpha = dark ? 0.55 : 0.4
            } else {
                alpha = 1
            }
            colors[name] = LoomTheme.rgb(hex, alpha)
        }
        return LoomTheme(colors: colors, isDark: dark)
    }
}

private func nsColor(_ hex: UInt32) -> NSColor {
    NSColor(
        srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
        green: CGFloat((hex >> 8) & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255,
        alpha: 1
    )
}

private func stringValue(_ values: [Value]) -> String? {
    values.first?.asString
}

private func boolValue(_ values: [Value]) -> Bool? {
    guard let value = values.first else {
        return nil
    }
    if case let .bool(flag) = value {
        return flag
    }
    return nil
}

private func intValue(_ values: [Value]) -> Int? {
    values.first?.asInt
}
