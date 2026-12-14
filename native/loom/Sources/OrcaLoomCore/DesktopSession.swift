import Foundation

public enum SessionEffect: Equatable, Sendable {
    case none
    case forward(channel: String, args: [String: String])
    case unavailable(String)
}

public struct DesktopSession: Equatable, Sendable {
    public var snapshot: DesktopSnapshot
    public private(set) var nextLocalMessage: Int
    public private(set) var nextTerminalLine: Int

    public init(snapshot: DesktopSnapshot, nextLocalMessage: Int = 1, nextTerminalLine: Int = 1) {
        self.snapshot = snapshot
        self.nextLocalMessage = nextLocalMessage
        self.nextTerminalLine = nextTerminalLine
    }

    public mutating func apply(_ command: ShellCommand) -> SessionEffect {
        switch command {
        case .toggleSidebar:
            snapshot.chrome.sidebarOpen.toggle()
            return .none
        case .toggleRightSidebar:
            snapshot.chrome.rightOpen.toggle()
            return .none
        case .toggleTerminal:
            snapshot.chrome.terminalOpen.toggle()
            return .none
        case .openSettings:
            snapshot.chrome.settingsOpen = true
            return .none
        case .createWorktree:
            return .forward(channel: "worktrees:create", args: ["projectId": snapshot.selection.projectId])
        case .closeTab:
            closeSelectedTab()
            return .none
        case .quickOpen:
            return .unavailable("worktree.quickOpen")
        case .palette:
            return .unavailable("worktree.palette")
        case .toggleFloatingTerminal:
            return .unavailable("floatingTerminal.toggle")
        }
    }

    public mutating func setSidebarOpen(_ open: Bool) {
        snapshot.chrome.sidebarOpen = open
    }

    public mutating func setRightOpen(_ open: Bool) {
        snapshot.chrome.rightOpen = open
    }

    public mutating func setTerminalOpen(_ open: Bool) {
        snapshot.chrome.terminalOpen = open
    }

    public mutating func setSettingsOpen(_ open: Bool) {
        snapshot.chrome.settingsOpen = open
    }

    public mutating func setTheme(dark: Bool) {
        snapshot.theme = dark ? .dark : .light
        replaceSetting("appearance", value: dark ? "Dark" : "Light")
    }

    public mutating func setMaterial(_ material: WindowMaterialKind) {
        snapshot.material = material
        replaceSetting("material", value: material.rawValue)
    }

    public mutating func setBridge(_ status: BridgeLink) {
        snapshot.bridge.status = status
        replaceSetting("bridge", value: status.rawValue)
    }

    public mutating func selectWorktree(id: String) {
        guard let worktree = snapshot.worktrees.first(where: { $0.id == id }) else {
            return
        }
        snapshot.selection.worktreeId = worktree.id
        snapshot.selection.projectId = worktree.projectId
    }

    public mutating func selectTab(id: String) {
        guard snapshot.tabs.contains(where: { $0.id == id }) else {
            return
        }
        snapshot.selection.tabId = id
        for index in snapshot.tabs.indices {
            snapshot.tabs[index].selected = snapshot.tabs[index].id == id
        }
    }

    public mutating func selectDiff(id: String) {
        guard snapshot.diffFiles.contains(where: { $0.id == id }) else {
            return
        }
        snapshot.selection.diffId = id
    }

    public mutating func setRightTab(_ page: RightSidebarPage) {
        snapshot.chrome.rightTab = page
    }

    public mutating func setDraft(_ text: String) {
        snapshot.draft = text
    }

    public mutating func sendDraft() -> SessionEffect {
        let text = snapshot.draft.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.isEmpty {
            return .none
        }
        snapshot.draft = ""
        let record = MessageRecord(
            id: "m-local-\(nextLocalMessage)",
            role: .user,
            author: "You",
            text: text,
            day: "Today",
            quote: ""
        )
        nextLocalMessage += 1
        snapshot.messages.append(record)
        return .forward(
            channel: "nativeChat:send",
            args: ["text": text, "worktreeId": snapshot.selection.worktreeId]
        )
    }

    public mutating func setTerminalDraft(_ text: String) {
        snapshot.terminalDraft = text
    }

    public mutating func submitTerminalDraft() -> SessionEffect {
        let text = snapshot.terminalDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.isEmpty {
            return .none
        }
        snapshot.terminalDraft = ""
        snapshot.terminalLines.append(
            TerminalLineRecord(id: "t-local-\(nextTerminalLine)", text: "$ \(text)")
        )
        nextTerminalLine += 1
        return .forward(
            channel: "pty:write",
            args: ["data": text + "\n", "worktreeId": snapshot.selection.worktreeId]
        )
    }

    public mutating func setTerminalHeight(_ height: Int) {
        snapshot.chrome.terminalHeight = min(
            ChromeMetrics.terminalMaxHeight,
            max(ChromeMetrics.terminalMinHeight, height)
        )
    }

    private mutating func closeSelectedTab() {
        guard snapshot.tabs.count > 1 else {
            return
        }
        let selected = snapshot.selection.tabId
        snapshot.tabs.removeAll { $0.id == selected }
        if let first = snapshot.tabs.first {
            selectTab(id: first.id)
        }
    }

    private mutating func replaceSetting(_ id: String, value: String) {
        if let index = snapshot.settings.firstIndex(where: { $0.id == id }) {
            snapshot.settings[index].value = value
        }
    }
}
