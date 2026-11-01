import SwiftUI
import UIKit

struct MuscleTrainLaunchView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var visibleCharacterCount = 0
    @State private var dashPhase: CGFloat = 0
    @State private var entryHapticGate = AppEntryHapticGate()

    private let name = "MuscleTrain"
    private let brandAmber = Color(red: 1, green: 0.69, blue: 0.25)

    var body: some View {
        VStack(spacing: 24) {
            ZStack {
                RoundedRectangle(cornerRadius: 46, style: .continuous)
                    .stroke(
                        AngularGradient(
                            colors: [
                                brandAmber,
                                Color(red: 0.96, green: 0.42, blue: 0.31),
                                Color(red: 0.75, green: 0.43, blue: 0.72),
                                Color(red: 0.96, green: 0.58, blue: 0.30),
                                brandAmber
                            ],
                            center: .center
                        ),
                        style: StrokeStyle(lineWidth: 4, lineCap: .round, dash: [10, 15], dashPhase: dashPhase)
                    )
                    .frame(width: 198, height: 198)
                    .accessibilityHidden(true)

                Image("MuscleTrainLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 164, height: 164)
                    .accessibilityHidden(true)
            }
            .frame(width: 208, height: 208)

            ZStack(alignment: .leading) {
                Text(name)
                    .font(.largeTitle.weight(.bold))
                    .hidden()
                Text(String(name.prefix(visibleCharacterCount)))
                    .font(.largeTitle.weight(.bold))
                    .foregroundStyle(.white)
                    .accessibilityHidden(true)
            }
            .accessibilityLabel(name)

            Text("Loading")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.62))
                .accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.ignoresSafeArea())
        .preferredColorScheme(.dark)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("MuscleTrain. Loading.")
        .task {
            try? await Task.sleep(nanoseconds: 450_000_000)
            guard !Task.isCancelled else { return }
            playEntryHaptic()

            guard !reduceMotion else {
                visibleCharacterCount = name.count
                return
            }

            withAnimation(.linear(duration: 1.25).repeatForever(autoreverses: false)) {
                dashPhase = -25
            }

            for characterCount in 1...name.count {
                try? await Task.sleep(nanoseconds: 65_000_000)
                guard !Task.isCancelled else { return }
                visibleCharacterCount = characterCount
            }
        }
    }

    private func playEntryHaptic() {
        guard entryHapticGate.shouldPlay() else { return }

        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.prepare()
        generator.impactOccurred()
    }
}
