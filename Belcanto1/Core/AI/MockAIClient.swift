import Foundation

struct MockAIClient: AIClientProtocol {
    func send(message: String) async throws -> String {
        try await Task.sleep(nanoseconds: 500_000_000)
        return "네, \"\(message)\"에 대해 생각해 보셨군요. 기록해 두었습니다."
    }
}
