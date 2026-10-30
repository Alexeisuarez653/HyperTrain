import Foundation
import XCTest
#if canImport(GymApp)
@testable import GymApp
#else
@testable import GymCore
#endif

final class GymStoreTests: XCTestCase {
    func testEntriesPersistAcrossStoreRecreation() throws {
        let fileURL = try temporaryFileURL()
        defer { try? FileManager.default.removeItem(at: fileURL.deletingLastPathComponent()) }

        let store = GymStore(fileURL: fileURL)
        let exercise = makeEntry(kind: .exerciseLoad, amount: 82.5, exerciseName: "Squat")
        let bodyWeight = makeEntry(kind: .bodyWeight, amount: 71.4)

        try store.add(exercise)
        try store.add(bodyWeight)

        let reopenedStore = GymStore(fileURL: fileURL)
        XCTAssertEqual(Set(reopenedStore.entries.map(\.id)), Set([exercise.id, bodyWeight.id]))
    }

    func testBackupImportMergesByIdentifierWithoutReplacingExistingRecords() throws {
        let sourceURL = try temporaryFileURL()
        let destinationURL = try temporaryFileURL()
        defer {
            try? FileManager.default.removeItem(at: sourceURL.deletingLastPathComponent())
            try? FileManager.default.removeItem(at: destinationURL.deletingLastPathComponent())
        }

        let sharedID = UUID()
        let sourceStore = GymStore(fileURL: sourceURL)
        try sourceStore.add(makeEntry(id: sharedID, kind: .exerciseLoad, amount: 80, exerciseName: "Squat"))
        let newEntry = makeEntry(kind: .bodyWeight, amount: 72)
        try sourceStore.add(newEntry)

        let destinationStore = GymStore(fileURL: destinationURL)
        let existingEntry = makeEntry(id: sharedID, kind: .exerciseLoad, amount: 75, exerciseName: "Squat")
        try destinationStore.add(existingEntry)

        let importedCount = try destinationStore.importBackup(data: sourceStore.backupData())

        XCTAssertEqual(importedCount, 1)
        XCTAssertEqual(Set(destinationStore.entries.map(\.id)), Set([existingEntry.id, newEntry.id]))
        XCTAssertEqual(destinationStore.entries.first(where: { $0.id == sharedID }), existingEntry)
    }

    func testCorruptLocalStoreIsPreservedAndBlocksWrites() throws {
        let fileURL = try temporaryFileURL()
        defer { try? FileManager.default.removeItem(at: fileURL.deletingLastPathComponent()) }
        let corruptData = Data("not-json".utf8)
        try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try corruptData.write(to: fileURL)

        let store = GymStore(fileURL: fileURL)

        XCTAssertFalse(store.canWrite)
        XCTAssertThrowsError(try store.add(makeEntry(kind: .bodyWeight, amount: 70))) {
            XCTAssertEqual($0 as? GymStoreError, .storageUnavailable)
        }
        XCTAssertEqual(try Data(contentsOf: fileURL), corruptData)
    }

    func testValidBackupRecoversUnreadableStoreAndKeepsTheOriginalFile() throws {
        let fileURL = try temporaryFileURL()
        defer { try? FileManager.default.removeItem(at: fileURL.deletingLastPathComponent()) }
        let corruptData = Data("partially-corrupt".utf8)
        try corruptData.write(to: fileURL)
        let store = GymStore(fileURL: fileURL)
        let restoredEntry = makeEntry(kind: .bodyWeight, amount: 72)
        let backupData = try JSONEncoder.gymApp.encode(GymBackup(entries: [restoredEntry]))

        let importedCount = try store.importBackup(data: backupData)

        XCTAssertEqual(importedCount, 1)
        XCTAssertTrue(store.canWrite)
        XCTAssertEqual(store.entries, [restoredEntry])
        let preservedFiles = try FileManager.default.contentsOfDirectory(
            at: fileURL.deletingLastPathComponent(),
            includingPropertiesForKeys: nil
        ).filter { $0.lastPathComponent.hasPrefix("gymapp-data.json.unreadable-") }
        XCTAssertEqual(preservedFiles.count, 1)
        XCTAssertEqual(try Data(contentsOf: preservedFiles[0]), corruptData)
    }

    func testBackupExportContainsEverySavedEntryAndSupportedVersion() throws {
        let fileURL = try temporaryFileURL()
        defer { try? FileManager.default.removeItem(at: fileURL.deletingLastPathComponent()) }
        let store = GymStore(fileURL: fileURL)
        let entry = makeEntry(kind: .exerciseLoad, amount: 45, exerciseName: "Bench press")
        try store.add(entry)

        let backup = try JSONDecoder.gymApp.decode(GymBackup.self, from: store.backupData())

        XCTAssertEqual(backup.schemaVersion, 1)
        XCTAssertEqual(backup.entries, [entry])
    }

    func testUnsupportedBackupVersionDoesNotChangeSavedEntries() throws {
        let fileURL = try temporaryFileURL()
        defer { try? FileManager.default.removeItem(at: fileURL.deletingLastPathComponent()) }
        let store = GymStore(fileURL: fileURL)
        let existing = makeEntry(kind: .bodyWeight, amount: 70)
        try store.add(existing)
        let unsupportedBackup = GymBackup(schemaVersion: 99, entries: [makeEntry(kind: .bodyWeight, amount: 72)])
        let data = try JSONEncoder.gymApp.encode(unsupportedBackup)

        XCTAssertThrowsError(try store.importBackup(data: data)) {
            XCTAssertEqual($0 as? GymStoreError, .unsupportedBackupVersion(99))
        }
        XCTAssertEqual(store.entries, [existing])
    }

    func testNonPositiveWeightIsRejectedWithoutChangingHistory() throws {
        let fileURL = try temporaryFileURL()
        defer { try? FileManager.default.removeItem(at: fileURL.deletingLastPathComponent()) }
        let store = GymStore(fileURL: fileURL)

        XCTAssertThrowsError(try store.add(makeEntry(kind: .bodyWeight, amount: 0))) {
            XCTAssertEqual($0 as? GymStoreError, .invalidEntry)
        }
        XCTAssertTrue(store.entries.isEmpty)
        XCTAssertFalse(FileManager.default.fileExists(atPath: fileURL.path))
    }

    private func makeEntry(
        id: UUID = UUID(),
        kind: EntryKind,
        amount: Double,
        exerciseName: String? = nil
    ) -> GymEntry {
        GymEntry(
            id: id,
            kind: kind,
            amount: amount,
            unit: .kilograms,
            exerciseName: exerciseName,
            date: Date(timeIntervalSince1970: 1_760_000_000)
        )
    }

    private func temporaryFileURL() throws -> URL {
        let rootPath = ProcessInfo.processInfo.environment["GYMAPP_TEST_TEMP"]
        let root = rootPath.map { URL(fileURLWithPath: $0, isDirectory: true) }
            ?? FileManager.default.temporaryDirectory
        let directory = root.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory.appendingPathComponent("gymapp-data.json")
    }
}

private extension JSONEncoder {
    static var gymApp: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }
}

private extension JSONDecoder {
    static var gymApp: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
