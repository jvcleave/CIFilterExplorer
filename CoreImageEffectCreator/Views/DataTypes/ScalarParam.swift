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
    }
}
