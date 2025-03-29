import CoreImage

public struct FilterVector {
    public var key: String!
    public var name: String!
    public var vector: CIVector!
    public var filter: CIFilter!
}

extension CIImage {
    /// Converts a CIImage into a Metal-compatible CVPixelBuffer
    func toPixelBuffer() -> CVPixelBuffer {
        let attributes: [CFString: Any] = [
            kCVPixelBufferPixelFormatTypeKey: kCVPixelFormatType_32BGRA,
            kCVPixelBufferMetalCompatibilityKey: true,
            kCVPixelBufferIOSurfacePropertiesKey: [:]
        ]
        
        var pixelBuffer: CVPixelBuffer?
        CVPixelBufferCreate(
            kCFAllocatorDefault,
            Int(self.extent.width),
            Int(self.extent.height),
            kCVPixelFormatType_32BGRA,
            attributes as CFDictionary,
            &pixelBuffer
        )
        
        guard let buffer = pixelBuffer else {
            fatalError("Failed to create Metal-compatible pixel buffer")
        }
        
        MetalContext.context.render(self, to: buffer)
        return buffer
    }
    
    func toCGImage() -> CGImage? {
        return MetalContext.context.createCGImage(self, from: self.extent)
    }
}
extension CIFilter
{
    public func printInfo()
    {
        print("\n=== \(self.name) ===")
        
        let attributeDict = self.getAttributesDict()
        for (key, value) in attributeDict
        {
            print("\n🔹 Attribute Key: \(key)")
            if let dict = value as? [String: Any]
            {
                for (subKey, subValue) in dict
                {
                    print("   • \(subKey): \(subValue)")
                }
            }
            else
            {
                print("   • Value: \(value)")
            }
        }
        
        print("\nEditable Parameters:")
        for key in self.getSliderInputKeys()
        {
            let value = self.value(forKey: key) ?? "nil"
            print("  Slider - \(key): \(value)")
        }
        for key in self.getBoolInputKeys()
        {
            let value = self.value(forKey: key) ?? "nil"
            print("  Toggle - \(key): \(value)")
        }
        for vector in self.getFilterVectors()
        {
            print("  Vector - \(vector.name): \(vector.vector)")
        }
        for key in self.getColorInputKeys()
        {
            let value = self.value(forKey: key) ?? "nil"
            print("  Color - \(key): \(value)")
        }
        
        print("=== End Filter Info ===\n")
    }
    public func getAttributesDict() -> [String: Any] {
        return attributes
    }
    public func getRawInputKeys() -> [String]
    {
        return attributes.compactMap
        { key, value in
            if key.contains("input"), key != "inputImage", value is [String: Any]
            {
                return key
            }
            return nil
        }
    }

    public func hasInputKey(_ keyToFind: String) -> Bool
    {
        return inputKeys.contains(keyToFind)
    }

    public func getFilterVectors() -> [FilterVector] {
        var result: [FilterVector] = []
        
        for inputKey in getRawInputKeys() {
            if let attribute = attributes[inputKey] as? [String : AnyObject],
               let defaultVector = attribute[kCIAttributeDefault] as? CIVector {
                
                let displayName = attribute[kCIAttributeDisplayName] as? String ?? inputKey
                
                var filterVector = FilterVector()
                filterVector.key = inputKey         // store the actual filter key
                filterVector.name = displayName     // display name
                filterVector.vector = defaultVector
                filterVector.filter = self
                
                result.append(filterVector)
            }
        }
        
        return result
    }


    public func getBoolInputKeys() -> [String]
    {
        getRawInputKeys().filter
        { key in
            let entry = attributes[key] as? [String: Any]
            let type = entry?[kCIAttributeType] as? String
            return type == kCIAttributeTypeBoolean
        }
    }

    public func getSliderInputKeys() -> [String] {
        getRawInputKeys().filter { key in
            guard let attribute = attributes[key] as? [String: Any] else { return false }
            
            return attribute.keys.contains { $0.localizedCaseInsensitiveContains("slider") }
        }
    }




    public func getAltSliderInputKeys() -> [String]
    {
        getRawInputKeys().compactMap
        { key in
            guard
                let entry = attributes[key] as? [String: Any],
                entry[kCIAttributeSliderMax] == nil,
                let min = entry[kCIAttributeMin],
                let max = entry[kCIAttributeMax],
                let type = entry[kCIAttributeType] as? String,
                type != kCIAttributeTypeBoolean,
                (max as? String) != "inf"
            else
            {
                return nil
            }
            return key
        }
    }

    public func getImageInputKeys() -> [String]
    {
        getRawInputKeys().filter
        { key in
            let entry = attributes[key] as? [String: Any]
            let classType = entry?[kCIAttributeClass] as? String
            return classType == "CIImage"
        }
    }

    public func getColorInputKeys() -> [String]
    {
        getRawInputKeys().filter
        { key in
            let entry = attributes[key] as? [String: Any]
            let classType = entry?[kCIAttributeClass] as? String
            return classType == "CIColor"
        }
    }

    public func hasInputCenter() -> Bool
    {
        hasInputKey("inputCenter")
    }

    public func hasEditableParams() -> Bool
    {
        return !(
            getSliderInputKeys().isEmpty &&
                getAltSliderInputKeys().isEmpty &&
                getBoolInputKeys().isEmpty &&
                getColorInputKeys().isEmpty &&
                getImageInputKeys().isEmpty
        )
    }

    public func getInputAttributes() -> [String: Any]?
    {
        for key in getRawInputKeys()
        {
            if let inputAttributes = attributes[key] as? [String: Any]
            {
                return inputAttributes
            }
        }
        return nil
    }
    
}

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
