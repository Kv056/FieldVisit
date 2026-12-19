@MainActor
protocol VisitRepositoryProtocol {
    func save(_ visit: Visit) throws
    func commit() throws
    func pending() throws -> [Visit]
}
