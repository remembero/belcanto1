import Foundation

struct OpenAIClient: AIClientProtocol {
    func send(message: String) async throws -> String {
        guard let key = AIClientConfig.apiKey, !key.isEmpty else {
            return "API 키를 설정해 주세요. (BELCANTO_AI_API_KEY)"
        }
        guard let url = URL(string: "\(AIClientConfig.apiBaseURL)/v1/chat/completions") else {
            throw URLError(.badURL)
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let body: [String: Any] = [
            "model": "gpt-4o-mini",
            "messages": [["role": "user", "content": message]],
            "max_tokens": 1024
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            if let err = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                return (err["error"] as? [String: Any])?["message"] as? String ?? "API 오류"
            }
            return "API 요청 실패"
        }
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choices = json["choices"] as? [[String: Any]],
              let first = choices.first,
              let messageObj = first["message"] as? [String: Any],
              let content = messageObj["content"] as? String else {
            return "응답 파싱 실패"
        }
        return content.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
