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
}
