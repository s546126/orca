import Foundation
import OrcaLoomCore

public enum FrameKind: String, Codable, Equatable, Sendable {
    case hello
    case command
    case event
    case error
}

public struct DaemonFrame: Codable, Equatable, Sendable {
    public var v: Int
    public var kind: FrameKind
    public var id: String
    public var name: String
    public var args: [String: String]

    public init(v: Int = 1, kind: FrameKind, id: String, name: String, args: [String: String] = [:]) {
        self.v = v
        self.kind = kind
        self.id = id
        self.name = name
        self.args = args
    }

    public static func hello(id: String) -> DaemonFrame {
        DaemonFrame(kind: .hello, id: id, name: "orca-loom")
    }

    public static func command(id: String, channel: String, args: [String: String]) -> DaemonFrame {
        DaemonFrame(kind: .command, id: id, name: channel, args: args)
    }
}

public struct FrameCodecError: Error, Equatable, CustomStringConvertible, Sendable {
    public let description: String

    public init(_ description: String) {
        self.description = description
    }
}

public enum FrameCodec {
    public static func encode(_ frame: DaemonFrame) throws -> Data {
        if frame.v != 1 {
            throw FrameCodecError("frame version \(frame.v) is not 1")
        }
        var data = try JSONEncoder().encode(frame)
        data.append(0x0A)
        return data
    }

    public static func decodeLine(_ data: Data) throws -> DaemonFrame {
        let trimmed = data.trimmingNewline()
        if trimmed.isEmpty {
            throw FrameCodecError("empty frame")
        }
        let frame = try JSONDecoder().decode(DaemonFrame.self, from: trimmed)
        if frame.v != 1 {
            throw FrameCodecError("frame version \(frame.v) is not 1")
        }
        if frame.kind == .command && !IpcChannelCatalog.accepts(frame.name) {
            throw FrameCodecError("command \(frame.name) is not a desktop bridge channel")
        }
        return frame
    }
}

public enum IpcChannelCatalog {
    public static let forwardable: Set<String> = [
        "pty:write",
        "pty:resize",
        "worktrees:create",
        "nativeChat:send"
    ]

    public static func accepts(_ channel: String) -> Bool {
        forwardable.contains(channel)
    }
}

extension Data {
    fileprivate func trimmingNewline() -> Data {
        if last == 0x0A {
            return dropLast()
        }
        return self
    }
}
