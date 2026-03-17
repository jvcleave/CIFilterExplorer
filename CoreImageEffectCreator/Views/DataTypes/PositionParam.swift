import Foundation
import CoreImage
import SwiftUI

@Observable
class PositionParam: Identifiable
{
    @ObservationIgnored let id: String
    @ObservationIgnored let key: String
    @ObservationIgnored let label: String
    @ObservationIgnored let componentCount: Int
    @ObservationIgnored let description: String?
    @ObservationIgnored let update: (CIVector) -> Void

    var values: [CGFloat]
    {
        didSet
        {
            update(CIVector(values: values, count: values.count))
        }
    }

    init(
        key: String,
        attribute: [String: Any],
        currentVector: CIVector,
        update: @escaping (CIVector) -> Void
    )
    {
        self.key = key
        id = key
        label = attribute[kCIAttributeDisplayName] as? String ?? key
        componentCount = currentVector.count
        values = (0 ..< currentVector.count).map { currentVector.value(at: $0) }
        self.update = update
        description = attribute[kCIAttributeDescription] as? String
    }
}
