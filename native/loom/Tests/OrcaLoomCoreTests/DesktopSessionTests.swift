import XCTest
import OrcaLoomCore

final class DesktopSessionTests: XCTestCase {
    func testFixtureProjectsAndPresence() throws {
        let snapshot = try loadDesktopSnapshot(from: FixturePaths.data("fixtures/desktop-snapshot.json"))
        XCTAssertEqual(snapshot.projects.map(\.id), ["proj-orca", "proj-notes"])
        XCTAssertEqual(snapshot.worktrees.map(\.status), [.live, .live, .unverifiable, .exited])
        XCTAssertEqual(snapshot.selection.worktreeId, "wt-loom")
        let slots = LoomStateProjection.slots(from: snapshot)
        let declared = try JSONDecoder().decode([String].self, from: FixturePaths.data("protocol/loom-slots.json"))
        XCTAssertEqual(Set(slots.keys), Set(declared))
        XCTAssertEqual(Set(LoomStateProjection.slotNames), Set(declared))
    }

    func testRejectsAnUnknownPresence() {
        let broken = #"{"version":1,"theme":"dark","material":"off","window":{"width":1280,"height":800},"chrome":{"appRailWidth":0,"sidebarOpen":true,"sidebarWidth":280,"rightOpen":false,"rightWidth":280,"statusBar":true,"terminalOpen":false,"terminalHeight":180,"settingsOpen":false,"rightTab":"diff"},"selection":{"projectId":"p","worktreeId":"w","tabId":"t","diffId":"d"},"bridge":{"status":"offline"},"query":"","draft":"","terminalDraft":"","projects":[{"id":"p","name":"P","path":"/p"}],"worktrees":[{"id":"w","projectId":"p","name":"w","branch":"main","status":"running","agentCount":0}],"agents":[],"messages":[],"tabs":[],"terminalLines":[],"diffFiles":[],"diffLines":[],"settings":[]}"#
        XCTAssertThrowsError(try loadDesktopSnapshot(from: Data(broken.utf8)))
    }

    func testSendAppendsOnceAndTerminalWriteNamesThePtyChannel() throws {
        var session = DesktopSession(snapshot: try loadDesktopSnapshot(from: FixturePaths.data("fixtures/desktop-snapshot.json")))
        session.setDraft("  Hello  ")
        let sent = session.sendDraft()
        guard case let .forward(channel, args) = sent else {
            return XCTFail("expected a forward effect")
        }
        XCTAssertEqual(channel, "nativeChat:send")
        XCTAssertEqual(args["text"], "Hello")
        XCTAssertEqual(session.snapshot.draft, "")
        XCTAssertEqual(session.snapshot.messages.last?.text, "Hello")
        XCTAssertEqual(session.sendDraft(), .none)

        session.setTerminalDraft("pwd")
        let wrote = session.submitTerminalDraft()
        guard case let .forward(pty, ptyArgs) = wrote else {
            return XCTFail("expected a pty forward")
        }
        XCTAssertEqual(pty, "pty:write")
        XCTAssertEqual(ptyArgs["data"], "pwd\n")
        XCTAssertEqual(session.snapshot.terminalLines.last?.text, "$ pwd")
    }

    func testSidebarAndWorktreeSelectionStayInsideTheSnapshot() throws {
        var session = DesktopSession(snapshot: try loadDesktopSnapshot(from: FixturePaths.data("fixtures/desktop-snapshot.json")))
        XCTAssertEqual(session.apply(.toggleSidebar), .none)
        XCTAssertFalse(session.snapshot.chrome.sidebarOpen)
        session.selectWorktree(id: "missing")
        XCTAssertEqual(session.snapshot.selection.worktreeId, "wt-loom")
        session.selectWorktree(id: "wt-notes")
        XCTAssertEqual(session.snapshot.selection.projectId, "proj-notes")
        session.setTheme(dark: false)
        XCTAssertEqual(session.snapshot.theme, .light)
        XCTAssertEqual(session.snapshot.settings.first { $0.id == "appearance" }?.value, "Light")
        XCTAssertEqual(session.apply(.palette), .unavailable("worktree.palette"))
        XCTAssertEqual(session.apply(.quickOpen), .unavailable("worktree.quickOpen"))
        XCTAssertEqual(session.apply(.toggleFloatingTerminal), .unavailable("floatingTerminal.toggle"))
    }

    func testDarwinChordsMatchTheElectronDefaults() {
        XCTAssertEqual(KeybindingTable.command(for: KeyChord(key: "b", command: true)), .toggleSidebar)
        XCTAssertEqual(KeybindingTable.command(for: KeyChord(key: "l", command: true)), .toggleRightSidebar)
        XCTAssertEqual(KeybindingTable.command(for: KeyChord(key: "t", command: true)), .toggleTerminal)
        XCTAssertEqual(KeybindingTable.command(for: KeyChord(key: ",", command: true)), .openSettings)
        XCTAssertEqual(KeybindingTable.command(for: KeyChord(key: "n", command: true)), .createWorktree)
        XCTAssertEqual(KeybindingTable.command(for: KeyChord(key: "n", command: true, shift: true)), .createWorktree)
        XCTAssertEqual(KeybindingTable.command(for: KeyChord(key: "w", command: true)), .closeTab)
        XCTAssertEqual(KeybindingTable.command(for: KeyChord(key: "k", command: true)), .palette)
        XCTAssertEqual(KeybindingTable.command(for: KeyChord(key: "p", command: true)), .quickOpen)
        XCTAssertEqual(
            KeybindingTable.command(for: KeyChord(key: "a", command: true, option: true)),
            .toggleFloatingTerminal
        )
        XCTAssertNil(KeybindingTable.command(for: KeyChord(key: "b")))
    }

    func testThemeSurfacesMatchMainCss() {
        let dark = DesktopTheme.orca(dark: true)
        XCTAssertEqual(dark.hex("background"), 0x0A0A0A)
        XCTAssertEqual(dark.hex("text"), 0xF0F0F0)
        XCTAssertEqual(dark.hex("groupedBackground"), 0x2A2A2A)
        XCTAssertEqual(dark.hex("card"), 0x171717)
        XCTAssertEqual(dark.hex("green"), 0x16A34A)
        let light = DesktopTheme.orca(dark: false)
        XCTAssertEqual(light.hex("background"), 0xFFFFFF)
        XCTAssertEqual(light.hex("text"), 0x0A0A0A)
        XCTAssertEqual(light.hex("groupedBackground"), 0xF5F5F5)
        XCTAssertEqual(light.hex("separator"), 0xE5E5E5)
    }
}
