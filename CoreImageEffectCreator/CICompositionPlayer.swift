import AVFoundation
import CoreImage
import Foundation

@MainActor
@Observable
class CICompositionPlayer
{
    var playerItem: AVPlayerItem?

    @ObservationIgnored private var player: AVPlayer?
    @ObservationIgnored private var observer: Any?
    @ObservationIgnored var filters: [(CIImage, CGRect) -> CIImage] = []
    @ObservationIgnored private var currentVideoURL: URL?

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

            playerItem = item
            setupPlayer(with: item)
        }
        catch
        {
            Logger.error("Error loading asset: \(error)")
        }
    }

    func reloadComposition() async
    {
        guard let url = currentVideoURL else { return }
        await loadVideoFromURL(url)
    }

    func currentPlayer() -> AVPlayer?
    {
        player
    }

    private func setupPlayer(with item: AVPlayerItem)
    {
        player = AVPlayer(playerItem: item)

        if let observer = observer
        {
            NotificationCenter.default.removeObserver(observer)
        }

        observer = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        )
        { [weak self] _ in
            self?.player?.seek(to: .zero)
            self?.player?.play()
        }

        player?.play()
    }

    private func makeVideoComposition(for asset: AVAsset) async -> AVVideoComposition?
    {
        do
        {
            return try await AVVideoComposition.videoComposition(
                with: asset,
                applyingCIFiltersWithHandler: { [weak self] request in
                    let sourceExtent = request.sourceImage.extent
                    var image = request.sourceImage.clampedToExtent()
                    self?.filters.forEach { filterClosure in image = filterClosure(image, sourceExtent) }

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
