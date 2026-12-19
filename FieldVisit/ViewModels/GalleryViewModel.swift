import Combine
import Photos
import UIKit

@MainActor
final class GalleryViewModel: ObservableObject {
    @Published private(set) var assets: PHFetchResult<PHAsset>?
    @Published private(set) var limited = false
    @Published private(set) var loading = false
    @Published private(set) var error: String?
    private var request: PHImageRequestID?
    private var token: UUID?

    func reload() {
        let access = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        limited = access == .limited
        guard limited || access == .authorized else {
            cancel()
            assets = nil
            return
        }
        let options = PHFetchOptions()
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        assets = PHAsset.fetchAssets(with: .image, options: options)
    }

    func cancel() {
        token = nil
        if let request { PHImageManager.default().cancelImageRequest(request) }
        request = nil
        loading = false
    }

    func load(_ asset: PHAsset, select: @escaping (UIImage) -> Void) {
        guard !loading else { return }
        loading = true
        error = nil
        let id = UUID()
        token = id
        let options = PHImageRequestOptions()
        options.deliveryMode = .highQualityFormat
        options.isNetworkAccessAllowed = true
        request = PHImageManager.default().requestImage(
            for: asset, targetSize: CGSize(width: 1600, height: 1600),
            contentMode: .aspectFit, options: options
        ) { [weak self] result, _ in
            Task { @MainActor in
                guard let self, self.token == id else { return }
                self.token = nil
                self.request = nil
                self.loading = false
                if let result { select(result) }
                else { self.error = "Couldn’t load this photo. Try a photo stored on this phone." }
            }
        }
    }
}
