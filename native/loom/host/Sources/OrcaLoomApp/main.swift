import AppKit

final class OrcaLoomAppDelegate: NSObject, NSApplicationDelegate {
    private var controller: DesktopWindowController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        do {
            let window = try DesktopWindowController(options: HostOptions.parse())
            controller = window
            window.show()
        } catch {
            let line = Data("orca-loom: \(error)\n".utf8)
            FileHandle.standardError.write(line)
            NSApplication.shared.terminate(nil)
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}

let application = NSApplication.shared
let delegate = OrcaLoomAppDelegate()
application.delegate = delegate
application.setActivationPolicy(.regular)
application.run()
