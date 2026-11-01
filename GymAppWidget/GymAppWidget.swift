import SwiftUI
import WidgetKit

struct GymAppMotivationEntry: TimelineEntry {
    let date: Date
    let phrase: String
    let phase: MotivationPhase
    let phaseLabel: String
}

struct GymAppMotivationProvider: TimelineProvider {
    func placeholder(in context: Context) -> GymAppMotivationEntry {
        GymAppMotivationEntry(
            date: .now,
            phrase: "Tu futuro yo va a agradecerte este comienzo.",
            phase: .start,
            phaseLabel: "Listo cuando vos quieras"
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (GymAppMotivationEntry) -> Void) {
        completion(makeEntry(at: .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<GymAppMotivationEntry>) -> Void) {
        let now = Date()
        let interval: TimeInterval = 60 * 60 * 3
        var entries: [GymAppMotivationEntry] = []
        var previousID: String?
        let language = SharedAppSettings.currentLanguage

        for index in 0..<8 {
            let phase: MotivationPhase = index.isMultiple(of: 2) ? .start : .completion
            let candidates = MotivationPhraseCatalog.all.filter { phrase in
                phrase.phase == phase && phrase.id != previousID
            }
            let phrase = candidates.randomElement() ?? MotivationPhraseCatalog.randomPhrase(for: phase, language: language)
            SharedAppSettings.remember(phrase)
            previousID = phrase.id
            entries.append(
                GymAppMotivationEntry(
                    date: now.addingTimeInterval(interval * Double(index)),
                    phrase: phrase.text(for: language),
                    phase: phase,
                    phaseLabel: phaseLabel(for: phase, language: language)
                )
            )
        }

        completion(Timeline(entries: entries, policy: .atEnd))
    }

    private func makeEntry(at date: Date) -> GymAppMotivationEntry {
        let phase: MotivationPhase = .start
        let phrase = MotivationPhraseCatalog.randomPhrase(
            for: phase,
            language: SharedAppSettings.currentLanguage
        )
        let language = SharedAppSettings.currentLanguage
        return GymAppMotivationEntry(
            date: date,
            phrase: phrase.text(for: language),
            phase: phase,
            phaseLabel: phaseLabel(for: phase, language: language)
        )
    }

    private func phaseLabel(for phase: MotivationPhase, language: AppLanguage) -> String {
        switch (phase, language) {
        case (.start, .spanish): "Listo cuando vos quieras"
        case (.start, .english): "Ready when you are"
        case (.completion, .spanish): "El descanso también cuenta"
        case (.completion, .english): "Recovery counts too"
        }
    }
}

struct GymAppMotivationWidgetView: View {
    let entry: GymAppMotivationEntry
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.widgetFamily) private var widgetFamily

    var body: some View {
        content
            .containerBackground(for: .widget) {
                colorScheme == .dark ? Color.black : Color(uiColor: .systemBackground)
            }
    }

    @ViewBuilder
    private var content: some View {
        switch widgetFamily {
        case .accessoryInline:
            Text(entry.phrase)
                .lineLimit(1)
        case .accessoryCircular:
            Image(systemName: "figure.strengthtraining.traditional")
                .font(.title2)
                .widgetAccentable()
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.phaseLabel)
                    .font(.caption2.weight(.medium))
                    .lineLimit(1)
                Text(entry.phrase)
                    .font(.caption.weight(.semibold))
                    .lineLimit(2)
            }
        default:
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: "figure.strengthtraining.traditional")
                        .foregroundStyle(Color(red: 0.72, green: 0.95, blue: 0.30))
                    Text("MuscleTrain")
                        .font(.headline.weight(.bold))
                        .lineLimit(1)
                }

                Text(entry.phrase)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.primary)
                    .minimumScaleFactor(0.82)
                    .lineLimit(5)

                Spacer(minLength: 0)

                Text(entry.phaseLabel)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .padding(16)
        }
    }
}

struct GymAppMotivationWidget: Widget {
    let kind = "GymAppMotivationWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: GymAppMotivationProvider()) { entry in
            GymAppMotivationWidgetView(entry: entry)
        }
        .configurationDisplayName("Motivation")
        .description("A rotating MuscleTrain phrase for your next session.")
        .supportedFamilies([
            .systemSmall,
            .systemMedium,
            .accessoryInline,
            .accessoryCircular,
            .accessoryRectangular
        ])
    }
}

@main
struct GymAppWidgetBundle: WidgetBundle {
    var body: some Widget {
        GymAppMotivationWidget()
    }
}
