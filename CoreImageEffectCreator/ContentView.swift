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

struct ContentView: View {
    @ObservedObject var compositionPlayer: CICompositionPlayer
    @State private var isImporting = false
    
    var body: some View {
        NavigationSplitView {
            VStack {
                Button("Open Video") {
                    isImporting = true
                }
                .padding()
                
                Divider()
                
                FilterPickerView(compositionPlayer: compositionPlayer)
            }
            .frame(minWidth: 250)
        } detail: {
            VStack {
                if compositionPlayer.playerItem != nil {
                    VideoPlayerView(player: compositionPlayer.currentPlayer())
                        .frame(minHeight: 400)
                } else {
                    Text("Select a video to begin")
                        .padding()
                }
            }
            .padding()
        }
        .fileImporter(
            isPresented: $isImporting,
            allowedContentTypes: [.movie],
            allowsMultipleSelection: false
        ) { result in
            switch result {
                case .success(let urls):
                    if let url = urls.first {
                        if url.startAccessingSecurityScopedResource() {
                            BookmarkManager.saveBookmark(for: url)
                            Task {
                                await compositionPlayer.loadVideo(from: url)
                                url.stopAccessingSecurityScopedResource()
                            }
                        } else {
                            print("Failed to start accessing security-scoped resource")
                        }
                    }
                case .failure(let error):
                    print("Import failed: \(error)")
            }
        }
    }
}
