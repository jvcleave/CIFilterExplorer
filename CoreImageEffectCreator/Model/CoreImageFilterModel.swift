import CoreImage

struct CoreImageFilterModel
{
    var allImageKeys = [String]()
    var filterDict = [String: [String]]()
    var sections = [String]()

    private static let selectedFilterCategories = [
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

    private static let exclusions: Set<String> = [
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

    private static let bannedKeys = [
        "inputBackgroundImage",
        "inputShadingImage",
        "inputPaletteImage",
        "inputMaskImage",
        "inputMask",
    ]

    /// Lightweight empty init — UI can display immediately.
    init() {}

    /// Loads all filter metadata on a background thread.
    static func load() async -> CoreImageFilterModel {
        await Task.detached(priority: .userInitiated) {
            var model = CoreImageFilterModel()
            var unhandledKeyCounts: [String: Int] = [:]

            for category in selectedFilterCategories {
                let filterNames = CIFilter.filterNames(inCategory: category)
                var supportedFilters = [String]()

                for filterName in filterNames {
                    guard isSupported(filterName),
                          !exclusions.contains(filterName),
                          let filter = CIFilter(name: filterName) else { continue }

                    supportedFilters.append(filterName)

                    _ = filter.hasEditableParams()
                    let imageKeys = filter.getImageInputKeys()
                    for imageKey in imageKeys where !model.allImageKeys.contains(imageKey) {
                        model.allImageKeys.append(imageKey)
                    }

                    let analyzer = CIFilterAnalyzer(filterName: filterName)
                    if analyzer.hasUnhandledInputs {
                        for key in analyzer.unhandledInputKeys {
                            unhandledKeyCounts[key, default: 0] += 1
                        }
                        Logger.debug("\(analyzer.filter.name): \(analyzer.attributes)")
                    }
                }

                if !supportedFilters.isEmpty {
                    model.filterDict[category] = supportedFilters
                    model.sections.append(category)
                }
            }

            let sortedUnhandled = unhandledKeyCounts.sorted { $0.value > $1.value }
            Logger.debug("Unhandled Input Keys by Frequency:")
            for (key, count) in sortedUnhandled {
                Logger.debug("  \(key): \(count)")
            }

            return model
        }.value
    }

    private static func isSupported(_ filterName: String) -> Bool {
        guard let filter = CIFilter(name: filterName) else { return false }
        if !filter.hasInputKey("inputImage") { return false }
        if bannedKeys.contains(where: { filter.hasInputKey($0) }) { return false }
        return true
    }

    func sectionTitle(_ section: Int) -> String {
        let filterSection = sections[section]
        return CIFilter.localizedName(forCategory: filterSection)
    }
}
