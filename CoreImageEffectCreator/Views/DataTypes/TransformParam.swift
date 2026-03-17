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
