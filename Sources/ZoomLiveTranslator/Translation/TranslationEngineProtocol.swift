import Foundation

struct TranslationRequest {
    let text: String
    let sourceLanguage: String
    let targetLanguage: String
}

struct TranslationResponse {
    let originalText: String
    let translatedText: String
    let sourceLanguage: String
    let targetLanguage: String
}

protocol TranslationEngine: AnyObject {
    var name: String { get }
    func translate(_ request: TranslationRequest) async throws -> TranslationResponse
}

enum TranslationError: LocalizedError {
    case apiKeyMissing
    case networkError(String)
    case rateLimited
    case unsupportedLanguagePair(String, String)
    case translationFailed(String)

    var errorDescription: String? {
        switch self {
        case .apiKeyMissing:
            return "API key is not configured."
        case .networkError(let detail):
            return "Network error: \(detail)"
        case .rateLimited:
            return "Translation API rate limit exceeded. Please wait."
        case .unsupportedLanguagePair(let from, let to):
            return "Unsupported language pair: \(from) -> \(to)"
        case .translationFailed(let detail):
            return "Translation failed: \(detail)"
        }
    }
}
