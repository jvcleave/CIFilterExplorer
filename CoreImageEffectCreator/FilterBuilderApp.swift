import SwiftUI

@main
struct FilterBuilderApp: App {
    @State private var contentViewModel = ContentViewModel(compositionPlayer: CICompositionPlayerViewModel())

    var body: some Scene {
        WindowGroup {
            ContentView(viewModel: contentViewModel)
                .task {
                    await contentViewModel.filterPickerViewModel.loadModel()
                    async let audit: () = CIFilterAuditRunner.shared.runInBackground(
                        filterModel: contentViewModel.filterPickerViewModel.model
                    )
                    async let video: () = contentViewModel.loadLastUsedVideo()
                    _ = await (audit, video)
                }
        }
    }
}
