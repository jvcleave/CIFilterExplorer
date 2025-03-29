import CoreImage





public class CoreImageFilterModel: ObservableObject
{
    public var allImageKeys = [String]()
    public var filterDict = [String: [String]]()
    public var sections = [String]()

    private let selectedFilterCategories = [
        kCICategoryDistortionEffect,
        kCICategoryGeometryAdjustment,
        kCICategoryCompositeOperation,
        kCICategoryHalftoneEffect,
        kCICategoryColorAdjustment,
        kCICategoryColorEffect,
        kCICategoryTransition,
        kCICategoryTileEffect,
        kCICategoryGenerator,
        kCICategoryReduction,
        kCICategoryGradient,
        kCICategoryStylize,
        kCICategorySharpen,
        kCICategoryBlur,
        kCICategoryVideo,
        kCICategoryStillImage,
        kCICategoryInterlaced,
        kCICategoryNonSquarePixels,
        kCICategoryHighDynamicRange,
        kCICategoryBuiltIn,
        kCICategoryFilterGenerator,
        "CICategoryApplePrivate",
    ]

    private let exclusions = [
        "CIQRCodeGenerator",
        "CIPDF417BarcodeGenerator",
        "CICode128BarcodeGenerator",
        "CIAztecCodeGenerator",
        "CIColorCubeWithColorSpace",
        "CIColorCube",
        "CIAffineTransform",
        "CIAffineClamp",
        "CIAffineTile",
        "CICrop",
    ]

    private let bannedKeys = [
        "inputBackgroundImage",
        "inputShadingImage",
        "inputPaletteImage",
        "inputMaskImage",
        "inputMask",
    ]

    public init()
    {
        for category in selectedFilterCategories
        {
            let filterNames = CIFilter.filterNames(inCategory: category)
            var supportedFilters = [String]()

            for filterName in filterNames
            {
                guard isSupported(filterName),
                      !exclusions.contains(filterName),
                      let filter = CIFilter(name: filterName) else { continue }

                supportedFilters.append(filterName)

                _ = filter.hasEditableParams()
                let imageKeys = filter.getImageInputKeys()
                for imageKey in imageKeys where !allImageKeys.contains(imageKey)
                {
                    allImageKeys.append(imageKey)
                }
            }

            if !supportedFilters.isEmpty
            {
                filterDict[category] = supportedFilters
                sections.append(category)
            }
        }
        print("allImageKeys \(allImageKeys)")
        printInputTypes(allImageKeys);

    }

    
    func printInputTypes(_ inputKeys: [String]) {
        for category in selectedFilterCategories {
            let filterNames = CIFilter.filterNames(inCategory: category)
            for filterName in filterNames {
                guard let filter = CIFilter(name: filterName) else { continue }
                
                for key in inputKeys {
                    guard let attr = filter.attributes[key] as? [String: Any],
                          let type = attr[kCIAttributeClass] as? String else {
                        continue
                    }
                    
                    print("🔹 \(filterName): \(key) → \(type)")
                }
            }
        }
    }
    
    public func isSupported(_ filterName: String) -> Bool
    {
        guard let filter = CIFilter(name: filterName) else { return false }
        if !filter.hasInputKey("inputImage") { return false }
        if bannedKeys.contains(where: { filter.hasInputKey($0) }) { return false }
        return true
    }

    public func numberOfRowsInSection(_ section: Int) -> Int
    {
        return filterDict[sections[section]]?.count ?? 0
    }

    public func getSectionTitle(_ section: Int) -> String
    {
        let filterSection = sections[section]
        return CIFilter.localizedName(forCategory: filterSection)
    }
}
