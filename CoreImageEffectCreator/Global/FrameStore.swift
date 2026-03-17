import CoreImage
import Foundation
import AVFoundation
import CoreImage.CIFilterBuiltins
import os

final class FrameStore: @unchecked Sendable {
    static let shared = FrameStore()

    private var _lastFrame: CIImage
    private var _lock = os_unfair_lock()

    private init() {
        let defaultSize = CGSize(width: 1280, height: 720)
        let checker = FrameStore.createCheckerboardCGImage(
            size: defaultSize,
            color1: .black,
            color2: .white,
            squareSize: 10
        )
        _lastFrame = CIImage(cgImage: checker!)
    }

    var lastFrame: CIImage {
        get {
            os_unfair_lock_lock(&_lock)
            defer { os_unfair_lock_unlock(&_lock) }
            return _lastFrame
        }
        set {
            os_unfair_lock_lock(&_lock)
            defer { os_unfair_lock_unlock(&_lock) }
            _lastFrame = newValue
        }
    }

    /// Converts the last frame to a Metal-compatible pixel buffer
    func lastFrameAsPixelBuffer() -> CVPixelBuffer {
        os_unfair_lock_lock(&_lock)
        let frame = _lastFrame
        os_unfair_lock_unlock(&_lock)
        return frame.toPixelBuffer()
    }

    /// Resets the last frame to a default checkerboard pattern
    func resetToCheckerboard(
        size: CGSize = CGSize(width: 1280, height: 720),
        color1: CIColor = .black,
        color2: CIColor = .white,
        squareSize: Float = 10
    ) {
        if let cgImage = FrameStore.createCheckerboardCGImage(
            size: size,
            color1: color1,
            color2: color2,
            squareSize: squareSize
        ) {
            os_unfair_lock_lock(&_lock)
            _lastFrame = CIImage(cgImage: cgImage)
            os_unfair_lock_unlock(&_lock)
        }
    }

    /// Utility method to generate a checkerboard CGImage
    static func createCheckerboardCGImage(
        size: CGSize,
        color1: CIColor,
        color2: CIColor,
        squareSize: Float
    ) -> CGImage? {
        let context = MetalContext.context
        let filter = CIFilter.checkerboardGenerator()
        filter.color0 = color1
        filter.color1 = color2
        filter.width = squareSize
        filter.center = CGPoint(x: size.width / 2, y: size.height / 2)

        guard let ciImage = filter.outputImage else {
            Logger.error("Failed to generate checkerboard image")
            return nil
        }

        return context.createCGImage(ciImage, from: CGRect(origin: .zero, size: size))
    }
}
