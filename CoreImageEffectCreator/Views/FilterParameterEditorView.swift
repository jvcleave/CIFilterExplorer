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






class FilterParameterEditorViewModel: ObservableObject
{
    @Published var sliders: [SliderParam] = []
    @Published var toggles: [ToggleParam] = []
    @Published var vectors: [VectorParam] = []
    @Published var imageInputs: [CIImageParam] = []
    
    var unhandledInputKeys: [String]
    {
        let handledKeys = Set(sliders.map(\.key) + toggles.map(\.key) + vectors.map(\.key))
        let allInputKeys = Set(filter.getRawInputKeys())
        return Array(allInputKeys.subtracting(handledKeys)).sorted()
    }

    let filter: CIFilter
    let onUpdate: (CIFilter) -> Void

    init(filter: CIFilter, onUpdate: @escaping (CIFilter) -> Void)
    {
        self.filter = filter
        self.onUpdate = onUpdate
        
        self.filter.printInfo()

        buildParams()
    }

    private func buildParams()
    {
        sliders = filter.getSliderInputKeys().compactMap
        { key in
            guard let attr = filter.attributes[key] as? [String: Any] else { return nil }
            let value = (filter.value(forKey: key) as? NSNumber)?.floatValue ?? 0

            return SliderParam(key: key, attribute: attr, currentValue: value)
            { newValue in
                self.filter.setValue(newValue, forKey: key)
                self.onUpdate(self.filter)
            }
        }

        toggles = filter.getBoolInputKeys().compactMap
        { key in
            guard let attr = filter.attributes[key] as? [String: Any] else { return nil }
            let value = filter.value(forKey: key) as? Bool ?? false
            return ToggleParam(key: key, attribute: attr, currentValue: value)
            { newValue in
                self.filter.setValue(newValue, forKey: key)
                self.onUpdate(self.filter)
            }
        }

        vectors = filter.getFilterVectors().compactMap
        { fv in
            guard let attr = filter.attributes[fv.key] as? [String: Any] else { return nil }
            return VectorParam(key: fv.key, attribute: attr, currentVector: fv.vector)
            { newVector in
                self.filter.setValue(newVector, forKey: fv.key)
                self.onUpdate(self.filter)
            }
        }
        
        let sourceImage = FrameStore.shared.lastFrame
        
        imageInputs = filter.getImageInputKeys().compactMap { key in
            guard let attr = filter.attributes[key] as? [String: Any] else { return nil }
            
            return CIImageParam(key: key, attribute: attr, image: sourceImage) { newImage in
                self.filter.setValue(newImage, forKey: key)
                self.onUpdate(self.filter)
            }
        }
        
        printUnhandledInputKeys()
    }

    private func printUnhandledInputKeys()
    {
        let handledKeys = Set(sliders.map(\.key) + toggles.map(\.key) + vectors.map(\.key))
        let allInputKeys = Set(filter.getRawInputKeys())

        let unhandled = allInputKeys.subtracting(handledKeys)

        if !unhandled.isEmpty
        {
            print("⚠️ Unhandled Input Keys for filter \(filter.name):")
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
    
    init(filter: CIFilter, onUpdate: @escaping (CIFilter) -> Void)
    {
        _viewModel = StateObject(wrappedValue: FilterParameterEditorViewModel(filter: filter, onUpdate: onUpdate))
    }
    
    var body: some View
    {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(CIFilter.localizedName(forFilterName: viewModel.filter.name) ?? viewModel.filter.name)
                    .font(.title2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                
                Text(viewModel.filter.name)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                
                ForEach(viewModel.sliders) { slider in
                    SliderParamView(slider: slider)
                }
                
                ForEach(viewModel.toggles) { toggle in
                    ToggleParamView(toggle: toggle)
                }
                
                ForEach(viewModel.vectors) { vector in
                    VectorParamView(param: vector)
                }
                
                ForEach(viewModel.imageInputs) { input in
                    CIImageParamView(param: input)
                }
                
                if !viewModel.unhandledInputKeys.isEmpty {
                    Text("Unhandled Keys: \(viewModel.unhandledInputKeys.joined(separator: ", "))")
                        .font(.footnote)
                        .foregroundColor(.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding()
        }
    }
}

