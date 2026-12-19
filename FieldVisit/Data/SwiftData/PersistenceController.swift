import SwiftData

@MainActor
enum PersistenceController {
    static func makeContainer() throws -> ModelContainer {
        try ModelContainer(for: Visit.self)
    }
}
