import SwiftUI
import Photos
import UIKit

struct GalleryView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    @StateObject private var model = GalleryViewModel()
    let select: (UIImage) -> Void

    var body: some View {
        NavigationStack {
            VStack {
                if model.limited {
                    Text("Showing permitted photos only. Use Choose one photo for another image.")
                        .font(.footnote).padding(.horizontal)
                }
                if let assets = model.assets, assets.count > 0 {
                    ScrollView {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 105), spacing: 3)], spacing: 3) {
                            ForEach(0..<assets.count, id: \.self) { index in
                                let asset = assets.object(at: index)
                                Button { model.load(asset, select: select) } label: {
                                    GalleryThumbnail(asset: asset)
                                }
                                .accessibilityLabel("Photo \(index + 1)")
                                .id(asset.localIdentifier)
                            }
                        }
                    }.disabled(model.loading)
                } else {
                    ContentUnavailableView("No photos available", systemImage: "photo")
                }
                if model.loading { ProgressView("Loading photo") }
                if let error = model.error { Text(error).foregroundStyle(.red).padding() }
            }
            .navigationTitle("Gallery")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { model.cancel(); dismiss() }
                }
            }
            .onAppear { model.reload() }
            .onDisappear { model.cancel() }
            .onChange(of: phase) { _, value in
                if value == .active { model.reload() }
            }
        }
    }
}

private struct GalleryThumbnail: View {
    let asset: PHAsset
    @State private var image: UIImage?
    @State private var request: PHImageRequestID?

    var body: some View {
        Color.secondary.opacity(0.12).aspectRatio(1, contentMode: .fit)
            .overlay {
                if let image { Image(uiImage: image).resizable().scaledToFill() }
                else { Image(systemName: "icloud") }
            }
            .clipped()
            .onAppear {
                request = PHImageManager.default().requestImage(
                    for: asset, targetSize: CGSize(width: 320, height: 320),
                    contentMode: .aspectFill, options: nil
                ) { result, _ in
                    if let result { Task { @MainActor in image = result } }
                }
            }
            .onDisappear {
                if let request { PHImageManager.default().cancelImageRequest(request) }
                image = nil
            }
    }
}
