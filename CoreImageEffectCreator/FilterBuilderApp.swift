import SwiftUI

@main
struct FilterBuilderApp: App {
    @State private var contentViewModel = ContentViewModel(compositionPlayer: CICompositionPlayer())

    init() {
        BookmarkManager.restoreScopedBookmarks()
    }

    var body: some Scene {
        WindowGroup {
            ContentView(viewModel: contentViewModel)
                .task {
                    await contentViewModel.loadLastUsedVideo()
                }
        }
    }
}
