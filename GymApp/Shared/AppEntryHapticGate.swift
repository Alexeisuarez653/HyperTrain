struct AppEntryHapticGate {
    private var hasPlayed = false

    mutating func shouldPlay() -> Bool {
        guard !hasPlayed else { return false }
        hasPlayed = true
        return true
    }
}
