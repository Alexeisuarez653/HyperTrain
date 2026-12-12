import SwiftUI
import UIKit

struct WorkoutMotivationView: View {
    let phrase: String
    let onContinue: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(spacing: 30) {
            Image(systemName: "figure.strengthtraining.traditional")
                .font(.system(size: 76, weight: .semibold))
                .foregroundStyle(.focusedAccent)
                .accessibilityHidden(true)

            VStack(spacing: 12) {
                TypewritingAnimationText(
                    text: String(localized: "Ready to train?", locale: locale),
                    accessibilityIdentifier: "motivation.readyToTrain"
                )
                TypewriterText(text: phrase, characterDelay: 34_000_000)
                    .accessibilityIdentifier("motivation.startPhrase")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.focusedSecondaryText)
                    .multilineTextAlignment(.center)
            }

            Button {
                playStartHaptics()
                onContinue()
            } label: {
                Text("Begin workout")
            }
            .buttonStyle(AccentButtonStyle())
                .accessibilityIdentifier("motivation.beginWorkout")
                .frame(maxWidth: 240)
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.ignoresSafeArea())
        .preferredColorScheme(.dark)
        .accessibilityLabel("Ready to train. \(phrase)")
    }

    private func playStartHaptics() {
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.prepare()
        generator.impactOccurred(intensity: 0.7)
    }
}

private extension TypewritingAnimationPhase {
    var animation: Animation {
        switch animationStep {
        case .typing, .erasing:
            .easeInOut(duration: TypewritingAnimationPhase.typingDuration)
        case .cursorBlink:
            .easeInOut(duration: TypewritingAnimationPhase.cursorBlinkDuration)
        case .pause:
            .easeInOut(duration: TypewritingAnimationPhase.pauseDuration)
        }
    }
}

private struct TypewritingAnimationText: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let text: String
    let accessibilityIdentifier: String

    @ViewBuilder
    var body: some View {
        if reduceMotion {
            title(
                visibleText: text,
                cursorVisible: false
            )
        } else {
            PhaseAnimator(TypewritingAnimationPhase.sequence(forCharacterCount: text.count)) { phase in
                let visibleText = String(text.prefix(phase.visibleCharacterCount))
                title(
                    visibleText: visibleText,
                    cursorVisible: phase.cursorVisible
                )
            } animation: { phase in
                phase.animation
            }
        }
    }

    private func title(
        visibleText: String,
        cursorVisible: Bool
    ) -> some View {
        ZStack {
            Text(text)
                .hidden()
                .accessibilityHidden(true)

            (Text(visibleText).foregroundColor(.white) + Text(cursorVisible ? "▏" : "").foregroundColor(.focusedAccent))
                .contentTransition(.identity)
                .accessibilityHidden(true)
        }
        .font(.system(.largeTitle, design: .monospaced, weight: .bold))
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(text)
        .accessibilityIdentifier(accessibilityIdentifier)
    }
}

struct WorkoutCompletionView: View {
    let phrase: String
    let summary: WorkoutSessionSummary
    let onDone: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale
    @State private var visiblePath: CGFloat = 0
    @State private var showingSummary = false
    private let gradient = AngularGradient(
        colors: [
            Color(red: 1.0, green: 0.69, blue: 0.25),
            Color(red: 0.96, green: 0.42, blue: 0.31),
            Color(red: 0.75, green: 0.43, blue: 0.72),
            Color(red: 0.72, green: 0.95, blue: 0.30),
            Color(red: 1.0, green: 0.69, blue: 0.25)
        ],
        center: .center
    )

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                ZStack {
                    ThumbUpOutlineShape()
                        .fill(gradient.opacity(0.12))
                        .opacity(visiblePath)

                    ThumbUpOutlineShape()
                        .trim(from: 0, to: visiblePath)
                        .stroke(
                            gradient,
                            style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round)
                        )

                    ThumbUpDetailShape()
                        .trim(from: 0, to: visiblePath)
                        .stroke(
                            gradient,
                            style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round)
                        )
                }
                .frame(width: 230, height: 230)
                .accessibilityHidden(true)

                VStack(spacing: 10) {
                    TypewriterText(
                        text: completionTitle,
                        characterDelay: 42_000_000
                    )
                    .font(.largeTitle.bold())
                    .multilineTextAlignment(.center)

                    TypewriterText(text: phrase, characterDelay: 28_000_000)
                        .font(.headline)
                        .foregroundStyle(.focusedSecondaryText)
                        .multilineTextAlignment(.center)
                }

                if showingSummary {
                    sessionSummary
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                }

                Button("Done", action: onDone)
                    .buttonStyle(AccentButtonStyle())
                    .accessibilityIdentifier("completion.done")
                    .frame(maxWidth: 240)
            }
            .frame(maxWidth: 440)
            .padding(24)
            .frame(maxWidth: .infinity)
        }
        .background(Color.black.ignoresSafeArea())
        .preferredColorScheme(.dark)
        .task {
            let notificationGenerator = UINotificationFeedbackGenerator()
            notificationGenerator.prepare()
            notificationGenerator.notificationOccurred(.success)

            if reduceMotion {
                showingSummary = true
                visiblePath = 1
                return
            }

            withAnimation(.easeOut(duration: 0.35)) {
                showingSummary = true
            }
            withAnimation(.easeOut(duration: 2.6)) {
                visiblePath = 1
            }
        }
    }

    private var completionTitle: String {
        guard let language = locale.language.languageCode?.identifier,
              let path = Bundle.main.path(forResource: language, ofType: "lproj"),
              let bundle = Bundle(path: path) else {
            return String(localized: "Workout complete!")
        }
        return bundle.localizedString(forKey: "Workout complete!", value: nil, table: nil)
    }

    private var sessionSummary: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Workout summary")
                .font(.headline)

            summaryRow("Completed exercises", value: "\(summary.completedExerciseCount)")
            summaryRow("Completed sets", value: "\(summary.completedSetCount)")
            HStack {
                Text("Volume")
                Spacer(minLength: 16)
                Text(summary.totalVolumeInKilograms, format: .number.precision(.fractionLength(0...1)))
                    .monospacedDigit()
                Text("kg")
            }
        }
        .font(.body)
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 18))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("completion.summary")
    }

    private func summaryRow(_ title: LocalizedStringKey, value: String) -> some View {
        HStack {
            Text(title)
            Spacer(minLength: 16)
            Text(value)
                .monospacedDigit()
        }
    }
}

