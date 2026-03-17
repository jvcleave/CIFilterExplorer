import Foundation
import CoreImage
import SwiftUI

@Observable
class ScalarParam: Identifiable
{
    @ObservationIgnored let id: String
    @ObservationIgnored let key: String
    @ObservationIgnored let label: String
    @ObservationIgnored let description: String?
    @ObservationIgnored let defaultValue: Float
    @ObservationIgnored let sliderMin: Float
    @ObservationIgnored let sliderMax: Float
    @ObservationIgnored let update: (Float) -> Void

    var value: Float
    {
        didSet
        {
            update(value)
        }
    }

    init(
        key: String,
        attribute: [String: Any],
        currentValue: Float,
        update: @escaping (Float) -> Void
    )
    {
        self.key = key
        id = key
        label = attribute[kCIAttributeDisplayName] as? String ?? key
        defaultValue = (attribute[kCIAttributeDefault] as? NSNumber)?.floatValue ?? 0
        value = currentValue
        self.update = update
        description = attribute[kCIAttributeDescription] as? String

        // Synthesize slider range from any partial bounds or the default value
        let attrMin = (attribute[kCIAttributeMin] as? NSNumber)?.floatValue
        let attrMax = (attribute[kCIAttributeMax] as? NSNumber)?.floatValue

        let def = defaultValue
        if let lo = attrMin, let hi = attrMax {
            sliderMin = lo
            sliderMax = hi
        } else if let lo = attrMin {
            sliderMin = lo
            sliderMax = Swift.max(abs(def) * 3, lo + 10)
        } else if let hi = attrMax {
            sliderMin = Swift.min(-abs(def) * 3, hi - 10)
            sliderMax = hi
        } else {
            // No bounds at all — derive from default value
            let magnitude = abs(def)
            if magnitude < 0.001 {
                sliderMin = -10
                sliderMax = 10
            } else {
                sliderMin = Swift.min(0, def - magnitude * 2)
                sliderMax = def + magnitude * 2
            }
        }
    }
}
