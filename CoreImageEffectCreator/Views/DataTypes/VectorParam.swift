import Foundation
import CoreImage
import SwiftUI

@Observable
class VectorParam: Identifiable
{
    @ObservationIgnored let id: String
    @ObservationIgnored let key: String
    @ObservationIgnored let label: String
    @ObservationIgnored let componentCount: Int
    @ObservationIgnored let description: String?
    @ObservationIgnored let isRectangle: Bool
    @ObservationIgnored let sliderMins: [CGFloat]
    @ObservationIgnored let sliderMaxs: [CGFloat]
    @ObservationIgnored let defaultValues: [CGFloat]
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
        isRectangle: Bool = false,
        update: @escaping (CIVector) -> Void
    )
    {
        self.key = key
        id = key
        label = attribute[kCIAttributeDisplayName] as? String ?? key
        componentCount = currentVector.count
        let vals = (0 ..< currentVector.count).map { currentVector.value(at: $0) }
        values = vals
        defaultValues = vals
        self.isRectangle = isRectangle
        self.update = update
        description = attribute[kCIAttributeDescription] as? String

        // Synthesize per-component slider ranges
        sliderMins = vals.map { v in
            let mag = abs(v)
            if mag < 0.001 { return -500 }
            return Swift.min(0, v - mag * 2)
        }
        sliderMaxs = vals.map { v in
            let mag = abs(v)
            if mag < 0.001 { return 500 }
            return v + mag * 2
        }
    }
}
