import SwiftUI
import PhotosUI
import UIKit

struct PhotoSourceView: View {
    @Bindable var model: AddVisitViewModel
    @Environment(\.openURL) private var openURL
    @State private var choosing = false
    @State private var single = false

    var body: some View {
        Button { choosing = true } label: {
            Label("Add shop photo", systemImage: "camera")
        }
        .disabled(model.loading)
        .confirmationDialog("Add shop photo", isPresented: $choosing) {
            Button("Take photo") { Task { await model.openCamera() } }
            Button("Browse gallery") { Task { await model.openGallery() } }
            Button("Choose one photo") { single = true }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Choose one photo uses the system picker without granting gallery access.")
        }
        .photosPicker(isPresented: $single, selection: $model.item, matching: .images)
        .fullScreenCover(isPresented: $model.cameraPresented) {
            CameraView { image in
                model.cameraPresented = false
                if let image { model.attach(image) }
            }.ignoresSafeArea()
        }
        .sheet(isPresented: $model.galleryPresented) {
            GalleryView { image in
                model.galleryPresented = false
                model.attach(image)
            }
        }
        .alert("Access unavailable", isPresented: Binding(
            get: { model.accessMessage != nil },
            set: { if !$0 { model.accessMessage = nil } }
        )) {
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
            Button("Cancel", role: .cancel) {}
        } message: { Text(model.accessMessage ?? "") }
        if model.loading { ProgressView("Preparing photo") }
    }
}
