import CoreImage
import SwiftUI
/*
 🔹 Attribute Key: inputBias
 • CIAttributeDisplayName: Bias
 • CIAttributeClass: NSNumber
 • CIAttributeDescription: A value that is added to the RGBA components of the output pixel.
 • CIAttributeType: CIAttributeTypeScalar
 • CIAttributeIdentity: 0
 • CIAttributeDefault: 0

 */

import SwiftUI
import CoreImage



class FilterParameterEditorViewModel: ObservableObject
{
    @Published var sliders: [SliderParam] = []
    @Published var toggles: [ToggleParam] = []
    @Published var vectors: [VectorParam] = []
    @Published var imageInputs: [CIImageParam] = []
    @Published var colors: [ColorParam] = []
    
    let filterWrapper: CIFilterAnalyzer
    let onUpdate: (CIFilterAnalyzer) -> Void

    var unhandledInputKeys: [String]
    {
        return filterWrapper.unhandledInputKeys
    }

    init(filterWrapper: CIFilterAnalyzer, onUpdate: @escaping (CIFilterAnalyzer) -> Void)
    {
        self.filterWrapper = filterWrapper
        self.onUpdate = onUpdate

        self.filterWrapper.filter.printInfo()
        buildParams()
    }

    private func buildParams() {
        sliders = filterWrapper.sliderKeys.compactMap { key in
            guard let attr = filterWrapper.attributes[key] as? [String: Any] else { return nil }
            let value = (filterWrapper.filter.value(forKey: key) as? NSNumber)?.floatValue ?? 0
            
            return SliderParam(key: key, attribute: attr, currentValue: value) { newValue in
                self.filterWrapper.filter.setValue(newValue, forKey: key)
                self.onUpdate(self.filterWrapper)
            }
        }
        
        toggles = filterWrapper.boolKeys.compactMap { key in
            guard let attr = filterWrapper.attributes[key] as? [String: Any] else { return nil }
            let value = filterWrapper.filter.value(forKey: key) as? Bool ?? false
            
            return ToggleParam(key: key, attribute: attr, currentValue: value) { newValue in
                self.filterWrapper.filter.setValue(newValue, forKey: key)
                self.onUpdate(self.filterWrapper)
            }
        }
        
        vectors = filterWrapper.vectorKeys.compactMap { key in
            guard
                let attr = filterWrapper.attributes[key] as? [String: Any],
                let vector = filterWrapper.filter.value(forKey: key) as? CIVector
            else { return nil }
            
            return VectorParam(key: key, attribute: attr, currentVector: vector) { newVector in
                self.filterWrapper.filter.setValue(newVector, forKey: key)
                self.onUpdate(self.filterWrapper)
            }
        }
        
        let sourceImage = FrameStore.shared.lastFrame
        
        imageInputs = filterWrapper.imageInputKeys.compactMap { key in
            guard let attr = filterWrapper.attributes[key] as? [String: Any] else { return nil }
            
            return CIImageParam(key: key, attribute: attr, image: sourceImage) { newImage in
                self.filterWrapper.filter.setValue(newImage, forKey: key)
                self.onUpdate(self.filterWrapper)
            }
        }
        colors = filterWrapper.colorKeys.compactMap { key in
            guard
                let attr = filterWrapper.attributes[key] as? [String: Any],
                let ciColor = filterWrapper.filter.value(forKey: key) as? CIColor
            else { return nil }
            
            return ColorParam(key: key, attribute: attr, currentColor: ciColor) { newColor in
                
                print("newColor \(newColor) FOR KEY \(key)")
                

                self.filterWrapper.filter.setValue(newColor, forKey: key)
                self.onUpdate(self.filterWrapper)
            }
        }

        //printUnhandledInputKeys()
    }


    private func printUnhandledInputKeys()
    {
        let handledKeys = Set(sliders.map(\.key) + toggles.map(\.key) + vectors.map(\.key) + imageInputs.map(\.key))
        let allInputKeys = filterWrapper.allInputKeys

        let unhandled = allInputKeys.subtracting(handledKeys).subtracting(filterWrapper.ignoredKeys)
        if !unhandled.isEmpty
        {
            print("⚠️ Unhandled Input Keys for filter \(filterWrapper.filter.name):")
            for key in unhandled
            {
                print("  • \(key)")
            }
        }
    }
}

struct FilterParameterEditorView: View
{
    @StateObject private var viewModel: FilterParameterEditorViewModel

    init(filterWrapper: CIFilterAnalyzer, onUpdate: @escaping (CIFilterAnalyzer) -> Void)
    {
        _viewModel = StateObject(wrappedValue: FilterParameterEditorViewModel(filterWrapper: filterWrapper, onUpdate: onUpdate))
    }

    var body: some View
    {
        ScrollView
        {
            VStack(alignment: .leading, spacing: 20)
            {
                // Filter name and technical name
                VStack(alignment: .leading, spacing: 4)
                {
                    Text(viewModel.filterWrapper.displayName)
                        .font(.title2)
                    Text(viewModel.filterWrapper.filter.name)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                // Sliders
                if !viewModel.sliders.isEmpty
                {
                    VStack(alignment: .leading, spacing: 8)
                    {
                        Text("Sliders").font(.headline)
                        ForEach(viewModel.sliders)
                        { slider in
                            SliderParamView(slider: slider)
                        }
                    }
                }

                // Toggles
                if !viewModel.toggles.isEmpty
                {
                    VStack(alignment: .leading, spacing: 8)
                    {
                        Text("Toggles").font(.headline)
                        ForEach(viewModel.toggles)
                        { toggle in
                            ToggleParamView(toggle: toggle)
                        }
                    }
                }

                // Vectors
                if !viewModel.vectors.isEmpty
                {
                    VStack(alignment: .leading, spacing: 8)
                    {
                        Text("Vectors").font(.headline)
                        ForEach(viewModel.vectors)
                        { vector in
                            VectorParamView(param: vector)
                        }
                    }
                }

                // CIImage inputs
                if !viewModel.imageInputs.isEmpty
                {
                    VStack(alignment: .leading, spacing: 8)
                    {
                        Text("Image Inputs").font(.headline)
                        ForEach(viewModel.imageInputs)
                        { input in
                            CIImageParamView(param: input)
                        }
                    }
                }

                if !viewModel.colors.isEmpty
                {
                    VStack(alignment: .leading, spacing: 8)
                    {
                        Text("Color Inputs").font(.headline)
                        ForEach(viewModel.colors) { colorParam in
                            ColorParamView(param: colorParam)
                        }
                    }
                }
                
                

                
                // Unhandled keys
                if !viewModel.unhandledInputKeys.isEmpty
                {
                    VStack(alignment: .leading, spacing: 4)
                    {
                        Text("Unhandled Keys")
                            .font(.headline)
                        Text(viewModel.unhandledInputKeys.joined(separator: ", "))
                            .font(.footnote)
                            .foregroundColor(.red)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
        }
    }
}
