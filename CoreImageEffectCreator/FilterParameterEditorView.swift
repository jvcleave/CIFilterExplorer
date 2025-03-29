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
class VectorParam: ObservableObject, Identifiable
{
    let id: String
    let key: String
    let label: String
    let componentCount: Int
    let description: String?

    @Published var values: [CGFloat]
    {
        didSet
        {
            update(CIVector(values: values, count: values.count))
        }
    }

    private let update: (CIVector) -> Void

    init(key: String, attribute: [String: Any], currentVector: CIVector, update: @escaping (CIVector) -> Void)
    {
        self.key = key
        id = key
        label = attribute[kCIAttributeDisplayName] as? String ?? key
        componentCount = currentVector.count
        values = (0 ..< currentVector.count).map { currentVector.value(at: $0) }
        self.update = update
        description = attribute[kCIAttributeDescription] as? String
    }

    func binding(for index: Int) -> Binding<CGFloat>
    {
        Binding<CGFloat>(
            get: {
                self.values[index]
            },
            set: { newValue in
                self.values[index] = newValue
            }
        )
    }
}

struct VectorParamView: View
{
    @ObservedObject var param: VectorParam

    var body: some View
    {
        VStack(alignment: .leading)
        {
            Text(param.label)
                .font(.headline)

            ForEach(0 ..< param.componentCount, id: \.self)
            { index in
                HStack
                {
                    Text(axisLabel(for: index))
                        .font(.caption)

                    TextField(
                        "Value",
                        value: param.binding(for: index),
                        format: FloatingPointFormatStyle<CGFloat>().precision(.fractionLength(2))
                    )
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .frame(width: 100)
                }
            }

            if let description = param.description
            {
                Text(description)
                    .font(.footnote)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 4)
    }

    private func axisLabel(for index: Int) -> String
    {
        switch index
        {
        case 0: return "X:"
        case 1: return "Y:"
        case 2: return "Z:"
        case 3: return "W:"
        default: return "Component \(index + 1):"
        }
    }
}

class SliderParam: ObservableObject, Identifiable
{
    let id: String
    let key: String
    let min: Float
    let max: Float
    let defaultValue: Float
    let label: String
    let description: String?

    @Published var value: Float
    {
        didSet
        {
            update(value)
        }
    }

    private let update: (Float) -> Void

    init(key: String, attribute: [String: Any], currentValue: Float, update: @escaping (Float) -> Void)
    {
        self.key = key
        id = key

        // Prefer slider range, fallback to hard min/max
        self.min = (attribute[kCIAttributeSliderMin] as? NSNumber)?.floatValue
            ?? (attribute[kCIAttributeMin] as? NSNumber)?.floatValue
            ?? 0

        self.max = (attribute[kCIAttributeSliderMax] as? NSNumber)?.floatValue
            ?? (attribute[kCIAttributeMax] as? NSNumber)?.floatValue
            ?? 1

        defaultValue = (attribute[kCIAttributeDefault] as? NSNumber)?.floatValue ?? 0
        label = attribute[kCIAttributeDisplayName] as? String ?? key
        value = currentValue
        self.update = update
        description = attribute[kCIAttributeDescription] as? String
    }
}

struct SliderParamView: View
{
    @ObservedObject var slider: SliderParam

    var body: some View
    {
        VStack(alignment: .leading)
        {
            HStack
            {
                Text(slider.label)
                Spacer()
                Text(String(format: "%.2f", slider.value))
                    .font(.caption)
                    .foregroundColor(.gray)
            }

            Slider(value: $slider.value, in: slider.min ... slider.max)

            if let description = slider.description
            {
                Text(description)
                    .font(.footnote)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

class ToggleParam: ObservableObject, Identifiable
{
    let id: String
    let key: String
    let label: String
    let description: String?

    @Published var isOn: Bool
    {
        didSet
        {
            update(isOn)
        }
    }

    private let update: (Bool) -> Void

    init(key: String, attribute: [String: Any], currentValue: Bool, update: @escaping (Bool) -> Void)
    {
        self.key = key
        id = key
        label = attribute[kCIAttributeDisplayName] as? String ?? key
        isOn = currentValue
        self.update = update
        description = attribute[kCIAttributeDescription] as? String
    }
}

class CIImageParam: ObservableObject, Identifiable {
    let id: String
    let key: String
    let label: String
    @Published var image: CIImage {
        didSet {
            update(image)
        }
    }
    
    private let update: (CIImage) -> Void
    
    init(key: String, attribute: [String: Any], image: CIImage, update: @escaping (CIImage) -> Void) {
        self.key = key
        self.id = key
        self.label = attribute[kCIAttributeDisplayName] as? String ?? key
        self.image = image
        self.update = update
    }
}

struct CIImageParamView: View {
    @ObservedObject var param: CIImageParam
    
    var body: some View {
        VStack(alignment: .leading) {
            Text(param.label)
                .font(.headline)
            
            if let cgImage = param.image.toCGImage() {
                Image(decorative: cgImage, scale: 1.0)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(maxWidth: 200, maxHeight: 200)
                    .border(Color.gray)
            }
            
            Button("Use Last Frame") {
                param.image = FrameStore.shared.lastFrame
            }
            
            // Add more sources (e.g. file importer) if needed
        }
        .padding(.vertical, 4)
    }
}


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

struct ToggleParamView: View
{
    @ObservedObject var toggle: ToggleParam

    var body: some View
    {
        Toggle(toggle.label, isOn: $toggle.isOn)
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
        Form
        {
            Section(CIFilter.localizedName(forFilterName: viewModel.filter.name) ?? viewModel.filter.name)
            {
                if !viewModel.sliders.isEmpty
                {
                    ForEach(viewModel.sliders)
                    { slider in
                        SliderParamView(slider: slider)
                    }
                }

                if !viewModel.toggles.isEmpty
                {
                    ForEach(viewModel.toggles)
                    { toggle in
                        ToggleParamView(toggle: toggle)
                    }
                }

                if !viewModel.vectors.isEmpty
                {
                    ForEach(viewModel.vectors)
                    { vector in
                        VectorParamView(param: vector)
                    }
                }

                if !viewModel.imageInputs.isEmpty {
                    ForEach(viewModel.imageInputs) { input in
                        CIImageParamView(param: input)
                    }
                }
                
                if !viewModel.unhandledInputKeys.isEmpty
                {
                    Text("Unhandled Keys: \(viewModel.unhandledInputKeys.joined(separator: ", "))")
                        .font(.footnote)
                        .foregroundColor(.red)
                }
                

            }
        }.font(.headline)

        .padding()
    }
}
