@MainActor
protocol Endpoint {
    func upload(_ visit: Visit) async throws
}
