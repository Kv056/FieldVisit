import Foundation
import SwiftData
import Testing
@testable import FieldVisit

@MainActor
private final class Stub: Endpoint {
    var calls = [UUID]()
    func upload(_ visit: Visit) async throws {
        calls.append(visit.id)
        if calls.count == 1 { throw URLError(.timedOut) }
    }
}

@MainActor
struct SyncTests {
    @Test func retrySurvivesContextChange() async throws {
        let container = try ModelContainer(for: Visit.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let first = VisitRepository(context: ModelContext(container))
        let visit = Visit(shop: "Corner", outcome: .closed, note: "Return tomorrow")
        first.context.insert(visit)
        try first.commit()
        let stub = Stub()
        let before = Date()
        try await SyncManager(repository: first, endpoint: stub).attempt(visit)
        let second = VisitRepository(context: ModelContext(container))
        let queued = try second.pending()
        let recovered = try #require(queued.first)
        #expect(recovered.failures == 1)
        #expect(recovered.nextAttempt >= before.addingTimeInterval(5))
        let manager = SyncManager(repository: second, endpoint: stub)
        try await manager.attempt(recovered)
        try await manager.attempt(recovered)
        #expect(stub.calls == [visit.id, visit.id])
        #expect(try second.pending().isEmpty)
    }

    @Test func backoffIsCapped() {
        #expect(SyncManager.delay(1) == 5)
        #expect(SyncManager.delay(2) == 10)
        #expect(SyncManager.delay(9) == 300)
    }
}
