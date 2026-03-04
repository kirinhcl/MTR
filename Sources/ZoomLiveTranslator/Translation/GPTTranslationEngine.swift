import Foundation

final class GPTTranslationEngine: TranslationEngine {
    let name = "GPT"

    private let apiKey: String
    private let model: String
    private let session: URLSession
    private var contextHistory: [String] = []
    private let maxContextSentences = 10

    init(apiKey: String, model: String = "gpt-4o-mini") {
        self.apiKey = apiKey
        self.model = model

        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 15
        self.session = URLSession(configuration: config)
    }

    func translate(_ request: TranslationRequest) async throws -> TranslationResponse {
        guard !apiKey.isEmpty else { throw TranslationError.apiKeyMissing }

        contextHistory.append(request.text)
        if contextHistory.count > maxContextSentences {
            contextHistory.removeFirst()
        }

        let contextBlock = contextHistory.dropLast().enumerated().map { "[\($0.offset + 1)] \($0.element)" }.joined(separator: "\n")
        let userMessage: String
        if contextBlock.isEmpty {
            userMessage = "Translate:\n\(request.text)"
        } else {
            userMessage = "Context (previous sentences):\n\(contextBlock)\n\nTranslate this latest sentence:\n\(request.text)"
        }

        let langNames = [
            "zh": "Chinese", "en": "English", "ja": "Japanese", "ko": "Korean",
            "de": "German", "fr": "French", "es": "Spanish", "ru": "Russian",
        ]
        let sourceName = langNames[request.sourceLanguage] ?? request.sourceLanguage
        let targetName = langNames[request.targetLanguage] ?? request.targetLanguage

        let body: [String: Any] = [
            "model": model,
            "temperature": 0.3,
            "max_tokens": 500,
            "messages": [
                [
                    "role": "system",
                    "content": "You are a real-time meeting translator. Translate from \(sourceName) to \(targetName). Keep translations natural and concise. Output ONLY the translation, nothing else."
                ],
                [
                    "role": "user",
                    "content": userMessage
                ]
            ]
        ]

        var urlRequest = URLRequest(url: URL(string: "https://api.openai.com/v1/chat/completions")!)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await session.data(for: urlRequest)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw TranslationError.networkError("Invalid response")
        }

        if httpResponse.statusCode == 429 {
            throw TranslationError.rateLimited
        }

        guard httpResponse.statusCode == 200 else {
            let responseBody = String(data: data, encoding: .utf8) ?? "unknown"
            throw TranslationError.translationFailed("HTTP \(httpResponse.statusCode): \(responseBody)")
        }

        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        guard let choices = json?["choices"] as? [[String: Any]],
              let message = choices.first?["message"] as? [String: Any],
              let content = message["content"] as? String else {
            throw TranslationError.translationFailed("Unexpected response format")
        }

        return TranslationResponse(
            originalText: request.text,
            translatedText: content.trimmingCharacters(in: .whitespacesAndNewlines),
            sourceLanguage: request.sourceLanguage,
            targetLanguage: request.targetLanguage
        )
    }
}
