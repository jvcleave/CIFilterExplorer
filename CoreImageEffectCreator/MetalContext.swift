//
//  MetalContext.swift
//  CoreImageEffectCreator
//
//  Created by jason van cleave on 3/29/25.
//


import CoreImage
import Metal

public final class MetalContext: @unchecked Sendable {


    nonisolated(unsafe)
    public static let device: MTLDevice = {
        guard let device = MTLCreateSystemDefaultDevice() else {
            fatalError("Failed to create Metal device.")
        }
        return device
    }()
    
    nonisolated(unsafe)
    public static let commandQueue: MTLCommandQueue = {
        guard let queue = device.makeCommandQueue() else {
            fatalError("Failed to create command queue.")
        }
        return queue
    }()
    
    nonisolated(unsafe)
    public static let defaultLibrary: MTLLibrary = {
        guard let library = device.makeDefaultLibrary() else {
            fatalError("Failed to create default library.")
        }
        return library
    }()
    
    nonisolated(unsafe)
    public static let context: CIContext = {
        let options: [CIContextOption: Any] = [
            .workingColorSpace: CGColorSpaceCreateDeviceRGB(),
            .outputColorSpace: CGColorSpaceCreateDeviceRGB(),
            .cacheIntermediates: false,
        ]
        return CIContext(mtlCommandQueue: commandQueue, options: options)
    }()
    
    private static let metalQueue = DispatchQueue(label: "MetalContext.renderQueue")
    
    public static func renderAsync(_ image: CIImage, to pixelBuffer: CVPixelBuffer) {
        metalQueue.async {
            context.render(image, to: pixelBuffer)
        }
    }
}
