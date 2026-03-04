import Foundation

final class DeepLTranslationEngine: TranslationEngine {
    let name = "DeepL"

    private let apiKey: String
    private let useFreeAPI: Bool
    private let session: URLSession

    private var baseURL: String {
        useFreeAPI
            ? "https://api-free.deepl.com/v2/translate"
            : "https://api.deepl.com/v2/translate"
    }

    init(apiKey: String, useFreeAPI: Bool = true) {
        self.apiKey = apiKey
        self.useFreeAPI = useFreeAPI

        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 10
        self.session = URLSession(configuration: config)
    }

    func translate(_ request: TranslationRequest) async throws -> TranslationResponse {
        guard !apiKey.isEmpty else { throw TranslationError.apiKeyMissing }

        var urlComponents = URLComponents(string: baseURL)!
        urlComponents.queryItems = [
            URLQueryItem(name: "text", value: request.text),
            URLQueryItem(name: "target_lang", value: mapLanguageCode(request.targetLanguage)),
        ]

        if !request.sourceLanguage.isEmpty {
            urlComponents.queryItems?.append(
                URLQueryItem(name: "source_lang", value: mapLanguageCode(request.sourceLanguage))
            )
        }

        var urlRequest = URLRequest(url: urlComponents.url!)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("DeepL-Auth-Key \(apiKey)", forHTTPHeaderField: "Authorization")
        urlRequest.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        let body = urlComponents.query ?? ""
        urlRequest.httpBody = body.data(using: .utf8)
        urlRequest.url = URL(string: baseURL)

        let (data, response) = try await session.data(for: urlRequest)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw TranslationError.networkError("Invalid response")
        }

        if httpResponse.statusCode == 429 {
            throw TranslationError.rateLimited
        }

        guard httpResponse.statusCode == 200 else {
            let body = String(data: data, encoding: .utf8) ?? "unknown"
            throw TranslationError.translationFailed("HTTP \(httpResponse.statusCode): \(body)")
        }

        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        guard let translations = json?["translations"] as? [[String: Any]],
              let firstTranslation = translations.first,
              let translatedText = firstTranslation["text"] as? String else {
            throw TranslationError.translationFailed("Unexpected response format")
        }

        return TranslationResponse(
            originalText: request.text,
            translatedText: translatedText,
            sourceLanguage: request.sourceLanguage,
            targetLanguage: request.targetLanguage
        )
    }

    private func mapLanguageCode(_ code: String) -> String {
        let mapping: [String: String] = [
            "zh": "ZH", "zh-CN": "ZH", "zh-Hans": "ZH",
            "en": "EN", "en-US": "EN-US", "en-GB": "EN-GB",
            "ja": "JA", "ko": "KO",
            "de": "DE", "fr": "FR", "es": "ES",
            "pt": "PT-PT", "pt-BR": "PT-BR",
            "it": "IT", "nl": "NL", "pl": "PL",
            "ru": "RU",
        ]
        return mapping[code] ?? code.uppercased()
    }
}
