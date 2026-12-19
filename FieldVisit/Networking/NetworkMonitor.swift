import Dispatch
import Network

@MainActor
final class NetworkMonitor {
    private let monitor = NWPathMonitor()

    func start(onChange: @escaping @MainActor @Sendable (Bool) -> Void) {
        monitor.pathUpdateHandler = { path in
            let connected = path.status == .satisfied
            Task { @MainActor in onChange(connected) }
        }
        monitor.start(queue: DispatchQueue(label: "FieldVisit.connectivity"))
    }

    deinit { monitor.cancel() }
}
