import SwiftUI
import PhotosUI
import UIKit

@MainActor
struct AddVisitView: View {
    @Environment(\.dismiss) private var dismiss
    let repository: any VisitRepositoryProtocol
    @State private var model = AddVisitViewModel()
    let onSave: () -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section("Shop") {
                    TextField("Shop name", text: $model.shop)
                    Picker("Outcome", selection: $model.outcome) {
                        Text("Select").tag(nil as Outcome?)
                        ForEach(Outcome.allCases, id: \.self) { Text($0.rawValue).tag(Optional($0)) }
                    }
                }
                Section("Notes") {
                    TextField("Add details (optional)", text: $model.note, axis: .vertical).lineLimit(3...8)
                }
                Section {
                    if let data = model.photo, let image = UIImage(data: data) {
                        Image(uiImage: image).resizable().scaledToFit()
                        Button("Remove photo", role: .destructive) { model.photo = nil; model.item = nil }
                    } else {
                        PhotoSourceView(model: model)
                    }
                } footer: { Text("Saved on this phone first. Sync resumes when online.") }
                if let error = model.error { Text(error).foregroundStyle(.red) }
            }
            .navigationTitle("Log visit").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if model.save(using: repository) { onSave(); dismiss() }
                    }.disabled(!model.valid)
                }
            }
            .onChange(of: model.item) { _, selection in
                guard let selection else { return }
                model.loadPhoto(selection)
            }
        }
    }
}
