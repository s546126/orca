import XCTest
import OrcaLoomBridge

final class FrameCodecTests: XCTestCase {
    func testCommandRoundTripKeepsThePtyChannel() throws {
        let frame = DaemonFrame.command(
            id: "loom-1",
            channel: "pty:write",
            args: ["data": "pwd\n", "worktreeId": "wt-loom"]
        )
        let decoded = try FrameCodec.decodeLine(FrameCodec.encode(frame))
        XCTAssertEqual(decoded, frame)
        XCTAssertTrue(IpcChannelCatalog.accepts("worktrees:create"))
        XCTAssertTrue(IpcChannelCatalog.accepts("nativeChat:send"))
        XCTAssertFalse(IpcChannelCatalog.accepts("ui:openInMainWindow"))
    }

    func testRejectsAChannelTheDesktopBridgeDoesNotOwn() throws {
        let frame = DaemonFrame.command(id: "loom-2", channel: "ui:openInMainWindow", args: [:])
        XCTAssertThrowsError(try FrameCodec.decodeLine(FrameCodec.encode(frame)))
    }

    func testHelloIsNotACommand() throws {
        let frame = DaemonFrame.hello(id: "loom-hello")
        let decoded = try FrameCodec.decodeLine(FrameCodec.encode(frame))
        XCTAssertEqual(decoded.kind, .hello)
        XCTAssertEqual(decoded.name, "orca-loom")
    }
}
