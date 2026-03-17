//
//  File.swift
//  CoreImageEffectCreator
//
//  Created by jason van cleave on 3/29/25.
//

import CoreImage


extension CIFilter
{
    public func printInfo()
    {
        Logger.debug("\n=== \(self.name) ===")

        let attributeDict = self.getAttributesDict()
        for (key, value) in attributeDict
        {
            Logger.debug("\nAttribute Key: \(key)")
            if let dict = value as? [String: Any]
            {
                for (subKey, subValue) in dict
                {
                    Logger.debug("   \(subKey): \(subValue)")
                }
            }
            else
            {
                Logger.debug("   Value: \(value)")
            }
        }

        Logger.debug("\nEditable Parameters:")
        for key in self.getSliderInputKeys()
        {
            let value = self.value(forKey: key) ?? "nil"
            Logger.debug("  Slider - \(key): \(value)")
        }
        for key in self.getBoolInputKeys()
        {
            let value = self.value(forKey: key) ?? "nil"
            Logger.debug("  Toggle - \(key): \(value)")
        }
        for vector in self.getEffectFilterVectors()
        {
            Logger.debug("  Vector - \(vector.name): \(vector.vector)")
        }
        for key in self.getColorInputKeys()
        {
            let value = self.value(forKey: key) ?? "nil"
            Logger.debug("  Color - \(key): \(value)")
        }

        Logger.debug("=== End Filter Info ===\n")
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

    public func getEffectFilterVectors() -> [CIFilterVector] {
        var result: [CIFilterVector] = []
        
        for inputKey in getRawInputKeys() {
            if let attribute = attributes[inputKey] as? [String : AnyObject],
               let defaultVector = attribute[kCIAttributeDefault] as? CIVector {
                
                let displayName = attribute[kCIAttributeDisplayName] as? String ?? inputKey
                
                let filterVector = CIFilterVector(
                    key: inputKey,
                    name: displayName,
                    vector: defaultVector,
                    filter: self
                )
                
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

    public func getTimeInputKeys() -> [String]
    {
        getRawInputKeys().filter
        { key in
            guard let entry = attributes[key] as? [String: Any] else { return false }
            let attrType = entry[kCIAttributeType] as? String
            return attrType == kCIAttributeTypeTime
        }
    }

    public func getUnboundedScalarKeys() -> [String]
    {
        getRawInputKeys().filter
        { key in
            guard let entry = attributes[key] as? [String: Any] else { return false }
            let classType = entry[kCIAttributeClass] as? String
            let attrType = entry[kCIAttributeType] as? String
            let hasSlider = entry.keys.contains(where: { $0.localizedCaseInsensitiveContains("slider") })
            let hasMinMax = entry[kCIAttributeMin] != nil && entry[kCIAttributeMax] != nil

            return classType == "NSNumber"
                && attrType != kCIAttributeTypeBoolean
                && !hasSlider
                && !hasMinMax
        }
    }

    public func getPositionVectorKeys() -> [String]
    {
        getRawInputKeys().filter
        { key in
            guard let entry = attributes[key] as? [String: Any] else { return false }
            let classType = entry[kCIAttributeClass] as? String
            let attrType = entry[kCIAttributeType] as? String

            return classType == "CIVector"
                && (attrType == kCIAttributeTypePosition
                    || attrType == kCIAttributeTypeRectangle
                    || attrType == "CIAttributeTypePosition3")
                && !(entry[kCIAttributeDefault] is CIVector)
        }
    }

    public func getStringInputKeys() -> [String]
    {
        getRawInputKeys().filter
        { key in
            let entry = attributes[key] as? [String: Any]
            let classType = entry?[kCIAttributeClass] as? String
            return classType == "NSString"
        }
    }

    public func getTransformKeys() -> [String]
    {
        getRawInputKeys().filter
        { key in
            let entry = attributes[key] as? [String: Any]
            let classType = entry?[kCIAttributeClass] as? String
            return classType == "NSAffineTransform"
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
    
    var localizedDisplayName: String {
        return CIFilter.localizedName(forFilterName: self.name) ?? self.name
    }
    
    var hasImageInputs: Bool {
        return !getImageInputKeys().isEmpty
    }
    
    var handledInputKeys: Set<String> {
        let sliderKeys = getSliderInputKeys()
        let boolKeys = getBoolInputKeys()
        let vectorKeys = getEffectFilterVectors().compactMap { $0.name }
        let imageKeys = getImageInputKeys()
        return Set(sliderKeys + boolKeys + vectorKeys + imageKeys)
    }
    
    var unhandledInputKeys: Set<String> {
        let allKeys = Set(getRawInputKeys())
        return allKeys.subtracting(handledInputKeys)
    }
    
    var hasUnhandledInputKeys: Bool {
        Logger.debug("\(name) unhandledInputKeys: \(unhandledInputKeys)")
        return !unhandledInputKeys.isEmpty
    }

    /// Returns true if this filter requires a finite-extent input image.
    /// Uses audit results if available, otherwise falls back to heuristic detection.
    var requiresFiniteExtent: Bool {
        let runner = CIFilterAuditRunner.shared
        if runner.hasRun {
            return runner.filtersRequiringFiniteExtent.contains(name)
        }
        // Fallback: detect inputExtent with zero-rect default
        for key in inputKeys {
            guard let attr = attributes[key] as? [String: Any] else { continue }
            let classType = attr[kCIAttributeClass] as? String
            if key == "inputExtent", classType == "CIVector" {
                if let defaultVec = attr[kCIAttributeDefault] as? CIVector,
                   defaultVec.cgRectValue == .zero {
                    return true
                }
            }
        }
        return false
    }

    /// Sets sensible default values for any required parameters that are currently nil.
    /// Safe to call from any thread (e.g. AVFoundation compositor queue).
    func setDefaultsForMissingParameters(sourceExtent: CGRect, sourceImage: CIImage? = nil) {
        for key in inputKeys where key != kCIInputImageKey {
            guard let attr = attributes[key] as? [String: Any] else { continue }
            let classType = attr[kCIAttributeClass] as? String
            let currentValue = value(forKey: key)

            // For extent/rectangle vectors, replace empty rects (e.g. default CGRect.zero)
            // that cause "extent is empty" errors at render time.
            let isExtentKey = classType == "CIVector"
                && ((attr[kCIAttributeType] as? String) == kCIAttributeTypeRectangle
                    || key.lowercased().contains("extent"))

            if isExtentKey {
                let needsUpdate: Bool
                if let vec = currentValue as? CIVector, vec.count >= 4 {
                    let rect = vec.cgRectValue
                    needsUpdate = rect.isEmpty || rect == .zero
                } else {
                    needsUpdate = currentValue == nil
                }
                if needsUpdate {
                    setValue(CIVector(cgRect: sourceExtent), forKey: key)
                }
                continue
            }

            // For CIVector params that have an all-zero default, provide a smart identity value.
            // This prevents convolution filters, color polynomial filters, etc. from producing
            // black output or render errors due to zero-valued kernels/coefficients.
            if classType == "CIVector", let vec = currentValue as? CIVector {
                let isAllZero = (0..<vec.count).allSatisfy { vec.value(at: $0) == 0 }
                if isAllZero && vec.count > 0 {
                    if let smartDefault = CIFilter.smartVectorDefault(forKey: key, count: vec.count, filterName: name) {
                        setValue(smartDefault, forKey: key)
                    }
                    continue
                }
            }

            if currentValue != nil { continue }

            switch classType {
            case "CIColor":
                setValue(CIFilter.defaultColor(forKey: key), forKey: key)
            case "CIVector":
                let attrType = attr[kCIAttributeType] as? String
                if attrType == kCIAttributeTypePosition {
                    setValue(CIVector(x: sourceExtent.midX, y: sourceExtent.midY), forKey: key)
                } else {
                    setValue(CIVector(x: 0, y: 0), forKey: key)
                }
            case "CIImage":
                setValue(CIFilter.defaultImage(forKey: key, extent: sourceExtent, sourceImage: sourceImage), forKey: key)
            case "NSNumber":
                setValue(NSNumber(value: 0), forKey: key)
            default:
                break
            }
        }
    }

    /// Returns a smart non-zero default for CIVector parameters whose defaults are all zeros.
    /// This provides identity kernels for convolution filters and pass-through coefficients
    /// for color polynomial/matrix filters so they produce visible output.
    static func smartVectorDefault(forKey key: String, count: Int, filterName: String) -> CIVector? {
        let lower = key.lowercased()

        // Convolution weights: identity kernel (center element = 1, rest = 0)
        if lower.contains("weight") {
            var values = [CGFloat](repeating: 0, count: count)
            values[count / 2] = 1.0
            return CIVector(values: &values, count: count)
        }

        // Color polynomial coefficients: identity = [0, 1, 0, 0, ...] (linear pass-through)
        // CIColorPolynomial uses [a0, a1, a2, a3] where output = a0 + a1*x + a2*x^2 + a3*x^3
        if lower.contains("coefficient") || lower.contains("polynomial") {
            var values = [CGFloat](repeating: 0, count: count)
            if count >= 2 { values[1] = 1.0 } // linear term = 1 for pass-through
            return CIVector(values: &values, count: count)
        }

        // Color matrix row vectors (inputRVector, inputGVector, etc.):
        // Identity for RGBA matrix means R=[1,0,0,0], G=[0,1,0,0], B=[0,0,1,0], A=[0,0,0,1]
        if filterName.contains("ColorMatrix") || filterName.contains("ColorCrossPolynomial") {
            if lower.contains("rvector") || lower.contains("redcoeff") {
                return CIFilter.identityChannelVector(channel: 0, count: count)
            }
            if lower.contains("gvector") || lower.contains("greencoeff") {
                return CIFilter.identityChannelVector(channel: 1, count: count)
            }
            if lower.contains("bvector") || lower.contains("bluecoeff") {
                return CIFilter.identityChannelVector(channel: 2, count: count)
            }
            if lower.contains("avector") || lower.contains("alphacoeff") {
                return CIFilter.identityChannelVector(channel: 3, count: count)
            }
            // Bias vector stays zero
            if lower.contains("bias") { return nil }
        }

        // CIColorClamp: minComponents should be [0,0,0,0], maxComponents should be [1,1,1,1]
        if lower.contains("max") {
            var values = [CGFloat](repeating: 1, count: count)
            return CIVector(values: &values, count: count)
        }

        return nil
    }

    /// Returns an identity vector for a specific RGBA channel.
    private static func identityChannelVector(channel: Int, count: Int) -> CIVector {
        var values = [CGFloat](repeating: 0, count: count)
        if channel < count { values[channel] = 1.0 }
        return CIVector(values: &values, count: count)
    }

    /// Returns a contextually appropriate default CIColor for a given parameter key.
    static func defaultColor(forKey key: String) -> CIColor {
        let lower = key.lowercased()
        if lower.contains("background") {
            return CIColor.black
        } else if lower.contains("shadow") {
            return CIColor(red: 0.2, green: 0.2, blue: 0.2)
        } else if lower.contains("highlight") {
            return CIColor(red: 0.9, green: 0.9, blue: 0.9)
        } else {
            return CIColor.white
        }
    }

    /// Returns a contextually appropriate default CIImage for a given parameter key.
    /// Safe to call from any thread. Falls back to a gray image if no sourceImage is provided.
    static func defaultImage(forKey key: String, extent: CGRect, sourceImage: CIImage?) -> CIImage {
        let lower = key.lowercased()

        if lower.contains("mask") {
            return CIImage(color: CIColor.white).cropped(to: extent)
        }
        if lower.contains("background") {
            return CIImage(color: CIColor.black).cropped(to: extent)
        }
        if lower.contains("gradient") || lower.contains("shading") {
            let gradient = CIFilter(name: "CILinearGradient")!
            gradient.setValue(CIVector(x: extent.minX, y: extent.minY), forKey: "inputPoint0")
            gradient.setValue(CIColor.black, forKey: "inputColor0")
            gradient.setValue(CIVector(x: extent.maxX, y: extent.maxY), forKey: "inputPoint1")
            gradient.setValue(CIColor.white, forKey: "inputColor1")
            return gradient.outputImage?.cropped(to: extent)
                ?? CIImage(color: CIColor.gray).cropped(to: extent)
        }
        if lower.contains("displacement") {
            return CIImage(color: CIColor(red: 0.5, green: 0.5, blue: 0.5)).cropped(to: extent)
        }
        if let src = sourceImage {
            return src.cropped(to: extent)
        }
        // Thread-safe fallback — no FrameStore access needed since sourceImage
        // is always provided at render time from the compositor.
        return CIImage(color: CIColor(red: 0.5, green: 0.5, blue: 0.5)).cropped(to: extent)
    }

    /// Returns true if all required input parameters have non-nil values.
    var allRequiredParametersSet: Bool {
        for key in inputKeys {
            if value(forKey: key) == nil {
                Logger.warning("\(name): required parameter '\(key)' is still nil after defaults")
                return false
            }
        }
        return true
    }
}
