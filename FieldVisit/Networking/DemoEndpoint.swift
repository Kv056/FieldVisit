import Foundation

@MainActor
final class DemoEndpoint: Endpoint {
    private var accepted = Set<UUID>()

    func upload(_ visit: Visit) async throws {
        try await Task.sleep(for: .milliseconds(500))
        if accepted.contains(visit.id) { return }
        // Exercise the retry path once per new visit.
        if visit.failures == 0 { throw URLError(.timedOut) }
        accepted.insert(visit.id)
    }
}
