struct TypewritingAnimationPhase: Equatable {
    enum AnimationStep: Equatable {
        case typing
        case erasing
        case cursorBlink
        case pause
    }

    let visibleCharacterCount: Int
    let cursorVisible: Bool
    let animationStep: AnimationStep

    static let typingDuration = 0.20
    static let cursorBlinkDuration = 0.11
    static let pauseDuration = 0.29

    static func cycleDuration(forCharacterCount characterCount: Int) -> Double {
        let count = max(0, characterCount)
        let textPhaseCount = 1 + 2 * count
        let pauseTime = count > 0 ? Self.pauseDuration * 2 : 0
        return Double(textPhaseCount) * (typingDuration + cursorBlinkDuration) + pauseTime
    }

    static func sequence(forCharacterCount characterCount: Int) -> [Self] {
        let finalCount = max(0, characterCount)
        var phases = [
            Self(visibleCharacterCount: 0, cursorVisible: true, animationStep: .typing),
            Self(visibleCharacterCount: 0, cursorVisible: false, animationStep: .cursorBlink)
        ]
        guard finalCount > 0 else { return phases }

        for count in 1...finalCount {
            phases.append(Self(visibleCharacterCount: count, cursorVisible: true, animationStep: .typing))
            phases.append(Self(visibleCharacterCount: count, cursorVisible: false, animationStep: .cursorBlink))
        }

        phases.append(Self(visibleCharacterCount: finalCount, cursorVisible: true, animationStep: .pause))
        phases.append(Self(visibleCharacterCount: finalCount, cursorVisible: false, animationStep: .pause))

        for count in stride(from: finalCount - 1, through: 0, by: -1) {
            phases.append(Self(visibleCharacterCount: count, cursorVisible: true, animationStep: .erasing))
            phases.append(Self(visibleCharacterCount: count, cursorVisible: false, animationStep: .cursorBlink))
        }

        return phases
    }
}
