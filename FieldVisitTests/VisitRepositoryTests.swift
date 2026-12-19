import Foundation
import SwiftData
import Testing
@testable import FieldVisit

@MainActor
struct VisitRepositoryTests {
    @Test func pendingReturnsOnlyUnsyncedVisitsOldestFirst() throws {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: Visit.self, configurations: configuration)
        let writer = VisitRepository(context: ModelContext(container))
        let recent = Visit(shop: "Recent", outcome: .closed, note: "")
        let older = Visit(shop: "Earlier", outcome: .closed, note: "Retry")
        older.created = recent.created.addingTimeInterval(-172_800)
        older.failures = 1
        older.nextAttempt = recent.created.addingTimeInterval(300)
        let sent = Visit(shop: "Sent", outcome: .closed, note: "")
        sent.syncedAt = recent.created

        try writer.save(recent)
        try writer.save(sent)
        try writer.save(older)

        let reader = VisitRepository(context: ModelContext(container))
        let queue = try reader.pending()
        #expect(queue.map(\.id) == [older.id, recent.id])
    }
}
