import XCTest
#if canImport(GymApp)
@testable import GymApp
#else
@testable import GymCore
#endif

final class MotivationPhraseTests: XCTestCase {
    func testCatalogContainsAtLeast400BilingualPhaseSpecificPhrases() {
        XCTAssertGreaterThanOrEqual(MotivationPhraseCatalog.all.count, 400)
        XCTAssertEqual(MotivationPhraseCatalog.start.count, 240)
        XCTAssertEqual(MotivationPhraseCatalog.completion.count, 240)
        XCTAssertEqual(Set(MotivationPhraseCatalog.all.map(\.id)).count, MotivationPhraseCatalog.all.count)
        XCTAssertEqual(Set(MotivationPhraseCatalog.all.map(\.spanish)).count, MotivationPhraseCatalog.all.count)
        XCTAssertEqual(Set(MotivationPhraseCatalog.all.map(\.english)).count, MotivationPhraseCatalog.all.count)

        for phrase in MotivationPhraseCatalog.all {
            XCTAssertFalse(phrase.spanish.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            XCTAssertFalse(phrase.english.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            XCTAssertTrue(phrase.spanish.hasSuffix("."))
            XCTAssertTrue(phrase.english.hasSuffix("."))
        }
    }

    func testRandomPhraseUsesRequestedLanguageAndAvoidsImmediateRepeat() {
        let suiteName = "GymAppTests.MotivationPhraseTests.\(UUID().uuidString)"
        let storage = UserDefaults(suiteName: suiteName)!
        defer { storage.removePersistentDomain(forName: suiteName) }

        let first = MotivationPhraseCatalog.randomPhrase(for: .start, language: .spanish, storage: storage)
        let second = MotivationPhraseCatalog.randomPhrase(for: .start, language: .english, storage: storage)

        XCTAssertNotEqual(first.id, second.id)
        XCTAssertEqual(first.spanish, first.text(for: .spanish))
        XCTAssertEqual(second.english, second.text(for: .english))
        XCTAssertTrue(first.phase == .start)
        XCTAssertTrue(second.phase == .start)
    }

    func testCompletionPhrasesStaySeparateFromStartPhrases() {
        let startIDs = Set(MotivationPhraseCatalog.start.map(\.id))
        let completionIDs = Set(MotivationPhraseCatalog.completion.map(\.id))
        XCTAssertTrue(startIDs.isDisjoint(with: completionIDs))
        XCTAssertTrue(MotivationPhraseCatalog.completion.allSatisfy { $0.phase == .completion })
        XCTAssertTrue(MotivationPhraseCatalog.start.allSatisfy { $0.phase == .start })
    }

    func testSpanishUIAndMotivationCopyAvoidRegionalVoseo() throws {
        let resourceURL = try XCTUnwrap(localizedSpanishStringsURL())
        let resourceData = try Data(contentsOf: resourceURL)
        let catalog = try XCTUnwrap(
            PropertyListSerialization.propertyList(from: resourceData, options: [], format: nil) as? [String: String]
        )
        XCTAssertGreaterThanOrEqual(catalog.count, 150)

        let regionalisms: Set<String> = [
            "acá", "andá", "buscá", "cerrá", "celebrá", "comenzá", "completá", "confiá", "creá",
            "dale", "decime", "dejá", "elegí", "elegís", "empezá", "enfocá", "entrá", "entrená",
            "entrenás", "guardá", "hacé", "ingresá", "intentá", "mirá", "mostrá", "podés", "poné",
            "querés", "recuperá", "respirá", "repetís", "revisá", "sabés", "seguí", "seleccioná",
            "sos", "tenés", "tocá", "vos"
        ]
        let samples = catalog.keys.sorted().map { ("Localizable.strings[\($0)]", catalog[$0]!) }
            + MotivationPhraseCatalog.all.sorted { $0.id < $1.id }.map { ("MotivationPhrase[\($0.id)]", $0.spanish) }
        let violations = samples.flatMap { source, value -> [String] in
            let words = Set(value.lowercased().split(whereSeparator: { !$0.isLetter }).map(String.init))
            return words.intersection(regionalisms).sorted().map { "\(source): \($0) — \(value)" }
        }

        let diagnosticLimit = 20
        let details = violations.prefix(diagnosticLimit).joined(separator: "\n")
        let omittedCount = max(0, violations.count - diagnosticLimit)
        let omittedDetails = omittedCount == 0 ? "" : "\n… y \(omittedCount) hallazgos más."
        XCTAssertTrue(
            violations.isEmpty,
            "Se encontraron \(violations.count) formas regionales:\n\(details)\(omittedDetails)"
        )
    }

    func testTypewritingAnimationCycleDurationIsShorterForSpanishAndEnglishHeadings() {
        XCTAssertEqual(TypewritingAnimationPhase.cycleDuration(forCharacterCount: 15), 10.19, accuracy: 0.001)
        XCTAssertEqual(TypewritingAnimationPhase.cycleDuration(forCharacterCount: 21), 13.91, accuracy: 0.001)
    }

    func testTypewritingAnimationTypesErasesAndBlinksCursor() {
        let phases = TypewritingAnimationPhase.sequence(forCharacterCount: 3)

        XCTAssertEqual(phases.first?.visibleCharacterCount, 0)
        XCTAssertEqual(phases.first?.cursorVisible, true)
        XCTAssertEqual(
            phases.filter { $0.animationStep == .typing }.map(\.visibleCharacterCount),
            [0, 1, 2, 3]
        )
        XCTAssertEqual(
            phases.filter { $0.animationStep == .erasing }.map(\.visibleCharacterCount),
            [2, 1, 0]
        )
        XCTAssertTrue(phases.contains { $0.visibleCharacterCount == 3 && $0.animationStep == .pause })
        XCTAssertTrue(phases.contains { $0.visibleCharacterCount == 1 && $0.cursorVisible })
        XCTAssertTrue(phases.contains { $0.visibleCharacterCount == 1 && !$0.cursorVisible })
        XCTAssertEqual(phases.last?.visibleCharacterCount, 0)
        XCTAssertEqual(phases.last?.cursorVisible, false)
    }

    private func localizedSpanishStringsURL() -> URL? {
        #if SWIFT_PACKAGE
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("GymApp/Resources/es.lproj/Localizable.strings")
        #else
        Bundle.main.url(forResource: "Localizable", withExtension: "strings", subdirectory: "es.lproj")
        #endif
    }
}
