import AVFoundation
import CoreImage.CIFilterBuiltins
import CoreMedia
import SwiftUI

@MainActor
@Observable
class FilterPickerViewModel
{
    var selectedFilter: CIFilterAnalyzer?
    var showUniqueFiltersOnly = true
    var searchText = ""

    var videoOnly = false
    var hdrOnly = false
    var fullyParameterized = false
    var minimumMacOS = "Any"

    var model = CoreImageFilterModel()
    var isLoading = true
    @ObservationIgnored private weak var compositionPlayer: CICompositionPlayerViewModel?

    var parameterEditorViewModel: FilterParameterEditorViewModel?

    static let macOSVersionOptions = [
        "Any", "10.9+", "10.13+", "10.15+", "11+", "13+", "14+", "15+", "16+"
    ]

    struct FilterListItem: Identifiable {
        let id: String
        let filterName: String
        let displayName: String
        let hasImageInputs: Bool
        let hasColorInputs: Bool
        let hasColorSpaceInput: Bool
        let hasUnhandledInputs: Bool
        let unhandledInputKeysDisplay: String
        let availableMac: String
        let isVideoCompatible: Bool
        let isHDR: Bool
    }

    var matchingFilterCount: Int
    {
        filteredSections.reduce(0) { $0 + $1.filters.count }
    }

    var filteredSections: [(section: String, filters: [FilterListItem])]
    {
        var seen = Set<String>()
        var result: [(section: String, filters: [FilterListItem])] = []

        for section in model.sections
        {
            guard let filterNames = model.filterDict[section] else { continue }

            let uniqueFiltered = showUniqueFiltersOnly
                ? filterNames.filter { seen.insert($0).inserted }
                : filterNames

            let searchFiltered = uniqueFiltered.filter {
                searchText.isEmpty || $0.localizedCaseInsensitiveContains(searchText)
            }

            if !searchFiltered.isEmpty
            {
                let items: [FilterListItem] = searchFiltered.compactMap { filterName in
                    let analyzer = CIFilterAnalyzer(filterName: filterName)

                    if videoOnly && !analyzer.isVideoCompatible { return nil }
                    if hdrOnly && !analyzer.isHDR { return nil }
                    if fullyParameterized && analyzer.hasUnhandledInputs { return nil }
                    if !passesVersionFilter(analyzer.availableMac) { return nil }

                    return FilterListItem(
                        id: filterName,
                        filterName: filterName,
                        displayName: analyzer.displayName,
                        hasImageInputs: analyzer.hasImageInputs,
                        hasColorInputs: analyzer.hasColorInputs,
                        hasColorSpaceInput: analyzer.hasColorSpaceInput,
                        hasUnhandledInputs: analyzer.hasUnhandledInputs,
                        unhandledInputKeysDisplay: analyzer.unhandledInputKeys.joined(separator: ", "),
                        availableMac: analyzer.availableMac,
                        isVideoCompatible: analyzer.isVideoCompatible,
                        isHDR: analyzer.isHDR
                    )
                }

                if !items.isEmpty
                {
                    let sectionTitle = CIFilter.localizedName(forCategory: section)
                    result.append((section: sectionTitle, filters: items))
                }
            }
        }
        return result
    }

    func setCompositionPlayer(_ player: CICompositionPlayerViewModel)
    {
        compositionPlayer = player
    }

    func loadModel() async
    {
        let loaded = await CoreImageFilterModel.load()
        model = loaded
        isLoading = false
    }

    func selectFilter(_ filterName: String)
    {
        let analyzer = CIFilterAnalyzer(filterName: filterName)
        selectedFilter = analyzer

        guard let compositionPlayer else { return }

        let paramStore = FilterParameterStore(filterName: filterName, filter: analyzer.filter)

        parameterEditorViewModel = FilterParameterEditorViewModel(
            filterWrapper: analyzer,
            paramStore: paramStore
        )

        Task
        {
            await compositionPlayer.setFilters([
                { image, sourceExtent, compositionTime in
                    // Auto-cycle time parameters for transition filters
                    if paramStore.autoCycleTime && !paramStore.timeKeys.isEmpty
                    {
                        let seconds = CMTimeGetSeconds(compositionTime)
                        let cycledTime = fmod(seconds / paramStore.cycleDuration, 1.0)
                        for key in paramStore.timeKeys
                        {
                            paramStore.set(NSNumber(value: cycledTime), forKey: key)
                        }
                    }

                    if let filter = CIFilter(name: paramStore.filterName)
                    {
                        let params = paramStore.snapshot()
                        for (key, value) in params
                        {
                            filter.setValue(value, forKey: key)
                        }
                        let inputImage = paramStore.needsFiniteExtent ? image.cropped(to: sourceExtent) : image
                        filter.setValue(inputImage, forKey: kCIInputImageKey)
                        filter.setDefaultsForMissingParameters(sourceExtent: sourceExtent, sourceImage: image)
                        if filter.allRequiredParametersSet
                        {
                            return filter.outputImage ?? image
                        }
                    }
                    return image
                },
            ])
            await compositionPlayer.reloadComposition()
        }
    }

    private func passesVersionFilter(_ availableMac: String) -> Bool
    {
        switch minimumMacOS
        {
        case "Any": return true
        default:
            let threshold = minimumMacOS.replacingOccurrences(of: "+", with: "")
            return compareMacVersions(availableMac, isAtLeast: threshold)
        }
    }

    private func compareMacVersions(
        _ version: String,
        isAtLeast threshold: String
    ) -> Bool
    {
        let vParts = version.split(separator: ".").compactMap { Double($0) }
        let tParts = threshold.split(separator: ".").compactMap { Double($0) }

        let vMajor = vParts.first ?? 0
        let vMinor = vParts.count > 1 ? vParts[1] : 0
        let tMajor = tParts.first ?? 0
        let tMinor = tParts.count > 1 ? tParts[1] : 0

        if vMajor != tMajor { return vMajor >= tMajor }
        return vMinor >= tMinor
    }
}

