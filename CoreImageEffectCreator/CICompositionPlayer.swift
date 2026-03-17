import AVFoundation
import CoreImage
import CoreMedia
import Foundation

actor CICompositionPlayerEngine
{
    typealias FilterClosure = @Sendable (_ image: CIImage, _ sourceExtent: CGRect, _ compositionTime: CMTime) -> CIImage

    private var filters: [FilterClosure] = []
    private var currentVideoURL: URL?
    private var onPlayerItemReady: (@MainActor @Sendable (AVPlayerItem) -> Void)?

    func setFilters(_ updatedFilters: [FilterClosure])
    {
        filters = updatedFilters
    }

    func setOnPlayerItemReady(_ callback: (@MainActor @Sendable (AVPlayerItem) -> Void)?)
    {
        onPlayerItemReady = callback
    }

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

            let filterClosures = filters
            let item = await MainActor.run { AVPlayerItem(asset: composition) }
            if let videoComposition = await makeVideoComposition(
                for: asset,
                filterClosures: filterClosures
            )
            {
                await MainActor.run
                {
                    item.videoComposition = videoComposition
                }
            }

            if let onPlayerItemReady = onPlayerItemReady
            {
                await onPlayerItemReady(item)
            }
        }
        catch
        {
            Logger.error("Error loading asset: \(error)")
        }
    }

    func reloadComposition() async
    {
        if let url = currentVideoURL
        {
            await loadVideoFromURL(url)
        }
    }

    private func makeVideoComposition(
        for asset: AVAsset,
        filterClosures: [FilterClosure]
    ) async -> AVVideoComposition?
    {
        do
        {
            return try await AVVideoComposition.videoComposition(
                with: asset,
                applyingCIFiltersWithHandler: { request in
                    let sourceExtent = request.sourceImage.extent
                    let compositionTime = request.compositionTime
                    var image = request.sourceImage.clampedToExtent()
                    filterClosures.forEach { filterClosure in image = filterClosure(image, sourceExtent, compositionTime) }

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
