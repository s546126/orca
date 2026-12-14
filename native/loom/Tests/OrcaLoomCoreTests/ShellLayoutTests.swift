import XCTest
import OrcaLoomCore

final class ShellLayoutTests: XCTestCase {
    func testTrafficLightsSitInTheElectronTitlebar() {
        XCTAssertEqual(ChromeMetrics.trafficLightY, 12)
        XCTAssertEqual(ChromeMetrics.trafficLightX, 16)
        XCTAssertEqual(ChromeMetrics.trafficLightInset, 80)
        XCTAssertEqual(ChromeMetrics.titlebarHeight, 36)
        XCTAssertEqual(ChromeMetrics.shellCardRadius, 8)
        XCTAssertEqual(ChromeMetrics.chatContentMaxWidth, 736)
    }

    func testGoldenFramesMatchTheElectronShell() throws {
        let file = try JSONDecoder().decode(GoldenFile.self, from: FixturePaths.data("protocol/layout-golden.json"))
        for item in file.cases {
            XCTAssertEqual(ShellLayout.frames(item.input), item.frames, item.name)
        }
    }
}

private struct GoldenFile: Decodable {
    struct Case: Decodable {
        var name: String
        var input: ShellLayoutInput
        var frames: ShellFrames
    }

    var cases: [Case]
}
