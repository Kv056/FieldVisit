import Foundation
import SwiftData

@Model
final class Visit {
    @Attribute(.unique) var id: UUID
    var shop: String
    var outcome: Outcome
    var note: String
    var created: Date
    @Attribute(.externalStorage) var photo: Data?
    var failures = 0
    var nextAttempt = Date.distantPast
    var syncedAt: Date?

    init(shop: String, outcome: Outcome, note: String, photo: Data? = nil) {
        id = UUID()
        created = Date()
        self.shop = shop
        self.outcome = outcome
        self.note = note
        self.photo = photo
    }
}
