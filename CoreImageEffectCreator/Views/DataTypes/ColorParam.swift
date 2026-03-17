import Foundation
import CoreImage
import SwiftUI

@Observable
class ColorParam: Identifiable {
    @ObservationIgnored let id: String
    @ObservationIgnored let key: String
    @ObservationIgnored let label: String
    @ObservationIgnored let update: (CIColor) -> Void

    var color: Color {
        didSet {
            let nsColor = NSColor(color)
            let ciColor = CIColor(color: nsColor)!
            update(ciColor)
        }
    }

    init(
        key: String,
        attribute: [String: Any],
        currentColor: CIColor,
        update: @escaping (CIColor) -> Void
    ) {
        self.key = key
        self.id = key
        self.label = attribute[kCIAttributeDisplayName] as? String ?? key
        let nsColor = NSColor(ciColor: currentColor)
        self.color = Color(nsColor)
        self.update = update
    }
}