private struct TypewriterText: View {
    let text: String
    let characterDelay: UInt64
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var visibleText = ""

    var body: some View {
        Text(visibleText)
            .accessibilityLabel(text)
            .task(id: text) {
                guard !reduceMotion else {
                    visibleText = text
                    return
                }

                visibleText = ""
                for index in text.indices {
                    guard !Task.isCancelled else { return }
                    try? await Task.sleep(nanoseconds: characterDelay)
                    visibleText = String(text[...index])
                }
            }
    }
}

private struct ThumbUpOutlineShape: Shape {
    func path(in rect: CGRect) -> Path {
        let x = rect.minX
        let y = rect.minY
        let width = rect.width
        let height = rect.height
        var path = Path()

        path.move(to: point(x, y, width, height, 0.22, 0.78))
        path.addLine(to: point(x, y, width, height, 0.22, 0.48))
        path.addLine(to: point(x, y, width, height, 0.38, 0.48))
        path.addCurve(
            to: point(x, y, width, height, 0.47, 0.30),
            control1: point(x, y, width, height, 0.41, 0.43),
            control2: point(x, y, width, height, 0.45, 0.36)
        )
        path.addLine(to: point(x, y, width, height, 0.49, 0.15))
        path.addCurve(
            to: point(x, y, width, height, 0.57, 0.08),
            control1: point(x, y, width, height, 0.50, 0.10),
            control2: point(x, y, width, height, 0.54, 0.07)
        )
        path.addCurve(
            to: point(x, y, width, height, 0.65, 0.17),
            control1: point(x, y, width, height, 0.63, 0.09),
            control2: point(x, y, width, height, 0.66, 0.13)
        )
        path.addLine(to: point(x, y, width, height, 0.62, 0.36))
        path.addLine(to: point(x, y, width, height, 0.80, 0.36))
        path.addCurve(
            to: point(x, y, width, height, 0.87, 0.45),
            control1: point(x, y, width, height, 0.86, 0.37),
            control2: point(x, y, width, height, 0.89, 0.40)
        )
        path.addLine(to: point(x, y, width, height, 0.84, 0.50))
        path.addCurve(
            to: point(x, y, width, height, 0.87, 0.60),
            control1: point(x, y, width, height, 0.89, 0.53),
            control2: point(x, y, width, height, 0.89, 0.57)
        )
        path.addLine(to: point(x, y, width, height, 0.82, 0.66))
        path.addCurve(
            to: point(x, y, width, height, 0.83, 0.76),
            control1: point(x, y, width, height, 0.86, 0.70),
            control2: point(x, y, width, height, 0.86, 0.74)
        )
        path.addLine(to: point(x, y, width, height, 0.75, 0.82))
        path.addCurve(
            to: point(x, y, width, height, 0.67, 0.88),
            control1: point(x, y, width, height, 0.72, 0.84),
            control2: point(x, y, width, height, 0.70, 0.88)
        )
        path.addLine(to: point(x, y, width, height, 0.42, 0.88))
        path.addLine(to: point(x, y, width, height, 0.22, 0.78))
        path.closeSubpath()

        return path
    }

    private func point(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, _ xRatio: CGFloat, _ yRatio: CGFloat) -> CGPoint {
        CGPoint(x: x + width * xRatio, y: y + height * yRatio)
    }
}

private struct ThumbUpDetailShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let x = rect.minX
        let y = rect.minY
        let width = rect.width
        let height = rect.height

        path.move(to: CGPoint(x: x + width * 0.38, y: y + height * 0.48))
        path.addLine(to: CGPoint(x: x + width * 0.38, y: y + height * 0.82))
        path.move(to: CGPoint(x: x + width * 0.62, y: y + height * 0.46))
        path.addLine(to: CGPoint(x: x + width * 0.82, y: y + height * 0.46))
        path.move(to: CGPoint(x: x + width * 0.61, y: y + height * 0.57))
        path.addLine(to: CGPoint(x: x + width * 0.84, y: y + height * 0.57))
        path.move(to: CGPoint(x: x + width * 0.58, y: y + height * 0.68))
        path.addLine(to: CGPoint(x: x + width * 0.79, y: y + height * 0.68))
        return path
    }
}
