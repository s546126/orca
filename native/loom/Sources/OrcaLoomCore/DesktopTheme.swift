public struct DesktopTheme: Equatable, Sendable {
    public var isDark: Bool
    public var colors: [String: UInt32]

    public static func orca(dark: Bool) -> DesktopTheme {
        DesktopTheme(isDark: dark, colors: dark ? darkColors : lightColors)
    }

    public func hex(_ token: String) -> UInt32? {
        colors[token]
    }
}

private let lightColors: [String: UInt32] = [
    "text": 0x0A0A0A,
    "secondary": 0x696969,
    "muted": 0x696969,
    "accent": 0x171717,
    "accentText": 0xFAFAFA,
    "background": 0xFFFFFF,
    "groupedBackground": 0xF5F5F5,
    "surface": 0xEAEAEA,
    "card": 0xFFFFFF,
    "separator": 0xE5E5E5,
    "green": 0x16A34A,
    "orange": 0xF97316,
    "blue": 0x3B82F6,
    "yellow": 0xD4A300,
    "red": 0xEF4444,
    "white": 0xFFFFFF,
    "black": 0x000000,
    "clear": 0x000000,
    "overlay": 0x000000,
    "track": 0xE5E5E5
]

private let darkColors: [String: UInt32] = [
    "text": 0xF0F0F0,
    "secondary": 0xACACAC,
    "muted": 0xACACAC,
    "accent": 0xE5E5E5,
    "accentText": 0x171717,
    "background": 0x0A0A0A,
    "groupedBackground": 0x2A2A2A,
    "surface": 0x353535,
    "card": 0x171717,
    "separator": 0x3C3C3C,
    "green": 0x16A34A,
    "orange": 0xF97316,
    "blue": 0x3B82F6,
    "yellow": 0xD4A300,
    "red": 0xEF4444,
    "white": 0xFFFFFF,
    "black": 0x000000,
    "clear": 0x000000,
    "overlay": 0x000000,
    "track": 0x3A3A3C
]
