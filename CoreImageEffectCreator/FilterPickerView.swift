import SwiftUI
import AVFoundation

struct FilterPickerView: View {
    @ObservedObject var compositionPlayer: CICompositionPlayer
    @State private var model = CoreImageFilterModel()
    @State private var selectedFilter: CIFilter?
    
    var body: some View {
        NavigationSplitView {
            List {
                var seen = Set<String>()
                
                ForEach(model.sections, id: \.self) { section in
                    if let filters = model.filterDict[section] {
                        let uniqueFilters = filters.filter { seen.insert($0).inserted }
                        
                        if !uniqueFilters.isEmpty {
                            Section(header: Text(CIFilter.localizedName(forCategory: section))) {
                                ForEach(uniqueFilters, id: \.self) { filterName in
                                    Button(filterName) {
                                        if let filter = CIFilter(name: filterName) {
                                            selectedFilter = filter
                                            applyFilterToPlayer(filter)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

        } detail: {
            if let filter = selectedFilter {
                FilterParameterEditorView(filter: filter) { updatedFilter in
                    applyFilterToPlayer(updatedFilter)
                }
                .id(filter.name) // ← Force reload when filter changes
            } else {
                Text("Select a filter")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }
    
    private func applyFilterToPlayer(_ filter: CIFilter) {

        
        compositionPlayer.filters = [
            { image in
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
