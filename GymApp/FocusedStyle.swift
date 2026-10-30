import SwiftUI

extension Color {
    static let focusedAccent = Color(red: 0.72, green: 0.95, blue: 0.24)
    static let focusedSecondaryText = Color.white.opacity(0.62)
    static let focusedSurface = Color.white.opacity(0.07)
}

struct FocusedSection<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title.uppercased())
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color.focusedSecondaryText)
                .tracking(1.1)
            content
        }
    }
}

struct FocusedCard<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(16)
            .background(Color.focusedSurface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

extension ShapeStyle where Self == Color {
    static var focusedAccent: Color { Color.focusedAccent }
    static var focusedSecondaryText: Color { Color.focusedSecondaryText }
}

struct AccentButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline.weight(.semibold))
            .foregroundStyle(.black)
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(Color.focusedAccent.opacity(configuration.isPressed ? 0.72 : 1), in: Capsule())
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
    }
}
