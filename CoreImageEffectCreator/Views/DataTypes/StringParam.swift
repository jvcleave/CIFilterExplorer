import Foundation
import CoreImage
import SwiftUI

@Observable
class StringParam: Identifiable
{
    @ObservationIgnored let id: String
    @ObservationIgnored let key: String
    @ObservationIgnored let label: String
    @ObservationIgnored let description: String?
    @ObservationIgnored let update: (String) -> Void

    var value: String
    {
        didSet
        {
            update(value)
        }
    }

    init(
        key: String,
        attribute: [String: Any],
        currentValue: String,
        update: @escaping (String) -> Void
    )
    {
        self.key = key
        id = key
        label = attribute[kCIAttributeDisplayName] as? String ?? key
        value = currentValue
        self.update = update
        description = attribute[kCIAttributeDescription] as? String
    }
}
