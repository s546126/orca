// Point sizes copied from the Electron desktop shell. See protocol/chrome-metrics.json.
public enum ChromeMetrics {
    public static let titlebarHeight = 36
    public static let tabRowHeight = 32
    public static let statusBarHeight = 24
    public static let appRailWidth = 40
    public static let sidebarDefaultWidth = 280
    public static let sidebarMinWidth = 220
    public static let sidebarMaxWidth = 500
    public static let rightSidebarDefaultWidth = 280
    public static let rightSidebarMinWidth = 220
    public static let rightSidebarMaxWidth = 4000
    public static let minNonSidebarArea = 320
    public static let trafficLightX = 16
    public static let trafficLightRadius = 6
    public static let titlebarCenter = 18
    public static let trafficLightInset = 80
    public static let shellCardInset = 6
    public static let shellCardRadius = 8
    public static let composerHeight = 52
    public static let terminalDefaultHeight = 180
    public static let terminalMinHeight = 80
    public static let terminalMaxHeight = 400
    public static let transcriptMinHeight = 120
    public static let chatContentMaxWidth = 736

    public static var trafficLightY: Int {
        titlebarCenter - trafficLightRadius
    }
}
