import Foundation
import SwiftData

@MainActor
struct VisitRepository: VisitRepositoryProtocol {
    let context: ModelContext

    func save(_ visit: Visit) throws {
        context.insert(visit)
        try commit()
    }

    func commit() throws {
        do { try context.save() }
        catch {
            context.rollback()
            throw error
        }
    }

    func pending() throws -> [Visit] {
        let unsynced = #Predicate<Visit> { visit in
            visit.syncedAt == nil
        }
        let oldestFirst = SortDescriptor<Visit>(\Visit.created, order: .forward)
        let descriptor = FetchDescriptor<Visit>(predicate: unsynced, sortBy: [oldestFirst])
        return try context.fetch(descriptor)
    }
}
