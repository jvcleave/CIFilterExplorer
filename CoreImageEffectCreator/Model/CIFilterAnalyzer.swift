//
//  CIFilterAnalyzer.swift
//  CoreImageEffectCreator
//
//  Created by jason van cleave on 3/29/25.
//

import CoreImage
import CoreImage.CIFilterBuiltins


struct CIFilterAnalyzer {
    let filter: CIFilter
    
    let displayName: String
    let imageInputKeys: [String]
    let sliderKeys: [String]
    let boolKeys: [String]
    let vectorKeys: [String]
    let allInputKeys: Set<String>
    let handledInputKeys: Set<String>
    let unhandledInputKeys: [String]
    let hasImageInputs: Bool
    let hasUnhandledInputs: Bool
    let attributes: [String : Any]
    
    let ignoredKeys: Set<String> = ["inputImage"]
    let colorKeys: [String]
    let hasColorInputs: Bool
    
    init(filterName: String) {
        self.filter = CIFilter(name: filterName)!
        self.attributes = filter.attributes
        
        displayName = CIFilter.localizedName(forFilterName: filter.name) ?? filter.name
        imageInputKeys = filter.getImageInputKeys()
        sliderKeys = filter.getSliderInputKeys() + filter.getAltSliderInputKeys()
        boolKeys = filter.getBoolInputKeys()
        vectorKeys = filter.getFilterVectors().compactMap(\.key)
        
        colorKeys = filter.getColorInputKeys()
        hasColorInputs = !colorKeys.isEmpty
        
        allInputKeys = Set(filter.getRawInputKeys())
        handledInputKeys = Set(sliderKeys + boolKeys + vectorKeys + imageInputKeys + colorKeys)
        unhandledInputKeys = Array(allInputKeys.subtracting(handledInputKeys).subtracting(ignoredKeys)).sorted()
        
        hasImageInputs = !imageInputKeys.isEmpty
        hasUnhandledInputs = !unhandledInputKeys.isEmpty
    }
}

