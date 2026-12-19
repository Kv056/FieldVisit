import Foundation
import Combine

@MainActor
final class SyncManager: ObservableObject {
    @Published private(set) var online: Bool?
    @Published private(set) var uploading: UUID?
    @Published var issue: String?
    private let repository: any VisitRepositoryProtocol
    private let endpoint: any Endpoint
    private let monitor = NetworkMonitor()
    private var busy = false
    private var forced = Set<UUID>()
    private var wakeup: Task<Void, Never>?

    init(repository: any VisitRepositoryProtocol, endpoint: any Endpoint) {
        self.repository = repository
        self.endpoint = endpoint
    }

    private var started = false

    func start() {
        guard !started else { return }
        started = true
        monitor.start { [weak self] connected in
            self?.online = connected
            if connected { Task { await self?.drain() } }
        }
    }

    static func delay(_ failures: Int) -> Double {
        min(300, 5 * pow(2.0, Double(max(0, failures - 1))))
    }

    func refresh(_ id: UUID? = nil) async {
        if let id { forced.insert(id) }
        await drain()
    }

    private func drain() async {
        guard online == true, !busy else { return }
        busy = true
        defer { busy = false }
        wakeup?.cancel()
        do {
            while online == true {
                let queue = try repository.pending()
                issue = nil
                guard let visit = queue.first(where: {
                    forced.contains($0.id) || $0.nextAttempt <= Date()
                }) else {
                    if let next = queue.map(\.nextAttempt).min() {
                        schedule(after: max(0.1, next.timeIntervalSinceNow))
                    }
                    return
                }
                forced.remove(visit.id)
                try await attempt(visit)
            }
        } catch {
            issue = "Couldn’t update the local sync queue. Retrying shortly."
            schedule(after: 10)
        }
    }

    private func schedule(after seconds: Double) {
        wakeup = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(seconds)) }
            catch { return }
            await self?.drain()
        }
    }

    func attempt(_ visit: Visit) async throws {
        guard visit.syncedAt == nil, uploading == nil else { return }
        uploading = visit.id
        defer { uploading = nil }
        do {
            try await endpoint.upload(visit)
            visit.syncedAt = Date()
        } catch {
            visit.failures += 1
            visit.nextAttempt = Date().addingTimeInterval(Self.delay(visit.failures))
        }
        try repository.commit()
    }
}
