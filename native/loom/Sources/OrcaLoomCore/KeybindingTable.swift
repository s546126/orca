public struct KeyChord: Equatable, Sendable {
    public var key: String
    public var command: Bool
    public var shift: Bool
    public var option: Bool
    public var control: Bool

    public init(key: String, command: Bool = false, shift: Bool = false, option: Bool = false, control: Bool = false) {
        self.key = key
        self.command = command
        self.shift = shift
        self.option = option
        self.control = control
    }
}

public enum ShellCommand: Equatable, Sendable {
    case toggleSidebar
    case toggleRightSidebar
    case toggleTerminal
    case openSettings
    case createWorktree
    case closeTab
    case quickOpen
    case palette
    case toggleFloatingTerminal
}

public enum KeybindingTable {
    public static func command(for chord: KeyChord) -> ShellCommand? {
        let key = chord.key.lowercased()
        if chord.command && chord.option && !chord.shift && !chord.control && key == "a" {
            return .toggleFloatingTerminal
        }
        guard chord.command, !chord.option, !chord.control else {
            return nil
        }
        if chord.shift {
            return key == "n" ? .createWorktree : nil
        }
        switch key {
        case "b":
            return .toggleSidebar
        case "l":
            return .toggleRightSidebar
        case "t":
            return .toggleTerminal
        case ",", "comma":
            return .openSettings
        case "n":
            return .createWorktree
        case "w":
            return .closeTab
        case "k":
            return .palette
        case "p":
            return .quickOpen
        default:
            return nil
        }
    }
}
