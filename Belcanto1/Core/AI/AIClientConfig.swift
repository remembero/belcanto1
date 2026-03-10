import Foundation

enum AIClientConfig {
    static var apiKey: String? {
        ProcessInfo.processInfo.environment["BELCANTO_AI_API_KEY"]
    }

    static var apiBaseURL: String {
        ProcessInfo.processInfo.environment["BELCANTO_AI_BASE_URL"] ?? "https://api.openai.com"
    }

    static var useMock: Bool {
        apiKey == nil
    }
}
