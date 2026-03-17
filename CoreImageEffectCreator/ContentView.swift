import SwiftUI
import AVKit

struct VideoPlayerView: NSViewRepresentable {
    let player: AVPlayer?

    func makeNSView(context: Context) -> AVPlayerView {
        let view = AVPlayerView()
        view.controlsStyle = .floating
        return view
    }

    func updateNSView(_ nsView: AVPlayerView, context: Context) {
        nsView.player = player
    }
}

@MainActor
@Observable
class ContentViewModel
{
    var isImporting = false
    var loggingEnabled = Logger.isEnabled

    @ObservationIgnored let compositionPlayer: CICompositionPlayer
    @ObservationIgnored let filterPickerViewModel: FilterPickerViewModel

    init(compositionPlayer: CICompositionPlayer)
    {
        self.compositionPlayer = compositionPlayer
        self.filterPickerViewModel = FilterPickerViewModel()
        self.filterPickerViewModel.setCompositionPlayer(compositionPlayer)
    }

    func handleImportedURL(_ url: URL)
    {
        if url.startAccessingSecurityScopedResource()
        {
            BookmarkManager.saveBookmark(for: url)
            Task
            {
                await compositionPlayer.loadVideoFromURL(url)
                url.stopAccessingSecurityScopedResource()
            }
        }
        else
        {
            Logger.error("Failed to start accessing security-scoped resource")
        }
    }

    func loadLastUsedVideo() async
    {
        if let lastURL = BookmarkManager.getLastUsedVideoURL()
        {
            await compositionPlayer.loadVideoFromURL(lastURL)
        }
    }
}

struct ContentView: View {
    @Bindable var viewModel: ContentViewModel

    var body: some View {
        NavigationSplitView {
            VStack {
                HStack {
                    Button("Open Video") {
                        viewModel.isImporting = true
                    }
                    Toggle("Log", isOn: $viewModel.loggingEnabled)
                        .toggleStyle(.switch)
                        .onChange(of: viewModel.loggingEnabled) { Logger.isEnabled = $0 }
                }
                .padding()

                Divider()

                FilterPickerView(viewModel: viewModel.filterPickerViewModel)
            }
            .frame(minWidth: 250)
        } detail: {
            VStack {
                if viewModel.compositionPlayer.playerItem != nil {
                    VideoPlayerView(player: viewModel.compositionPlayer.currentPlayer())
                        .frame(minHeight: 400)
                } else {
                    Text("Select a video to begin")
                        .padding()
                }
            }
            .padding()
        }
        .fileImporter(
            isPresented: $viewModel.isImporting,
            allowedContentTypes: [.movie],
            allowsMultipleSelection: false
        ) { result in
            switch result {
                case .success(let urls):
                    if let url = urls.first {
                        viewModel.handleImportedURL(url)
                    }
                case .failure(let error):
                    Logger.error("Import failed: \(error)")
            }
        }
    }
}
