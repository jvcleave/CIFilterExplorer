import CoreImage
import Foundation
import os

/// Thread-safe store for CIFilter parameter values.
/// The UI writes parameters from the main thread; the compositor
/// reads a snapshot from AVFoundation's background queue.
final class FilterParameterStore: @unchecked Sendable {
    let filterName: String
    let needsFiniteExtent: Bool

    private var _params: [String: Any] = [:]
    private var _lock = os_unfair_lock()

    /// Creates a store pre-populated with the filter's current non-nil parameter values.
    init(filterName: String, filter: CIFilter) {
        self.filterName = filterName
        self.needsFiniteExtent = filter.requiresFiniteExtent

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
