import Foundation

enum Outcome: String, Codable, CaseIterable {
    case successful = "Successful", closed = "Shop closed", followUp = "Follow-up required", unsuccessful = "Unsuccessful"
}
