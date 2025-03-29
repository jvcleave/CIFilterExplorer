import Foundation
import AVFoundation
import CoreImage

@MainActor
class CICompositionPlayer: ObservableObject {
    @Published var playerItem: AVPlayerItem?
    private var player: AVPlayer?
    private var observer: Any?
    
    var filters: [(CIImage) -> CIImage] = []
    
    
    func loadVideo(from url: URL) async {
        let asset = AVURLAsset(url: url)
        
        do {
            let videoTracks = try await asset.loadTracks(withMediaType: .video)
            guard let assetTrack = videoTracks.first else {
                print("No video tracks found.")
                return
            }
            
            let duration = try await asset.load(.duration)
            
            let composition = AVMutableComposition()
            guard let videoTrack = composition.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid) else {
                print("Failed to create mutable video track.")
                return
            }
            
            try videoTrack.insertTimeRange(CMTimeRange(start: .zero, duration: duration), of: assetTrack, at: .zero)
            
            let item = AVPlayerItem(asset: composition)
            if let videoComposition = await makeVideoComposition(for: asset) {
                item.videoComposition = videoComposition
            }
            
            self.playerItem = item
            setupPlayer(with: item)
            
        } catch {
            print("Error loading asset: \(error)")
        }
    }
    
    private func setupPlayer(with item: AVPlayerItem) {
        player = AVPlayer(playerItem: item)
        
        // Remove any previous observers
        if let observer = observer {
            NotificationCenter.default.removeObserver(observer)
        }
        
        observer = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak self] _ in
            self?.player?.seek(to: .zero)
            self?.player?.play()
        }
        
        player?.play()
    }
    
    func currentPlayer() -> AVPlayer? {
        player
    }
    
    private func makeVideoComposition(for asset: AVAsset) async -> AVVideoComposition? {
        do {
            return try await AVVideoComposition.videoComposition(
                with: asset,
                applyingCIFiltersWithHandler: { [weak self] request in
                    var image = request.sourceImage.clampedToExtent()
                    self?.filters.forEach { image = $0(image) }
                    
                    //Crop to original video frame
                    let cropped = image.cropped(to: request.sourceImage.extent)
                    FrameStore.shared.lastFrame = cropped
                    
                    request.finish(with: cropped, context: nil)
                }
            )
        } catch {
            print("Failed to create video composition: \(error)")
            return nil
        }
    }

  
}
