import Foundation
import CoreImage
import SwiftUI

@Observable
class TransformParam: Identifiable
{
    @ObservationIgnored let id: String
    @ObservationIgnored let key: String
    @ObservationIgnored let label: String
    @ObservationIgnored let description: String?
    @ObservationIgnored let update: (NSAffineTransform) -> Void
    @ObservationIgnored var scaleXSliderMin: CGFloat = -4
    @ObservationIgnored var scaleXSliderMax: CGFloat = 4
    @ObservationIgnored var scaleYSliderMin: CGFloat = -4
    @ObservationIgnored var scaleYSliderMax: CGFloat = 4
    @ObservationIgnored var rotationSliderMin: CGFloat = -(CGFloat.pi * 2)
    @ObservationIgnored var rotationSliderMax: CGFloat = CGFloat.pi * 2
    @ObservationIgnored var translateXSliderMin: CGFloat = -500
    @ObservationIgnored var translateXSliderMax: CGFloat = 500
    @ObservationIgnored var translateYSliderMin: CGFloat = -500
    @ObservationIgnored var translateYSliderMax: CGFloat = 500

    var scaleX: CGFloat = 1.0 { didSet { applyTransform() } }
    var scaleY: CGFloat = 1.0 { didSet { applyTransform() } }
    var rotation: CGFloat = 0.0 { didSet { applyTransform() } }
    var translateX: CGFloat = 0.0 { didSet { applyTransform() } }
    var translateY: CGFloat = 0.0 { didSet { applyTransform() } }

    init(
        key: String,
        attribute: [String: Any],
        currentTransform: NSAffineTransform?,
        update: @escaping (NSAffineTransform) -> Void
    )
    {
        self.key = key
        id = key
        label = attribute[kCIAttributeDisplayName] as? String ?? key
        self.update = update
        description = attribute[kCIAttributeDescription] as? String

        if let transform = currentTransform
        {
            let s = transform.transformStruct
            scaleX = CGFloat(s.m11)
            scaleY = CGFloat(s.m22)
            translateX = CGFloat(s.tX)
            translateY = CGFloat(s.tY)
            rotation = CGFloat(atan2(Double(s.m12), Double(s.m11)))
        }

        let scaleXMagnitude = abs(scaleX)
        if scaleXMagnitude < 0.001
        {
            scaleXSliderMin = -4
            scaleXSliderMax = 4
        }
        else
        {
            scaleXSliderMin = Swift.min(-4, scaleX - scaleXMagnitude * 2)
            scaleXSliderMax = Swift.max(4, scaleX + scaleXMagnitude * 2)
        }

        let scaleYMagnitude = abs(scaleY)
        if scaleYMagnitude < 0.001
        {
            scaleYSliderMin = -4
            scaleYSliderMax = 4
        }
        else
        {
            scaleYSliderMin = Swift.min(-4, scaleY - scaleYMagnitude * 2)
            scaleYSliderMax = Swift.max(4, scaleY + scaleYMagnitude * 2)
        }

        let rotationMagnitude = abs(rotation)
        let rotationBound = CGFloat.pi * 2
        if rotationMagnitude < 0.001
        {
            rotationSliderMin = -rotationBound
            rotationSliderMax = rotationBound
        }
        else
        {
            rotationSliderMin = Swift.min(-rotationBound, rotation - rotationMagnitude * 2)
            rotationSliderMax = Swift.max(rotationBound, rotation + rotationMagnitude * 2)
        }

        let translateXMagnitude = abs(translateX)
        if translateXMagnitude < 0.001
        {
            translateXSliderMin = -500
            translateXSliderMax = 500
        }
        else
        {
            translateXSliderMin = Swift.min(-500, translateX - translateXMagnitude * 2)
            translateXSliderMax = Swift.max(500, translateX + translateXMagnitude * 2)
        }

        let translateYMagnitude = abs(translateY)
        if translateYMagnitude < 0.001
        {
            translateYSliderMin = -500
            translateYSliderMax = 500
        }
        else
        {
            translateYSliderMin = Swift.min(-500, translateY - translateYMagnitude * 2)
            translateYSliderMax = Swift.max(500, translateY + translateYMagnitude * 2)
        }
    }

    private func applyTransform()
    {
        let transform = NSAffineTransform()
        transform.translateX(by: translateX, yBy: translateY)
        transform.rotate(byRadians: rotation)
        transform.scaleX(by: scaleX, yBy: scaleY)
        update(transform)
    }
}
