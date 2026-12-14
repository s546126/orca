import Foundation

public enum AppearanceTheme: String, Codable, Equatable, Sendable {
    case dark
    case light
}

public enum WindowMaterialKind: String, Codable, Equatable, Sendable {
    case off
    case blur
    case translucent
}

public enum BridgeLink: String, Codable, Equatable, Sendable {
    case offline
    case live
    case unverifiable
}

public enum AgentPresence: String, Codable, Equatable, Sendable {
    case live
    case unverifiable
    case exited
}

public enum MessageRole: String, Codable, Equatable, Sendable {
    case user
    case assistant
    case tool
}

public enum WorkspaceTabKind: String, Codable, Equatable, Sendable {
    case chat
    case terminal
    case diff
    case browser
}

public enum DiffLineKind: String, Codable, Equatable, Sendable {
    case add
    case del
    case ctx
}

public enum RightSidebarPage: String, Codable, Equatable, Sendable {
    case diff
    case files
}

public struct SnapshotValidation: Error, Equatable, CustomStringConvertible, Sendable {
    public let description: String

    public init(_ description: String) {
        self.description = description
    }
}

public struct WindowSize: Codable, Equatable, Sendable {
    public var width: Int
    public var height: Int
}

public struct ChromeState: Codable, Equatable, Sendable {
    public var appRailWidth: Int
    public var sidebarOpen: Bool
    public var sidebarWidth: Int
    public var rightOpen: Bool
    public var rightWidth: Int
    public var statusBar: Bool
    public var terminalOpen: Bool
    public var terminalHeight: Int
    public var settingsOpen: Bool
    public var rightTab: RightSidebarPage
}

public struct SelectionState: Codable, Equatable, Sendable {
    public var projectId: String
    public var worktreeId: String
    public var tabId: String
    public var diffId: String
}

public struct BridgeState: Codable, Equatable, Sendable {
    public var status: BridgeLink
}

public struct ProjectRecord: Codable, Equatable, Sendable, Identifiable {
    public var id: String
    public var name: String
    public var path: String
}

public struct WorktreeRecord: Codable, Equatable, Sendable, Identifiable {
    public var id: String
    public var projectId: String
    public var name: String
    public var branch: String
    public var status: AgentPresence
    public var agentCount: Int
}

public struct AgentRecord: Codable, Equatable, Sendable, Identifiable {
    public var id: String
    public var worktreeId: String
    public var name: String
    public var provider: String
    public var status: AgentPresence
}

public struct MessageRecord: Codable, Equatable, Sendable, Identifiable {
    public var id: String
    public var role: MessageRole
    public var author: String
    public var text: String
    public var day: String
    public var quote: String
}

public struct TabRecord: Codable, Equatable, Sendable, Identifiable {
    public var id: String
    public var title: String
    public var kind: WorkspaceTabKind
    public var selected: Bool
}

public struct TerminalLineRecord: Codable, Equatable, Sendable, Identifiable {
    public var id: String
    public var text: String
}

public struct DiffFileRecord: Codable, Equatable, Sendable, Identifiable {
    public var id: String
    public var path: String
    public var additions: Int
    public var deletions: Int
}

public struct DiffLineRecord: Codable, Equatable, Sendable, Identifiable {
    public var id: String
    public var fileId: String
    public var text: String
    public var kind: DiffLineKind
}

public struct SettingRecord: Codable, Equatable, Sendable, Identifiable {
    public var id: String
    public var title: String
    public var value: String
}

public struct DesktopSnapshot: Codable, Equatable, Sendable {
    public static let versionNumber = 1

    public var version: Int
    public var theme: AppearanceTheme
    public var material: WindowMaterialKind
    public var window: WindowSize
    public var chrome: ChromeState
    public var selection: SelectionState
    public var bridge: BridgeState
    public var query: String
    public var draft: String
    public var terminalDraft: String
    public var projects: [ProjectRecord]
    public var worktrees: [WorktreeRecord]
    public var agents: [AgentRecord]
    public var messages: [MessageRecord]
    public var tabs: [TabRecord]
    public var terminalLines: [TerminalLineRecord]
    public var diffFiles: [DiffFileRecord]
    public var diffLines: [DiffLineRecord]
    public var settings: [SettingRecord]

    public func validated() throws -> DesktopSnapshot {
        if version != Self.versionNumber {
            throw SnapshotValidation("snapshot version \(version) is not \(Self.versionNumber)")
        }
        if window.width < 320 || window.height < 240 {
            throw SnapshotValidation("window \(window.width)x\(window.height) is below 320x240")
        }
        try requireUnique(projects.map(\.id), label: "project")
        try requireUnique(worktrees.map(\.id), label: "worktree")
        try requireUnique(agents.map(\.id), label: "agent")
        try requireUnique(messages.map(\.id), label: "message")
        try requireUnique(tabs.map(\.id), label: "tab")
        try requireUnique(terminalLines.map(\.id), label: "terminal line")
        try requireUnique(diffFiles.map(\.id), label: "diff file")
        try requireUnique(diffLines.map(\.id), label: "diff line")
        let projectIds = Set(projects.map(\.id))
        for worktree in worktrees where !projectIds.contains(worktree.projectId) {
            throw SnapshotValidation("worktree \(worktree.id) points at missing project \(worktree.projectId)")
        }
        let worktreeIds = Set(worktrees.map(\.id))
        for agent in agents where !worktreeIds.contains(agent.worktreeId) {
            throw SnapshotValidation("agent \(agent.id) points at missing worktree \(agent.worktreeId)")
        }
        if !worktreeIds.contains(selection.worktreeId) && !worktrees.isEmpty {
            throw SnapshotValidation("selected worktree \(selection.worktreeId) is not in the snapshot")
        }
        let fileIds = Set(diffFiles.map(\.id))
        for line in diffLines where !fileIds.contains(line.fileId) {
            throw SnapshotValidation("diff line \(line.id) points at missing file \(line.fileId)")
        }
        return self
    }
}

public func loadDesktopSnapshot(from data: Data) throws -> DesktopSnapshot {
    let decoder = JSONDecoder()
    return try decoder.decode(DesktopSnapshot.self, from: data).validated()
}

private func requireUnique(_ ids: [String], label: String) throws {
    var seen: Set<String> = []
    for id in ids {
        if id.isEmpty {
            throw SnapshotValidation("\(label) id is empty")
        }
        if !seen.insert(id).inserted {
            throw SnapshotValidation("duplicate \(label) id \(id)")
        }
    }
}
