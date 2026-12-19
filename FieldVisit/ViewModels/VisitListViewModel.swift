import Foundation
import Observation

@MainActor
@Observable final class VisitListViewModel {
    var now = Date()
    var adding = false

    func today(from visits: [Visit]) -> [Visit] {
        visits.filter { Calendar.current.isDate($0.created, inSameDayAs: now) }
    }

    func syncedCount(in visits: [Visit]) -> Int {
        visits.filter { $0.syncedAt != nil }.count
    }
}
