//
//  CIImageExtensions.swift
//  CoreImageEffectCreator
//
//  Created by jason van cleave on 3/29/25.
//

import CoreImage


extension CIImage {
    /// Converts a CIImage into a Metal-compatible CVPixelBuffer
    func toPixelBuffer() -> CVPixelBuffer {
        let attributes: [CFString: Any] = [
            kCVPixelBufferPixelFormatTypeKey: kCVPixelFormatType_32BGRA,
            kCVPixelBufferMetalCompatibilityKey: true,
            kCVPixelBufferIOSurfacePropertiesKey: [:]
        ]
        
        var pixelBuffer: CVPixelBuffer?
        CVPixelBufferCreate(
            kCFAllocatorDefault,
            Int(self.extent.width),
            Int(self.extent.height),
            kCVPixelFormatType_32BGRA,
            attributes as CFDictionary,
            &pixelBuffer
        )
        
        guard let buffer = pixelBuffer else {
            fatalError("Failed to create Metal-compatible pixel buffer")
        }
        
        MetalContext.context.render(self, to: buffer)
        return buffer
    }
    
    func toCGImage() -> CGImage? {
        return MetalContext.context.createCGImage(self, from: self.extent)
    }
}
