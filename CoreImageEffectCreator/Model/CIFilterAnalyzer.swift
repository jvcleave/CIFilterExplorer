import CoreImage
import CoreImage.CIFilterBuiltins

struct CIFilterAnalyzer {
    let filter: CIFilter

    let displayName: String
    let imageInputKeys: [String]
    let sliderKeys: [String]
    let boolKeys: [String]
    let vectorKeys: [String]
    let scalarKeys: [String]
    let positionKeys: [String]
    let stringKeys: [String]
    let transformKeys: [String]
    let allInputKeys: Set<String>
    let handledInputKeys: Set<String>
    let unhandledInputKeys: [String]
    let hasImageInputs: Bool
    let hasUnhandledInputs: Bool
    let attributes: [String: Any]

    let ignoredKeys: Set<String> = ["inputImage"]
    let colorKeys: [String]
    let hasColorInputs: Bool
    let hasColorSpaceInput: Bool
    let colorSpaceKeys: [String]

    let availableMac: String
    let categories: Set<String>
    let isVideoCompatible: Bool
    let isHDR: Bool

    var id: String {
        filter.name
    }

    init(filterName: String) {
        self.filter = CIFilter(name: filterName)!
        self.attributes = filter.attributes
        allInputKeys = Set(filter.getRawInputKeys())

        displayName = CIFilter.localizedName(forFilterName: filter.name) ?? filter.name

        imageInputKeys = filter.getImageInputKeys()
        hasImageInputs = !imageInputKeys.isEmpty

        sliderKeys = filter.getSliderInputKeys() + filter.getAltSliderInputKeys()
        boolKeys = filter.getBoolInputKeys()
        vectorKeys = filter.getEffectFilterVectors().compactMap(\.key)
        scalarKeys = filter.getUnboundedScalarKeys()
        positionKeys = filter.getPositionVectorKeys()
        stringKeys = filter.getStringInputKeys()
        transformKeys = filter.getTransformKeys()

        colorKeys = filter.getColorInputKeys()
        hasColorInputs = !colorKeys.isEmpty

        colorSpaceKeys = allInputKeys.filter { $0 == "inputColorSpace" }
        hasColorSpaceInput = !colorSpaceKeys.isEmpty

        handledInputKeys = Set(
            sliderKeys + boolKeys + vectorKeys + imageInputKeys
            + colorKeys + colorSpaceKeys + scalarKeys + positionKeys
            + stringKeys + transformKeys
        )
        unhandledInputKeys = Array(allInputKeys.subtracting(handledInputKeys).subtracting(ignoredKeys)).sorted()

        hasUnhandledInputs = !unhandledInputKeys.isEmpty

        availableMac = attributes["CIAttributeFilterAvailable_Mac"] as? String ?? "unknown"
        let cats = attributes["CIAttributeFilterCategories"] as? [String] ?? []
        categories = Set(cats)
        isVideoCompatible = categories.contains("CICategoryVideo")
        isHDR = categories.contains("CICategoryHighDynamicRange")
    }
}
