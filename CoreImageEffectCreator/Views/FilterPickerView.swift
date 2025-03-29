import AVFoundation
import SwiftUI

struct FilterPickerView: View
{
    @ObservedObject var compositionPlayer: CICompositionPlayer
    @State private var model = CoreImageFilterModel()
    @State private var selectedFilter: CIFilter?

    var body: some View
    {
        NavigationSplitView
        {
            List
            {
                var seen = Set<String>()

                ForEach(model.sections, id: \.self)
                { section in
                    if let filters = model.filterDict[section]
                    {
                        let uniqueFilters = filters.filter { seen.insert($0).inserted }

                        if !uniqueFilters.isEmpty
                        {
                            Section(header: Text(CIFilter.localizedName(forCategory: section)))
                            {
                                
                                ForEach(uniqueFilters, id: \.self) { filterName in
                                    if let filter = CIFilter(name: filterName) {
                                        let labelName = filter.localizedDisplayName
                                        let hasImageInputs = !filter.getImageInputKeys().isEmpty
                                        
                                        // Build handled keys like the view model does
                                        let handledKeys = Set(
                                            filter.getSliderInputKeys()
                                            + filter.getAltSliderInputKeys()
                                            + filter.getBoolInputKeys()
                                            + filter.getFilterVectors().compactMap { $0.key }
                                            + filter.getImageInputKeys()
                                        )
                                        let allKeys = Set(filter.getRawInputKeys())
                                        let ignoredKeys: Set<String> = ["inputImage"]
                                        let unhandled = allKeys.subtracting(handledKeys).subtracting(ignoredKeys)
                                        let hasUnhandled = !unhandled.isEmpty
                                        
                                        Button(action: {
                                            selectedFilter = filter
                                            applyFilterToPlayer(filter)
                                        }) {
                                            HStack {
                                                Text(labelName)
                                                Spacer()
                                                
                                                if hasImageInputs {
                                                    Image(systemName: "photo.on.rectangle")
                                                        .foregroundColor(.blue)
                                                        .help("Uses CIImage input")
                                                }
                                                
                                                if hasUnhandled {
                                                    Image(systemName: "exclamationmark.triangle.fill")
                                                        .foregroundColor(.orange)
                                                        .help("Has unhandled input keys: \(unhandled.sorted().joined(separator: ", "))")
                                                }
                                            }
                                        }
                                    }
                                }

                            }
                        }
                    }
                }
            }

        } detail: {
            if let filter = selectedFilter
            {
                FilterParameterEditorView(filter: filter)
                { updatedFilter in
                    applyFilterToPlayer(updatedFilter)
                }
                .id(filter.name) // ← Force reload when filter changes
            }
            else
            {
                Text("Select a filter")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    private func applyFilterToPlayer(_ filter: CIFilter)
    {
        compositionPlayer.filters = [
            { image in
                filter.setValue(image, forKey: kCIInputImageKey)
                return filter.outputImage ?? image
            },
        ]

        Task
        {
            if let urlAsset = compositionPlayer.playerItem?.asset as? AVURLAsset
            {
                await compositionPlayer.loadVideo(from: urlAsset.url)
            }
        }
    }
}
