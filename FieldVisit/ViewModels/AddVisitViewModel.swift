import Foundation
import Observation
import PhotosUI
import SwiftUI
import UIKit
import Photos
import AVFoundation

@MainActor
@Observable final class AddVisitViewModel {
    var shop = ""
    var outcome: Outcome?
    var note = ""
    var photo: Data?
    var error: String?
    var loading = false
    var saved = false
    var name: String { shop.trimmingCharacters(in: .whitespacesAndNewlines) }
    var valid: Bool { !name.isEmpty && outcome != nil && !loading && !saved }

    func save(using repository: any VisitRepositoryProtocol) -> Bool {
        guard valid, let outcome else { return false }
        do {
            try repository.save(Visit(shop: name, outcome: outcome, note: note, photo: photo))
            saved = true
            return true
        } catch {
            self.error = "Visit wasn’t saved. \(error.localizedDescription)"
            return false
        }
    }

    var item: PhotosPickerItem?
    var cameraPresented = false
    var galleryPresented = false
    var accessMessage: String?

    func openCamera() async {
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
            error = "Camera unavailable. Choose a photo from the gallery instead."
            return
        }
        if await AVCaptureDevice.requestAccess(for: .video) {
            error = nil
            cameraPresented = true
        } else {
            accessMessage = "Camera access is off. Check Settings or choose an existing photo."
        }
    }

    func openGallery() async {
        switch await PHPhotoLibrary.requestAuthorization(for: .readWrite) {
        case .authorized, .limited:
            error = nil
            galleryPresented = true
        default:
            accessMessage = "Gallery access is off. Check Settings or use Choose one photo to share a single image."
        }
    }

    func attach(_ image: UIImage) {
        loading = true
        error = nil
        Task {
            defer { loading = false }
            await compress(image)
        }
    }

    private func compress(_ image: UIImage) async {
        let size = CGSize(width: 1600, height: 1600)
        let thumbnail = await image.byPreparingThumbnail(ofSize: size)
        photo = (thumbnail ?? image).jpegData(compressionQuality: 0.8)
        if photo == nil { error = "Couldn’t prepare photo. Try another image." }
    }

    func loadPhoto(_ selection: PhotosPickerItem) {
        loading = true
        error = nil
        Task {
            defer { loading = false }
            guard let data = try? await selection.loadTransferable(type: Data.self),
                  let image = UIImage(data: data) else {
                error = "Couldn’t load photo. Please select another."
                item = nil
                return
            }
            await compress(image)
            item = nil
        }
    }
}
