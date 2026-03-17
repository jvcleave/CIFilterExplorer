import Combine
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
    var playerItem: AVPlayerItem?

    @ObservationIgnored let compositionPlayer: CICompositionPlayerViewModel
    @ObservationIgnored let filterPickerViewModel: FilterPickerViewModel
    @ObservationIgnored private var cancellables = Set<AnyCancellable>()
    @ObservationIgnored private let lastUsedVideoURLKey = "LastUsedVideoURLPath"

    init(compositionPlayer: CICompositionPlayerViewModel)
    {
        self.compositionPlayer = compositionPlayer
        self.filterPickerViewModel = FilterPickerViewModel()
        self.filterPickerViewModel.setCompositionPlayer(compositionPlayer)

        compositionPlayer.$playerItem
            .receive(on: DispatchQueue.main)
            .sink { [weak self] item in
                self?.playerItem = item
            }
            .store(in: &cancellables)
    }

    func handleImportedURL(_ url: URL)
    {
        UserDefaults.standard.set(url.path, forKey: lastUsedVideoURLKey)
        Task
        {
            await compositionPlayer.loadVideoFromURL(url)
        }
    }

    func loadLastUsedVideo() async
    {
        if let lastVideoPath = UserDefaults.standard.string(forKey: lastUsedVideoURLKey)
        {
            let lastURL = URL(fileURLWithPath: lastVideoPath)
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
                    Button("Audit Filters") {
                        Task {
                            await CIFilterAuditRunner.shared.runInBackground(
                                filterModel: viewModel.filterPickerViewModel.model
                            )
                            if let path = CIFilterAuditRunner.shared.logFilePath {
                                Logger.info("[CIFilterAudit] Log file: \(path)")
                                print("[CIFilterAudit] Log file: \(path)")
                            }
                        }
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
                if viewModel.playerItem != nil {
                    VideoPlayerView(player: viewModel.compositionPlayer.player)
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
