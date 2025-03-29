import AVFoundation
import CoreImage.CIFilterBuiltins
import SwiftUI

struct FilterPickerView: View
{
    @ObservedObject var compositionPlayer: CICompositionPlayer
    @State private var model = CoreImageFilterModel()
    @State private var selectedFilter: CIFilterAnalyzer?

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
                                ForEach(uniqueFilters, id: \.self)
                                { filterName in
                                    let filterWrapper = CIFilterAnalyzer(filterName: filterName)
                                    Button(action: {
                                        selectedFilter = filterWrapper
                                        applyFilterToPlayer(filterWrapper)
                                    })
                                    {
                                        HStack
                                        {
                                            Text(filterWrapper.displayName)
                                            Spacer()

                                            if filterWrapper.hasImageInputs
                                            {
                                                Image(systemName: "photo.on.rectangle")
                                                    .foregroundColor(.blue)
                                                    .help("Uses CIImage input")
                                            }

                                            if filterWrapper.hasColorInputs
                                            {
                                                Image(systemName: "paintpalette")
                                                    .foregroundColor(.purple)
                                                    .help("Uses CIColor input")
                                            }

                                            if filterWrapper.hasUnhandledInputs
                                            {
                                                Image(systemName: "exclamationmark.triangle.fill")
                                                    .foregroundColor(.orange)
                                                    .help("Unhandled keys: \(filterWrapper.unhandledInputKeys.joined(separator: ", "))")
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
            if let filterWrapper = selectedFilter
            {
                FilterParameterEditorView(filterWrapper: filterWrapper)
                {
                    updatedFilter in
                    applyFilterToPlayer(updatedFilter)
                }
                .id(filterWrapper.displayName) // ← Force reload when filter changes
            }
            else
            {
                Text("Select a filter")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }
    
    private func applyFilterToPlayer(_ filterWrapper: CIFilterAnalyzer) {
        compositionPlayer.filters = [
            { image in
                let filter = filterWrapper.filter
                filter.setValue(image, forKey: kCIInputImageKey)
                return filter.outputImage ?? image
            }
        ]
        
        Task {
            if let urlAsset = compositionPlayer.playerItem?.asset as? AVURLAsset {
                await compositionPlayer.loadVideo(from: urlAsset.url)
            }
        }
    }

}
