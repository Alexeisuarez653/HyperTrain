import SwiftUI

extension Color {
    static let focusedAccent = Color(red: 0.72, green: 0.95, blue: 0.24)
    static let focusedSecondaryText = Color.white.opacity(0.62)
    static let focusedSurface = Color.white.opacity(0.07)
}

enum FocusedMotion {
    static func feedback(reduceMotion: Bool) -> Animation {
        .easeOut(duration: reduceMotion ? 0.12 : 0.16)
    }

    static func layout(reduceMotion: Bool) -> Animation {
        .easeInOut(duration: reduceMotion ? 0.14 : 0.24)
    }

    static func verticalRow(reduceMotion: Bool) -> AnyTransition {
        guard !reduceMotion else { return .opacity }
        return .asymmetric(
            insertion: .opacity.combined(with: .offset(y: 6)),
            removal: .opacity.combined(with: .offset(y: -4))
        )
    }

    static func monthChange(forward: Bool, reduceMotion: Bool) -> AnyTransition {
        guard !reduceMotion else { return .opacity }
        let direction: CGFloat = forward ? 1 : -1
        return .asymmetric(
            insertion: .opacity.combined(with: .offset(x: direction * 14)),
            removal: .opacity.combined(with: .offset(x: direction * -14))
        )
    }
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
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline.weight(.semibold))
            .foregroundStyle(.black)
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(Color.focusedAccent.opacity(configuration.isPressed ? 0.72 : 1), in: Capsule())
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.98 : 1)
            .animation(
                FocusedMotion.feedback(reduceMotion: reduceMotion),
                value: configuration.isPressed
            )
    }
}
