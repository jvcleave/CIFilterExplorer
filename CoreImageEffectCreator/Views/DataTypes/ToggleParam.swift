import Foundation
import CoreImage
import SwiftUI

@Observable
class ToggleParam: Identifiable
{
    @ObservationIgnored let id: String
    @ObservationIgnored let key: String
    @ObservationIgnored let label: String
    @ObservationIgnored let description: String?
    @ObservationIgnored let update: (Bool) -> Void

    var isOn: Bool
    {
        didSet
        {
            update(isOn)
        }
    }

    init(
        key: String,
        attribute: [String: Any],
        currentValue: Bool,
        update: @escaping (Bool) -> Void
    )
    {
        self.key = key
        id = key
        label = attribute[kCIAttributeDisplayName] as? String ?? key
        isOn = currentValue
        self.update = update
        description = attribute[kCIAttributeDescription] as? String
    }
}
