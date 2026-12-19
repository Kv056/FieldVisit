import SwiftUI
import SwiftData

@main
@MainActor
struct FieldVisitApp: App {
    private let store = Result { try PersistenceController.makeContainer() }
    var body: some Scene {
        WindowGroup {
            switch store {
            case .success(let container):
                let repository = VisitRepository(context: container.mainContext)
                VisitListView(repository: repository).modelContainer(container)
            case .failure(let error):
                ContentUnavailableView("Cannot open visits", systemImage: "externaldrive.badge.exclamationmark",
                                       description: Text(error.localizedDescription))
            }
        }
    }
}
