import Foundation
import Network
import OrcaLoomBridge

final class DaemonClient {
    private let connection: NWConnection
    private var outbound: [Data] = []
    private var inbound = Data()
    private var ready = false
    var onFrame: ((DaemonFrame) -> Void)?
    var onFailure: ((String) -> Void)?

    init(path: String) {
        connection = NWConnection(to: .unix(path: path), using: .tcp)
    }

    func start() {
        connection.stateUpdateHandler = { [weak self] state in
            guard let self else {
                return
            }
            switch state {
            case .ready:
                self.ready = true
                self.flush()
                self.receive()
            case let .failed(error):
                self.onFailure?(error.localizedDescription)
            case .cancelled:
                self.ready = false
            default:
                break
            }
        }
        connection.start(queue: .main)
    }

    func send(_ frame: DaemonFrame) {
        do {
            let data = try FrameCodec.encode(frame)
            if ready {
                write(data)
            } else {
                outbound.append(data)
            }
        } catch {
            onFailure?(error.localizedDescription)
        }
    }

    private func flush() {
        let pending = outbound
        outbound = []
        for data in pending {
            write(data)
        }
    }

    private func write(_ data: Data) {
        connection.send(content: data, completion: .contentProcessed { [weak self] error in
            if let error {
                self?.onFailure?(error.localizedDescription)
            }
        })
    }

    private func receive() {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 65_536) { [weak self] data, _, isComplete, error in
            guard let self else {
                return
            }
            if let data {
                self.inbound.append(data)
                self.drainLines()
            }
            if let error {
                self.onFailure?(error.localizedDescription)
                return
            }
            if !isComplete {
                self.receive()
            }
        }
    }

    private func drainLines() {
        while let newline = inbound.firstIndex(of: 0x0A) {
            let line = inbound.prefix(through: newline)
            inbound.removeSubrange(...newline)
            do {
                onFrame?(try FrameCodec.decodeLine(Data(line)))
            } catch {
                onFailure?(error.localizedDescription)
            }
        }
    }
}
