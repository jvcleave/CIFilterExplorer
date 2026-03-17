import CoreImage
import SwiftUI

@MainActor
@Observable
class FilterParameterEditorViewModel
{
    var sliders: [SliderParam] = []
    var toggles: [ToggleParam] = []
    var vectors: [VectorParam] = []
    var imageInputs: [CIImageParam] = []
    var colors: [ColorParam] = []
    var colorSpaces: [ColorSpaceParam] = []
    var scalars: [ScalarParam] = []
    var positions: [PositionParam] = []
    var strings: [StringParam] = []
    var transforms: [TransformParam] = []

    @ObservationIgnored let filterWrapper: CIFilterAnalyzer
    @ObservationIgnored let onUpdate: (CIFilterAnalyzer) -> Void

    var unhandledInputKeys: [String]
    {
        return filterWrapper.unhandledInputKeys
    }

    var filterDisplayName: String
    {
        filterWrapper.displayName
    }

    var filterTechnicalName: String
    {
        filterWrapper.filter.name
    }

    init(
        filterWrapper: CIFilterAnalyzer,
        onUpdate: @escaping (CIFilterAnalyzer) -> Void
    )
    {
        self.filterWrapper = filterWrapper
        self.onUpdate = onUpdate
        self.filterWrapper.filter.printInfo()
        buildParams()
    }

    private func buildParams() {
        let sourceImage = FrameStore.shared.lastFrame
        let sourceExtent = sourceImage.extent

        sliders = filterWrapper.sliderKeys.compactMap { key in
            guard let attr = filterWrapper.attributes[key] as? [String: Any] else { return nil }
            let value = (filterWrapper.filter.value(forKey: key) as? NSNumber)?.floatValue ?? 0

            return SliderParam(
                key: key,
                attribute: attr,
                currentValue: value
            ) { newValue in
                self.filterWrapper.filter.setValue(newValue, forKey: key)
                self.onUpdate(self.filterWrapper)
            }
        }

        toggles = filterWrapper.boolKeys.compactMap { key in
            guard let attr = filterWrapper.attributes[key] as? [String: Any] else { return nil }
            let value = filterWrapper.filter.value(forKey: key) as? Bool ?? false

            return ToggleParam(
                key: key,
                attribute: attr,
                currentValue: value
            ) { newValue in
                self.filterWrapper.filter.setValue(newValue, forKey: key)
                self.onUpdate(self.filterWrapper)
            }
        }

        vectors = filterWrapper.vectorKeys.compactMap { key in
            guard
                let attr = filterWrapper.attributes[key] as? [String: Any],
                var vector = filterWrapper.filter.value(forKey: key) as? CIVector
            else { return nil }

            // Replace empty/zero extent rectangles with the actual source extent
            let attrType = attr[kCIAttributeType] as? String
            let isRect = attrType == kCIAttributeTypeRectangle
                || key.lowercased().contains("extent")
            if isRect, vector.count >= 4, vector.cgRectValue.isEmpty {
                vector = CIVector(cgRect: sourceExtent)
                filterWrapper.filter.setValue(vector, forKey: key)
            }

            return VectorParam(
                key: key,
                attribute: attr,
                currentVector: vector,
                isRectangle: isRect
            ) { newVector in
                self.filterWrapper.filter.setValue(newVector, forKey: key)
                self.onUpdate(self.filterWrapper)
            }
        }

        imageInputs = filterWrapper.imageInputKeys.compactMap { key in
            guard let attr = filterWrapper.attributes[key] as? [String: Any] else { return nil }

            let currentImage = (filterWrapper.filter.value(forKey: key) as? CIImage)
                ?? CIFilter.defaultImage(forKey: key, extent: sourceExtent, sourceImage: sourceImage)

            if filterWrapper.filter.value(forKey: key) == nil {
                filterWrapper.filter.setValue(currentImage, forKey: key)
            }

            return CIImageParam(
                key: key,
                attribute: attr,
                image: currentImage
            ) { newImage in
                self.filterWrapper.filter.setValue(newImage, forKey: key)
                self.onUpdate(self.filterWrapper)
            }
        }

        colors = filterWrapper.colorKeys.compactMap { key in
            guard let attr = filterWrapper.attributes[key] as? [String: Any] else { return nil }

            let ciColor = (filterWrapper.filter.value(forKey: key) as? CIColor)
                ?? CIFilter.defaultColor(forKey: key)

            if filterWrapper.filter.value(forKey: key) == nil {
                filterWrapper.filter.setValue(ciColor, forKey: key)
            }

            return ColorParam(
                key: key,
                attribute: attr,
                currentColor: ciColor
            ) { newColor in
                self.filterWrapper.filter.setValue(newColor, forKey: key)
                self.onUpdate(self.filterWrapper)
            }
        }

        colorSpaces = filterWrapper.colorSpaceKeys.compactMap { key in
            let attr = filterWrapper.attributes[key] as? [String: Any] ?? [:]

            return ColorSpaceParam(
                key: key,
                attribute: attr,
                currentSpace: CGColorSpace(name: CGColorSpace.sRGB)
            ) { newColorSpace in
                self.filterWrapper.filter.setValue(newColorSpace, forKey: key)
                self.onUpdate(self.filterWrapper)
            }
        }

        scalars = filterWrapper.scalarKeys.compactMap { key in
            guard let attr = filterWrapper.attributes[key] as? [String: Any] else { return nil }
            let value = (filterWrapper.filter.value(forKey: key) as? NSNumber)?.floatValue ?? 0

            return ScalarParam(
                key: key,
                attribute: attr,
                currentValue: value
            ) { newValue in
                self.filterWrapper.filter.setValue(newValue, forKey: key)
                self.onUpdate(self.filterWrapper)
            }
        }

        positions = filterWrapper.positionKeys.compactMap { key in
            guard let attr = filterWrapper.attributes[key] as? [String: Any] else { return nil }
            let vector = filterWrapper.filter.value(forKey: key) as? CIVector ?? CIVector(x: 0, y: 0)

            return PositionParam(
                key: key,
                attribute: attr,
                currentVector: vector
            ) { newVector in
                self.filterWrapper.filter.setValue(newVector, forKey: key)
                self.onUpdate(self.filterWrapper)
            }
        }

        strings = filterWrapper.stringKeys.compactMap { key in
            guard let attr = filterWrapper.attributes[key] as? [String: Any] else { return nil }
            let value = filterWrapper.filter.value(forKey: key) as? String ?? ""

            return StringParam(
                key: key,
                attribute: attr,
                currentValue: value
            ) { newValue in
                self.filterWrapper.filter.setValue(newValue, forKey: key)
                self.onUpdate(self.filterWrapper)
            }
        }

        transforms = filterWrapper.transformKeys.compactMap { key in
            guard let attr = filterWrapper.attributes[key] as? [String: Any] else { return nil }
            let currentTransform = filterWrapper.filter.value(forKey: key) as? NSAffineTransform

            return TransformParam(
                key: key,
                attribute: attr,
                currentTransform: currentTransform
            ) { newTransform in
                self.filterWrapper.filter.setValue(newTransform, forKey: key)
                self.onUpdate(self.filterWrapper)
            }
        }
    }
}

