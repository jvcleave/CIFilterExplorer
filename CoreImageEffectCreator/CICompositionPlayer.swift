import AVFoundation
import CoreImage
import Foundation

class CICompositionPlayerEngine
{
    var filters: [(CIImage, CGRect) -> CIImage] = []
    var onPlayerItemReady: ((AVPlayerItem) -> Void)?

    private var player: AVPlayer?
    private var observer: Any?
    private var currentVideoURL: URL?

    @MainActor
    func loadVideoFromURL(_ url: URL) async
    {
        currentVideoURL = url
        let asset = AVURLAsset(url: url)

        do
        {
            let videoTracks = try await asset.loadTracks(withMediaType: .video)
            guard let assetTrack = videoTracks.first
            else
            {
                Logger.error("No video tracks found.")
                return
            }

            let duration = try await asset.load(.duration)

            let composition = AVMutableComposition()
            guard let videoTrack = composition.addMutableTrack(
                withMediaType: .video,
                preferredTrackID: kCMPersistentTrackID_Invalid
            )
            else
            {
                Logger.error("Failed to create mutable video track.")
                return
            }

            try videoTrack.insertTimeRange(
                CMTimeRange(start: .zero, duration: duration),
                of: assetTrack,
                at: .zero
            )

            let item = AVPlayerItem(asset: composition)
            if let videoComposition = await makeVideoComposition(for: asset)
            {
                item.videoComposition = videoComposition
            }

            setupPlayer(with: item)
            onPlayerItemReady?(item)
        }
        catch
        {
            Logger.error("Error loading asset: \(error)")
        }
    }

    @MainActor
    func reloadComposition() async
    {
        guard let url = currentVideoURL else { return }
        await loadVideoFromURL(url)
    }

    @MainActor
    func currentPlayer() -> AVPlayer?
    {
        player
    }

    @MainActor
    private func setupPlayer(with item: AVPlayerItem)
    {
        player = AVPlayer(playerItem: item)

        if let observer = observer
        {
            NotificationCenter.default.removeObserver(observer)
        }

        let activePlayer = player
        observer = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        )
        { _ in
            activePlayer?.seek(to: .zero)
            activePlayer?.play()
        }

        player?.play()
    }

    @MainActor
    private func makeVideoComposition(for asset: AVAsset) async -> AVVideoComposition?
    {
        do
        {
            let filterClosures = filters
            return try await AVVideoComposition.videoComposition(
                with: asset,
                applyingCIFiltersWithHandler: { request in
                    let sourceExtent = request.sourceImage.extent
                    var image = request.sourceImage.clampedToExtent()
                    filterClosures.forEach { filterClosure in image = filterClosure(image, sourceExtent) }

                    let cropped = image.cropped(to: request.sourceImage.extent)
                    FrameStore.shared.lastFrame = cropped

                    request.finish(with: cropped, context: nil)
                }
            )
        }
        catch
        {
            Logger.error("Failed to create video composition: \(error)")
            return nil
        }
    }
}