struct FilterPickerView: View
{
    @Bindable var viewModel: FilterPickerViewModel

    var body: some View
    {
        NavigationSplitView
        {
            VStack(spacing: 0) {
                TextField("Search filters...", text: $viewModel.searchText)
                    .textFieldStyle(.roundedBorder)
                    .padding([.horizontal, .top])

                FilterTogglesView(viewModel: viewModel)
                    .padding(.horizontal)
                    .padding(.top, 8)

                Divider()
                    .padding(.top, 8)

                if viewModel.isLoading {
                    ProgressView("Loading filters...")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .padding()
                }

                List
                {
                    ForEach(viewModel.filteredSections, id: \.section)
                    { sectionData in
                        Section(header: Text(sectionData.section))
                        {
                            ForEach(sectionData.filters)
                            { filterItem in
                                Button(action: {
                                    viewModel.selectFilter(filterItem.filterName)
                                })
                                {
                                    HStack
                                    {
                                        VStack(alignment: .leading, spacing: 2)
                                        {
                                            Text(filterItem.displayName)
                                            Text("macOS \(filterItem.availableMac)")
                                                .font(.caption2)
                                                .foregroundColor(.secondary)
                                        }
                                        Spacer()

                                        if filterItem.isHDR
                                        {
                                            Text("HDR")
                                                .font(.caption2)
                                                .padding(.horizontal, 4)
                                                .padding(.vertical, 1)
                                                .background(Color.yellow.opacity(0.2))
                                                .cornerRadius(3)
                                                .foregroundColor(.yellow)
                                        }

                                        if filterItem.hasImageInputs
                                        {
                                            Image(systemName: "photo.on.rectangle")
                                                .foregroundColor(.blue)
                                                .help("Uses CIImage input")
                                        }

                                        if filterItem.hasColorInputs
                                        {
                                            Image(systemName: "paintpalette")
                                                .foregroundColor(.purple)
                                                .help("Uses CIColor input")
                                        }

                                        if filterItem.hasColorSpaceInput
                                        {
                                            Image(systemName: "paintpalette.fill")
                                                .foregroundColor(.pink)
                                                .help("Has inputColorSpace")
                                        }

                                        if filterItem.hasUnhandledInputs
                                        {
                                            Image(systemName: "exclamationmark.triangle.fill")
                                                .foregroundColor(.orange)
                                                .help("Unhandled keys: \(filterItem.unhandledInputKeysDisplay)")
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        } detail: {
            if let paramVM = viewModel.parameterEditorViewModel
            {
                FilterParameterEditorView(viewModel: paramVM)
                    .id(viewModel.selectedFilter?.id)
            }
            else
            {
                Text("Select a filter")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }
}

struct FilterTogglesView: View
{
    @Bindable var viewModel: FilterPickerViewModel

    var body: some View
    {
        VStack(alignment: .leading, spacing: 6)
        {
            Text("\(viewModel.matchingFilterCount) filters")
                .font(.caption)
                .foregroundColor(.secondary)

            FlowLayout(spacing: 6)
            {
                ToggleChip(
                    label: "Unique",
                    isOn: $viewModel.showUniqueFiltersOnly
                )
                ToggleChip(
                    label: "Video",
                    isOn: $viewModel.videoOnly
                )
                ToggleChip(
                    label: "HDR",
                    isOn: $viewModel.hdrOnly
                )
                ToggleChip(
                    label: "Fully Parameterized",
                    isOn: $viewModel.fullyParameterized
                )
            }

            Picker("Min macOS", selection: $viewModel.minimumMacOS) {
                ForEach(FilterPickerViewModel.macOSVersionOptions, id: \.self) { version in
                    Text(version).tag(version)
                }
            }
            .pickerStyle(.menu)
            .fixedSize()
        }
    }
}

struct ToggleChip: View
{
    let label: String
    @Binding var isOn: Bool

    var body: some View
    {
        Button(action: { isOn.toggle() })
        {
            Text(label)
                .font(.caption)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(isOn ? Color.accentColor.opacity(0.2) : Color.gray.opacity(0.15))
                .foregroundColor(isOn ? .accentColor : .secondary)
                .cornerRadius(6)
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(isOn ? Color.accentColor : Color.clear, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }
}

struct FlowLayout: Layout
{
    var spacing: CGFloat

    func sizeThatFits(
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) -> CGSize
    {
        let maxWidth = proposal.width ?? .infinity
        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        var lineHeight: CGFloat = 0

        for subview in subviews
        {
            let size = subview.sizeThatFits(.unspecified)
            if currentX + size.width > maxWidth && currentX > 0
            {
                currentX = 0
                currentY += lineHeight + spacing
                lineHeight = 0
            }
            currentX += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }

        return CGSize(width: maxWidth, height: currentY + lineHeight)
    }

    func placeSubviews(
        in bounds: CGRect,
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    )
    {
        var currentX: CGFloat = bounds.minX
        var currentY: CGFloat = bounds.minY
        var lineHeight: CGFloat = 0

        for subview in subviews
        {
            let size = subview.sizeThatFits(.unspecified)
            if currentX + size.width > bounds.maxX && currentX > bounds.minX
            {
                currentX = bounds.minX
                currentY += lineHeight + spacing
                lineHeight = 0
            }
            subview.place(
                at: CGPoint(x: currentX, y: currentY),
                proposal: ProposedViewSize(size)
            )
            currentX += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }
    }
}