struct FilterParameterEditorView: View
{
    var viewModel: FilterParameterEditorViewModel

    var body: some View
    {
        ScrollView
        {
            VStack(alignment: .leading, spacing: 20)
            {
                VStack(alignment: .leading, spacing: 4)
                {
                    Text(viewModel.filterDisplayName)
                        .font(.title2)
                    Text(viewModel.filterTechnicalName)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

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

                if !viewModel.scalars.isEmpty
                {
                    VStack(alignment: .leading, spacing: 8)
                    {
                        Text("Values").font(.headline)
                        ForEach(viewModel.scalars)
                        { scalar in
                            ScalarParamView(param: scalar)
                        }
                    }
                }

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

                if !viewModel.positions.isEmpty
                {
                    VStack(alignment: .leading, spacing: 8)
                    {
                        Text("Positions").font(.headline)
                        ForEach(viewModel.positions)
                        { position in
                            PositionParamView(param: position)
                        }
                    }
                }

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

                if !viewModel.colorSpaces.isEmpty
                {
                    VStack(alignment: .leading, spacing: 8)
                    {
                        Text("Color Spaces").font(.headline)
                        ForEach(viewModel.colorSpaces) { param in
                            ColorSpaceParamView(param: param)
                        }
                    }
                }

                if !viewModel.strings.isEmpty
                {
                    VStack(alignment: .leading, spacing: 8)
                    {
                        Text("Text Inputs").font(.headline)
                        ForEach(viewModel.strings)
                        { stringParam in
                            StringParamView(param: stringParam)
                        }
                    }
                }

                if !viewModel.transforms.isEmpty
                {
                    VStack(alignment: .leading, spacing: 8)
                    {
                        Text("Transforms").font(.headline)
                        ForEach(viewModel.transforms)
                        { transform in
                            TransformParamView(param: transform)
                        }
                    }
                }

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
