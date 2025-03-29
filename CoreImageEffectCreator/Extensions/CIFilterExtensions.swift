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
                
                let filterVector = FilterVector(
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
        let vectorKeys = getFilterVectors().compactMap { $0.name }
        let imageKeys = getImageInputKeys()
        return Set(sliderKeys + boolKeys + vectorKeys + imageKeys)
    }
    
    var unhandledInputKeys: Set<String> {
        let allKeys = Set(getRawInputKeys())
        return allKeys.subtracting(handledInputKeys)
    }
    
    var hasUnhandledInputKeys: Bool {
        print("\(name) unhandledInputKeys: \(unhandledInputKeys)")
        

        return !unhandledInputKeys.isEmpty
    }
}
