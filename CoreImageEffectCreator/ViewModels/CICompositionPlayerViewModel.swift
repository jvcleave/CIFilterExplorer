import AVFoundation
import Combine
import CoreImage
import Foundation

@MainActor
class CICompositionPlayerViewModel: ObservableObject
{
    @Published var playerItem: AVPlayerItem?

    let engine: CICompositionPlayerEngine

    var filters: [(CIImage, CGRect) -> CIImage] {
        get { engine.filters }
        set { engine.filters = newValue }
    }

    init()
    {
        let engine = CICompositionPlayerEngine()
        self.engine = engine

        engine.onPlayerItemReady = { [weak self] item in
            DispatchQueue.main.async {
                self?.playerItem = item
            }
        }
    }

    func loadVideoFromURL(_ url: URL) async
    {
        await engine.loadVideoFromURL(url)
    }

    func reloadComposition() async
    {
        await engine.reloadComposition()
    }

    func currentPlayer() -> AVPlayer?
    {
        engine.currentPlayer()
    }
}
