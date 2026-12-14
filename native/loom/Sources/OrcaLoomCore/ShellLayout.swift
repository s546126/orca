public struct ShellPointRect: Equatable, Sendable, Codable {
    public var x: Int
    public var y: Int
    public var width: Int
    public var height: Int

    public init(x: Int, y: Int, width: Int, height: Int) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }
}

public struct ShellLayoutInput: Equatable, Sendable, Codable {
    public var width: Int
    public var height: Int
    public var appRailWidth: Int
    public var sidebarOpen: Bool
    public var sidebarWidth: Int
    public var rightOpen: Bool
    public var rightWidth: Int
    public var statusBar: Bool
    public var terminalOpen: Bool
    public var terminalHeight: Int

    public init(
        width: Int,
        height: Int,
        appRailWidth: Int,
        sidebarOpen: Bool,
        sidebarWidth: Int,
        rightOpen: Bool,
        rightWidth: Int,
        statusBar: Bool,
        terminalOpen: Bool,
        terminalHeight: Int
    ) {
        self.width = width
        self.height = height
        self.appRailWidth = appRailWidth
        self.sidebarOpen = sidebarOpen
        self.sidebarWidth = sidebarWidth
        self.rightOpen = rightOpen
        self.rightWidth = rightWidth
        self.statusBar = statusBar
        self.terminalOpen = terminalOpen
        self.terminalHeight = terminalHeight
    }
}

public struct ShellFrames: Equatable, Sendable, Codable {
    public var titlebar: ShellPointRect
    public var rail: ShellPointRect
    public var sidebar: ShellPointRect
    public var main: ShellPointRect
    public var card: ShellPointRect
    public var tabStrip: ShellPointRect
    public var transcript: ShellPointRect
    public var composer: ShellPointRect
    public var terminal: ShellPointRect
    public var rightSidebar: ShellPointRect
    public var statusBar: ShellPointRect
}

public enum ShellLayout {
    public static func frames(_ input: ShellLayoutInput) -> ShellFrames {
        let width = max(0, input.width)
        let height = max(0, input.height)
        let titlebarHeight = min(ChromeMetrics.titlebarHeight, height)
        let statusHeight = input.statusBar ? min(ChromeMetrics.statusBarHeight, max(0, height - titlebarHeight)) : 0
        let bodyY = titlebarHeight
        let bodyHeight = max(0, height - titlebarHeight - statusHeight)
        let railWidth = input.appRailWidth > 0 ? ChromeMetrics.appRailWidth : 0
        let sidebarWidth = input.sidebarOpen
            ? clamp(input.sidebarWidth, ChromeMetrics.sidebarMinWidth, ChromeMetrics.sidebarMaxWidth)
            : 0
        let left = railWidth + sidebarWidth
        let requestedRight = input.rightOpen
            ? clamp(input.rightWidth, ChromeMetrics.rightSidebarMinWidth, ChromeMetrics.rightSidebarMaxWidth)
            : 0
        let maxRight = max(0, width - left - ChromeMetrics.minNonSidebarArea)
        var rightWidth = min(requestedRight, maxRight)
        if rightWidth < ChromeMetrics.rightSidebarMinWidth {
            rightWidth = 0
        }
        let mainWidth = max(0, width - left - rightWidth)
        let inset = ChromeMetrics.shellCardInset
        let cardWidth = max(0, mainWidth - inset * 2)
        let cardHeight = max(0, bodyHeight - inset * 2)
        let cardX = left + (cardWidth == 0 ? 0 : inset)
        let cardY = bodyY + (cardHeight == 0 ? 0 : inset)
        let tabHeight = min(ChromeMetrics.tabRowHeight, cardHeight)
        let composerHeight = min(ChromeMetrics.composerHeight, max(0, cardHeight - tabHeight))
        var terminalHeight = input.terminalOpen
            ? clamp(input.terminalHeight, ChromeMetrics.terminalMinHeight, ChromeMetrics.terminalMaxHeight)
            : 0
        var transcriptHeight = cardHeight - tabHeight - composerHeight - terminalHeight
        if transcriptHeight < ChromeMetrics.transcriptMinHeight && terminalHeight > 0 {
            let give = min(ChromeMetrics.transcriptMinHeight - transcriptHeight, terminalHeight)
            terminalHeight -= give
            transcriptHeight += give
        }
        if transcriptHeight < 0 {
            transcriptHeight = 0
        }
        let transcriptY = cardY + tabHeight
        let composerY = transcriptY + transcriptHeight
        let terminalY = composerY + composerHeight
        return ShellFrames(
            titlebar: ShellPointRect(x: 0, y: 0, width: width, height: titlebarHeight),
            rail: ShellPointRect(x: 0, y: bodyY, width: railWidth, height: bodyHeight),
            sidebar: ShellPointRect(x: railWidth, y: bodyY, width: sidebarWidth, height: bodyHeight),
            main: ShellPointRect(x: left, y: bodyY, width: mainWidth, height: bodyHeight),
            card: ShellPointRect(x: cardX, y: cardY, width: cardWidth, height: cardHeight),
            tabStrip: ShellPointRect(x: cardX, y: cardY, width: cardWidth, height: tabHeight),
            transcript: ShellPointRect(x: cardX, y: transcriptY, width: cardWidth, height: transcriptHeight),
            composer: ShellPointRect(x: cardX, y: composerY, width: cardWidth, height: composerHeight),
            terminal: ShellPointRect(x: cardX, y: terminalY, width: cardWidth, height: terminalHeight),
            rightSidebar: ShellPointRect(x: width - rightWidth, y: bodyY, width: rightWidth, height: bodyHeight),
            statusBar: ShellPointRect(x: 0, y: height - statusHeight, width: width, height: statusHeight)
        )
    }
}

private func clamp(_ value: Int, _ lower: Int, _ upper: Int) -> Int {
    min(upper, max(lower, value))
}
