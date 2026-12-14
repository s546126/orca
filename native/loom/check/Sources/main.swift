import Foundation
import LoomCompiler

let path = CommandLine.arguments.dropFirst().first ?? "../Documents/shell.loom"
do {
    let source = try String(contentsOfFile: path, encoding: .utf8)
    var warnings: [String] = []
    _ = try LoomCompiler.compile(source, trust: .app, warnings: { warning in
        warnings.append(String(describing: warning))
    })
    if !warnings.isEmpty {
        for warning in warnings {
            FileHandle.standardError.write(Data("\(path): \(warning)\n".utf8))
        }
        exit(1)
    }
    print("compiled \(path)")
} catch {
    FileHandle.standardError.write(Data("\(path): \(error)\n".utf8))
    exit(1)
}
