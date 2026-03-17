import Foundation

enum LogLevel: Int, Comparable {
    case debug = 0
    case info = 1
    case warning = 2
    case error = 3
    case none = 4

    static func < (lhs: LogLevel, rhs: LogLevel) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

enum Logger {
    nonisolated(unsafe) static var level: LogLevel = .debug
    nonisolated(unsafe) static var isEnabled: Bool = true

    static func debug(_ message: @autoclosure () -> String) {
        log(message(), at: .debug)
    }

    static func info(_ message: @autoclosure () -> String) {
        log(message(), at: .info)
    }

    static func warning(_ message: @autoclosure () -> String) {
        log(message(), at: .warning)
    }

    static func error(_ message: @autoclosure () -> String) {
        log(message(), at: .error)
    }

    private static func log(_ message: @autoclosure () -> String, at messageLevel: LogLevel) {
        guard isEnabled, messageLevel >= level else { return }
        print(message())
    }
}
