import Combine
import Foundation

enum GymStoreError: Error, Equatable {
    case invalidEntry
    case unsupportedBackupVersion(Int)
    case invalidBackup
    case storageUnavailable
}

final class GymStore: ObservableObject {
    @Published private(set) var entries: [GymEntry] = []
    @Published private(set) var loadError: String?

    let fileURL: URL

    var canWrite: Bool { loadError == nil }

    init(fileURL: URL? = nil) {
        self.fileURL = fileURL ?? Self.defaultFileURL()
        load()
    }

    func add(_ entry: GymEntry) throws {
        guard canWrite, isValid(entry) else {
            throw canWrite ? GymStoreError.invalidEntry : GymStoreError.storageUnavailable
        }

        entries.append(entry)
        do {
            try persist()
        } catch {
            entries.removeLast()
            throw GymStoreError.storageUnavailable
        }
    }

    func backupData() throws -> Data {
        guard canWrite else { throw GymStoreError.storageUnavailable }
        do {
            return try JSONEncoder.gymApp.encode(GymBackup(entries: entries))
        } catch {
            throw GymStoreError.invalidBackup
        }
    }

    @discardableResult
    func importBackup(data: Data) throws -> Int {
        let backup: GymBackup
        do {
            backup = try JSONDecoder.gymApp.decode(GymBackup.self, from: data)
        } catch {
            throw GymStoreError.invalidBackup
        }

        guard backup.schemaVersion == 1 else {
            throw GymStoreError.unsupportedBackupVersion(backup.schemaVersion)
        }
        guard backup.entries.allSatisfy(isValid) else {
            throw GymStoreError.invalidBackup
        }

        let currentIDs = Set(entries.map(\.id))
        let newEntries = backup.entries.filter { !currentIDs.contains($0.id) }

        do {
            if loadError != nil {
                try preserveUnreadableFile()
                loadError = nil
            }
            entries.append(contentsOf: newEntries)
            try persist()
        } catch {
            throw GymStoreError.storageUnavailable
        }

        return newEntries.count
    }

    private func load() {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return }

        do {
            let data = try Data(contentsOf: fileURL)
            let backup = try JSONDecoder.gymApp.decode(GymBackup.self, from: data)
            guard backup.schemaVersion == 1, backup.entries.allSatisfy(isValid) else {
                throw GymStoreError.invalidBackup
            }
            entries = backup.entries
        } catch {
            loadError = "Unable to read the local GymApp store."
        }
    }

    private func persist() throws {
        let directory = fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let data = try JSONEncoder.gymApp.encode(GymBackup(entries: entries))
        let temporaryURL = directory.appendingPathComponent(".gymapp-data-\(UUID().uuidString).tmp")
        try data.write(to: temporaryURL, options: .atomic)
        if FileManager.default.fileExists(atPath: fileURL.path) {
            _ = try FileManager.default.replaceItemAt(fileURL, withItemAt: temporaryURL)
        } else {
            try FileManager.default.moveItem(at: temporaryURL, to: fileURL)
        }
    }

    private func preserveUnreadableFile() throws {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return }
        let preservedURL = fileURL.deletingLastPathComponent()
            .appendingPathComponent("\(fileURL.lastPathComponent).unreadable-\(UUID().uuidString)")
        try FileManager.default.moveItem(at: fileURL, to: preservedURL)
    }

    private func isValid(_ entry: GymEntry) -> Bool {
        guard entry.amount.isFinite, entry.amount > 0 else { return false }
        if entry.kind == .exerciseLoad {
            return !(entry.exerciseName?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true)
        }
        return true
    }

    private static func defaultFileURL() -> URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("GymApp", isDirectory: true)
            .appendingPathComponent("gymapp-data.json")
    }
}
