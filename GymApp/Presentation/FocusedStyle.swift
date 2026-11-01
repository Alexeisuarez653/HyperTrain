import SwiftUI

extension Color {
    static let focusedAccent = Color(red: 0.72, green: 0.95, blue: 0.24)
    static let focusedSecondaryText = Color.white.opacity(0.62)
    static let focusedSurface = Color.white.opacity(0.07)
}

struct FocusedSection<Content: View>: View {
    private let title: Text
    private let content: Content

    init(title: String, @ViewBuilder content: () -> Content) {
        self.title = Text(LocalizedStringKey(title))
        self.content = content()
    }

    init(title: Text, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            title
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color.focusedSecondaryText)
                .textCase(.uppercase)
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

private struct NavigationScrollFade: ViewModifier {
    func body(content: Content) -> some View {
        let surface = Color(uiColor: .systemBackground)
        return content
            .toolbarBackground(
                LinearGradient(
                    stops: [
                        Gradient.Stop(color: surface, location: 0),
                        Gradient.Stop(color: surface.opacity(0.9), location: 0.55),
                        Gradient.Stop(color: surface.opacity(0), location: 1)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                ),
                for: .navigationBar
            )
            .toolbarBackground(.visible, for: .navigationBar)
    }
}

extension View {
    func fadingScrollEdgeNavigationBar() -> some View {
        modifier(NavigationScrollFade())
    }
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
