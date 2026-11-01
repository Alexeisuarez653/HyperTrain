import Foundation

enum AppLanguage: String, CaseIterable, Identifiable, Sendable {
    case spanish = "es"
    case english = "en"

    static let preferenceKey = "preferredAppLanguage"
    static let defaultLanguage: AppLanguage = .spanish

    var id: String { rawValue }

    var localeIdentifier: String {
        switch self {
        case .spanish: "es-AR"
        case .english: "en"
        }
    }

    var localizedNameKey: String {
        switch self {
        case .spanish: "Spanish"
        case .english: "English"
        }
    }

    static func resolve(_ languageCode: String?) -> AppLanguage {
        guard let languageCode, let language = AppLanguage(rawValue: languageCode) else {
            return .defaultLanguage
        }
        return language
    }
}
