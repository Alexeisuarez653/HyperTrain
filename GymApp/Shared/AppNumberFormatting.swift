import Foundation

enum AppNumberFormatting {
    static let decimalLocale = Locale(identifier: "en-US")

    static func decimalWeight(_ value: Double, maximumFractionDigits: Int = 2) -> String {
        value.formatted(
            .number
                .precision(.fractionLength(0...maximumFractionDigits))
                .grouping(.never)
                .locale(decimalLocale)
        )
    }

    static func normalizeDecimalInput(_ value: String) -> String {
        value.replacingOccurrences(of: ",", with: ".")
    }
}
