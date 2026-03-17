import AVFoundation
import Foundation

@MainActor
class CICompositionPlayerViewModel: ObservableObject
{
    @Published var playerItem: AVPlayerItem?
    @Published var player: AVPlayer?

    let engine: CICompositionPlayerEngine
    private var observer: NSObjectProtocol?

    init()
    {
        self.engine = CICompositionPlayerEngine()

        Task
        {
            await engine.setOnPlayerItemReady { [weak self] item in
                if let viewModel = self
                {
                    viewModel.playerItem = item

                    if let observer = viewModel.observer
                    {
                        NotificationCenter.default.removeObserver(observer)
                    }

                    let activePlayer = AVPlayer(playerItem: item)
                    viewModel.player = activePlayer
                    viewModel.observer = NotificationCenter.default.addObserver(
                        forName: .AVPlayerItemDidPlayToEndTime,
                        object: item,
                        queue: .main
                    )
                    { _ in
                        activePlayer.seek(to: .zero)
                        activePlayer.play()
                    }

                    activePlayer.play()
                }
            }
        }
    }

    func setFilters(_ updatedFilters: [CICompositionPlayerEngine.FilterClosure]) async
    {
        await engine.setFilters(updatedFilters)
    }

    func loadVideoFromURL(_ url: URL) async
    {
        await engine.loadVideoFromURL(url)
    }

    func reloadComposition() async
    {
        await engine.reloadComposition()
    }
}
