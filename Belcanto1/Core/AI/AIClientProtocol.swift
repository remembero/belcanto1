import Foundation

protocol AIClientProtocol: Sendable {
    func send(message: String) async throws -> String
}
