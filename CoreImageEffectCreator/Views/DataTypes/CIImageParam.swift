import Foundation
import CoreImage
import SwiftUI

@Observable
class CIImageParam: Identifiable {
    @ObservationIgnored let id: String
    @ObservationIgnored let key: String
    @ObservationIgnored let label: String
    @ObservationIgnored let update: (CIImage) -> Void

    var image: CIImage {
        didSet {
            update(image)
        }
    }

    init(
        key: String,
        attribute: [String: Any],
        image: CIImage,
        update: @escaping (CIImage) -> Void
    ) {
        self.key = key
        self.id = key
        self.label = attribute[kCIAttributeDisplayName] as? String ?? key
        self.image = image
        self.update = update
    }
}
