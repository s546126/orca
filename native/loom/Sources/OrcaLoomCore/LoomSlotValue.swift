public enum LoomSlotValue: Equatable, Sendable {
    case bool(Bool)
    case int(Int)
    case string(String)
    case list([LoomSlotValue])
    case record([String: LoomSlotValue])
}

public enum LoomStateProjection {
    public static let slotNames: [String] = [
        "themeDark",
        "windowWidth",
        "windowHeight",
        "appRailWidth",
        "sidebarOpen",
        "sidebarWidth",
        "rightOpen",
        "rightWidth",
        "statusBar",
        "terminalOpen",
        "terminalHeight",
        "settingsOpen",
        "query",
        "draft",
        "terminalDraft",
        "activeProjectId",
        "activeWorktreeId",
        "activeTabId",
        "activeDiffId",
        "rightTab",
        "bridgeStatus",
        "projects",
        "worktrees",
        "agents",
        "messages",
        "tabs",
        "terminalLines",
        "diffFiles",
        "diffLines",
        "settingsRows"
    ]

    public static func slots(from snapshot: DesktopSnapshot) -> [String: LoomSlotValue] {
        let chrome = snapshot.chrome
        let selection = snapshot.selection
        return [
            "themeDark": .bool(snapshot.theme == .dark),
            "windowWidth": .int(snapshot.window.width),
            "windowHeight": .int(snapshot.window.height),
            "appRailWidth": .int(chrome.appRailWidth),
            "sidebarOpen": .bool(chrome.sidebarOpen),
            "sidebarWidth": .int(chrome.sidebarWidth),
            "rightOpen": .bool(chrome.rightOpen),
            "rightWidth": .int(chrome.rightWidth),
            "statusBar": .bool(chrome.statusBar),
            "terminalOpen": .bool(chrome.terminalOpen),
            "terminalHeight": .int(chrome.terminalHeight),
            "settingsOpen": .bool(chrome.settingsOpen),
            "query": .string(snapshot.query),
            "draft": .string(snapshot.draft),
            "terminalDraft": .string(snapshot.terminalDraft),
            "activeProjectId": .string(selection.projectId),
            "activeWorktreeId": .string(selection.worktreeId),
            "activeTabId": .string(selection.tabId),
            "activeDiffId": .string(selection.diffId),
            "rightTab": .string(chrome.rightTab.rawValue),
            "bridgeStatus": .string(snapshot.bridge.status.rawValue),
            "projects": .list(snapshot.projects.map(projectSlot)),
            "worktrees": .list(snapshot.worktrees.map(worktreeSlot)),
            "agents": .list(snapshot.agents.map(agentSlot)),
            "messages": .list(snapshot.messages.map(messageSlot)),
            "tabs": .list(snapshot.tabs.map(tabSlot)),
            "terminalLines": .list(snapshot.terminalLines.map { line in
                .record(["id": .string(line.id), "text": .string(line.text)])
            }),
            "diffFiles": .list(snapshot.diffFiles.map(diffFileSlot)),
            "diffLines": .list(snapshot.diffLines.map(diffLineSlot)),
            "settingsRows": .list(snapshot.settings.map { row in
                .record([
                    "id": .string(row.id),
                    "title": .string(row.title),
                    "value": .string(row.value)
                ])
            })
        ]
    }
}

private func projectSlot(_ project: ProjectRecord) -> LoomSlotValue {
    .record([
        "id": .string(project.id),
        "name": .string(project.name),
        "path": .string(project.path)
    ])
}

private func worktreeSlot(_ worktree: WorktreeRecord) -> LoomSlotValue {
    .record([
        "id": .string(worktree.id),
        "projectId": .string(worktree.projectId),
        "name": .string(worktree.name),
        "branch": .string(worktree.branch),
        "status": .string(worktree.status.rawValue),
        "agentCount": .int(worktree.agentCount)
    ])
}

private func agentSlot(_ agent: AgentRecord) -> LoomSlotValue {
    .record([
        "id": .string(agent.id),
        "worktreeId": .string(agent.worktreeId),
        "name": .string(agent.name),
        "provider": .string(agent.provider),
        "status": .string(agent.status.rawValue)
    ])
}

private func messageSlot(_ message: MessageRecord) -> LoomSlotValue {
    .record([
        "id": .string(message.id),
        "role": .string(message.role.rawValue),
        "author": .string(message.author),
        "text": .string(message.text),
        "day": .string(message.day),
        "quote": .string(message.quote),
        "out": .bool(message.role == .user)
    ])
}

private func tabSlot(_ tab: TabRecord) -> LoomSlotValue {
    .record([
        "id": .string(tab.id),
        "title": .string(tab.title),
        "kind": .string(tab.kind.rawValue),
        "selected": .bool(tab.selected)
    ])
}

private func diffFileSlot(_ file: DiffFileRecord) -> LoomSlotValue {
    .record([
        "id": .string(file.id),
        "path": .string(file.path),
        "additions": .int(file.additions),
        "deletions": .int(file.deletions)
    ])
}

private func diffLineSlot(_ line: DiffLineRecord) -> LoomSlotValue {
    .record([
        "id": .string(line.id),
        "fileId": .string(line.fileId),
        "text": .string(line.text),
        "kind": .string(line.kind.rawValue)
    ])
}
