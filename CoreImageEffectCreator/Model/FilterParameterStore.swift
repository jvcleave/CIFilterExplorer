import CoreImage
import Foundation
import os

/// Thread-safe store for CIFilter parameter values.
/// The UI writes parameters from the main thread; the compositor
/// reads a snapshot from AVFoundation's background queue.
final class FilterParameterStore: @unchecked Sendable {
    let filterName: String
    let needsFiniteExtent: Bool
    let timeKeys: [String]

    /// When true and timeKeys is non-empty, the compositor auto-cycles
    /// time parameters using a sawtooth wave derived from compositionTime.
    var autoCycleTime: Bool {
        get {
            os_unfair_lock_lock(&_lock)
            defer { os_unfair_lock_unlock(&_lock) }
            return _autoCycleTime
        }
        set {
            os_unfair_lock_lock(&_lock)
            _autoCycleTime = newValue
            os_unfair_lock_unlock(&_lock)
        }
    }

    /// Duration in seconds for one full 0→1 cycle of time parameters.
    var cycleDuration: Double {
        get {
            os_unfair_lock_lock(&_lock)
            defer { os_unfair_lock_unlock(&_lock) }
            return _cycleDuration
        }
        set {
            os_unfair_lock_lock(&_lock)
            _cycleDuration = max(0.5, newValue)
            os_unfair_lock_unlock(&_lock)
        }
    }

    private var _params: [String: Any] = [:]
    private var _autoCycleTime: Bool = true
    private var _cycleDuration: Double = 3.0
    private var _lock = os_unfair_lock()

    /// Creates a store pre-populated with the filter's current non-nil parameter values.
    init(filterName: String, filter: CIFilter) {
        self.filterName = filterName
        self.needsFiniteExtent = filter.requiresFiniteExtent
        self.timeKeys = filter.getTimeInputKeys()

        for key in filter.inputKeys where key != kCIInputImageKey {
            if let value = filter.value(forKey: key) {
                _params[key] = value
            }
        }
    }

    /// Sets a parameter value. Called from the main thread by UI controls.
    func set(_ value: Any, forKey key: String) {
        os_unfair_lock_lock(&_lock)
        _params[key] = value
        os_unfair_lock_unlock(&_lock)
    }

    /// Returns an atomic copy of all parameters. Called from the compositor queue.
    func snapshot() -> [String: Any] {
        os_unfair_lock_lock(&_lock)
        let copy = _params
        os_unfair_lock_unlock(&_lock)
        return copy
    }
}
