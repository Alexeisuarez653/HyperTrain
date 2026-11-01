import SwiftUI
import UniformTypeIdentifiers

struct MoreView: View {
    @ObservedObject var store: WorkoutStore
    @AppStorage(AppLanguage.preferenceKey) private var selectedLanguage = AppLanguage.defaultLanguage.rawValue
    @State private var backupFile: GymBackupFile?
    @State private var showingExporter = false
    @State private var showingImporter = false
    @State private var errorMessage: String?
    @State private var confirmationMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Preferences") {
                    Picker("Language", selection: $selectedLanguage) {
                        ForEach(AppLanguage.allCases) { language in
                            Text(LocalizedStringKey(language.localizedNameKey))
                                .tag(language.rawValue)
                        }
                    }
                }

                Section("Data") {
                    Button {
                        prepareExport()
                    } label: {
                        Label("Export backup", systemImage: "square.and.arrow.up")
                    }
                    Button {
                        showingImporter = true
                    } label: {
                        Label("Import backup", systemImage: "square.and.arrow.down")
                    }
                }

                Section {
                    Text("Your workout history stays on this iPhone unless you export a backup.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                if let confirmationMessage {
                    Section { localizedError(confirmationMessage).foregroundStyle(Color.focusedAccent) }
                }
                if let errorMessage {
                    Section { localizedError(errorMessage).foregroundStyle(.red) }
                }
            }
            .navigationTitle("More")
            .fileExporter(
                isPresented: $showingExporter,
                document: backupFile,
                contentType: .json,
                defaultFilename: "gymapp-backup"
            ) { result in
                switch result {
                case .success:
                    confirmationMessage = "Backup exported."
                case .failure:
                    errorMessage = "The backup could not be exported."
                }
            }
            .fileImporter(isPresented: $showingImporter, allowedContentTypes: [.json]) { result in
                switch result {
                case .success(let url):
                    importBackup(from: url)
                case .failure:
                    errorMessage = "The backup could not be selected."
                }
            }
        }
        .fadingScrollEdgeNavigationBar()
    }

    private func prepareExport() {
        do {
            backupFile = GymBackupFile(data: try store.exportBackup())
            showingExporter = true
        } catch {
            errorMessage = "The backup could not be prepared."
        }
    }

    private func importBackup(from url: URL) {
        do {
            let hasAccess = url.startAccessingSecurityScopedResource()
            defer {
                if hasAccess { url.stopAccessingSecurityScopedResource() }
            }
            try store.importBackup(try Data(contentsOf: url))
            confirmationMessage = "Backup imported without deleting existing history."
        } catch {
            errorMessage = "The backup could not be imported."
        }
    }
}

struct GymBackupFile: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data

    init(data: Data = Data()) {
        self.data = data
    }

    init(configuration: ReadConfiguration) throws {
        data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}
