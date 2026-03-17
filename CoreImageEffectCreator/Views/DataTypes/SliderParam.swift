import Foundation
import CoreImage
import SwiftUI

@Observable
class SliderParam: Identifiable
{
    @ObservationIgnored let id: String
    @ObservationIgnored let key: String
    @ObservationIgnored let min: Float
    @ObservationIgnored let max: Float
    @ObservationIgnored let defaultValue: Float
    @ObservationIgnored let label: String
    @ObservationIgnored let description: String?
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

        self.min = (attribute[kCIAttributeSliderMin] as? NSNumber)?.floatValue
            ?? (attribute[kCIAttributeMin] as? NSNumber)?.floatValue
            ?? 0

        self.max = (attribute[kCIAttributeSliderMax] as? NSNumber)?.floatValue
            ?? (attribute[kCIAttributeMax] as? NSNumber)?.floatValue
            ?? 1

        defaultValue = (attribute[kCIAttributeDefault] as? NSNumber)?.floatValue ?? 0
        label = attribute[kCIAttributeDisplayName] as? String ?? key
        value = currentValue
        self.update = update
        description = attribute[kCIAttributeDescription] as? String
    }
}
