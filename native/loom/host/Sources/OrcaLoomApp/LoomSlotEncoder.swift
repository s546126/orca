import LoomCore
import OrcaLoomCore

enum LoomSlotEncoder {
    static func encode(_ slot: LoomSlotValue) -> Value {
        switch slot {
        case let .bool(value):
            return .bool(value)
        case let .int(value):
            return .int(value)
        case let .string(value):
            return .string(value)
        case let .list(values):
            return .list(values.map(encode))
        case let .record(fields):
            var encoded: [String: Value] = [:]
            for (key, value) in fields {
                encoded[key] = encode(value)
            }
            return Value.record(encoded)
        }
    }

    static func state(from snapshot: DesktopSnapshot) -> [String: Value] {
        var state: [String: Value] = [:]
        for (name, slot) in LoomStateProjection.slots(from: snapshot) {
            state[name] = encode(slot)
        }
        return state
    }
}
