import Foundation
import CoreImage
import SwiftUI

@Observable
class ColorSpaceParam: Identifiable {
    @ObservationIgnored let id: String
    @ObservationIgnored let key: String
    @ObservationIgnored let label: String
    @ObservationIgnored let update: (CGColorSpace) -> Void

    var selectedName: String {
        didSet {
            if let space = ColorSpaceParam.colorSpaces[selectedName] {
                update(space)
            }
        }
    }

    static let colorSpaces: [String: CGColorSpace] = [
        "sRGB": CGColorSpace(name: CGColorSpace.sRGB)!,
        "Display P3": CGColorSpace(name: CGColorSpace.displayP3)!,
        "Adobe RGB (1998)": CGColorSpace(name: CGColorSpace.adobeRGB1998)!,
        "Linear sRGB": CGColorSpace(name: CGColorSpace.linearSRGB)!
    ]

    init(
        key: String,
        attribute: [String: Any],
        currentSpace: CGColorSpace?,
        update: @escaping (CGColorSpace) -> Void
    ) {
        self.id = key
        self.key = key
        self.label = attribute[kCIAttributeDisplayName] as? String ?? key
        let currentName = ColorSpaceParam.colorSpaces.first(where: { $0.value == currentSpace })?.key ?? "sRGB"
        self.selectedName = currentName
        self.update = update
    }
}
