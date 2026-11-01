import Foundation

public enum MotivationPhase: String, Codable, CaseIterable, Sendable {
    case start
    case completion

    var storageKey: String {
        switch self {
        case .start: "lastStartMotivationPhraseID"
        case .completion: "lastCompletionMotivationPhraseID"
        }
    }
}

public struct MotivationPhrase: Codable, Equatable, Hashable, Identifiable, Sendable {
    public let id: String
    public let phase: MotivationPhase
    public let spanish: String
    public let english: String

    public init(id: String, phase: MotivationPhase, spanish: String, english: String) {
        self.id = id
        self.phase = phase
        self.spanish = spanish
        self.english = english
    }

    func text(for language: AppLanguage) -> String {
        language == .english ? english : spanish
    }
}

enum SharedAppSettings {
    static let appGroupIdentifier = "group.com.alexeisuarez.hypertrain"
    static let defaults: UserDefaults = UserDefaults(suiteName: appGroupIdentifier) ?? .standard

    static var currentLanguage: AppLanguage {
        AppLanguage.resolve(defaults.string(forKey: AppLanguage.preferenceKey))
    }

    static func remember(_ phrase: MotivationPhrase, storage: UserDefaults = SharedAppSettings.defaults) {
        storage.set(phrase.id, forKey: phrase.phase.storageKey)
    }

    static func lastPhraseID(
        for phase: MotivationPhase,
        storage: UserDefaults = SharedAppSettings.defaults
    ) -> String? {
        storage.string(forKey: phase.storageKey)
    }
}

enum MotivationPhraseCatalog {
    static let all: [MotivationPhrase] = makePhrases()

    static var start: [MotivationPhrase] {
        all.filter { $0.phase == .start }
    }

    static var completion: [MotivationPhrase] {
        all.filter { $0.phase == .completion }
    }

    static func randomPhrase(
        for phase: MotivationPhase,
        language: AppLanguage = SharedAppSettings.currentLanguage,
        storage: UserDefaults = SharedAppSettings.defaults
    ) -> MotivationPhrase {
        let candidates = all.filter { $0.phase == phase }
        let lastID = SharedAppSettings.lastPhraseID(for: phase, storage: storage)
        let freshCandidates = candidates.filter { $0.id != lastID }
        let phrase = (freshCandidates.isEmpty ? candidates : freshCandidates).randomElement() ?? fallback(for: phase)
        SharedAppSettings.remember(phrase, storage: storage)
        return phrase
    }

    static func randomText(
        for phase: MotivationPhase,
        language: AppLanguage = SharedAppSettings.currentLanguage,
        storage: UserDefaults = SharedAppSettings.defaults
    ) -> String {
        randomPhrase(for: phase, language: language, storage: storage).text(for: language)
    }

    private static func fallback(for phase: MotivationPhase) -> MotivationPhrase {
        switch phase {
        case .start:
            return MotivationPhrase(
                id: "start-fallback",
                phase: .start,
                spanish: "Empezá con intención y dejá que la constancia haga el resto.",
                english: "Start with intention and let consistency do the rest."
            )
        case .completion:
            return MotivationPhrase(
                id: "completion-fallback",
                phase: .completion,
                spanish: "Terminaste la sesión: recuperá, celebrá y seguí construyendo.",
                english: "You finished the session: recover, celebrate, and keep building."
            )
        }
    }

    private static func makePhrases() -> [MotivationPhrase] {
        let startSpanishOpeners = [
            "Hoy elegís avanzar",
            "Tu próxima repetición empieza con una decisión",
            "Entrá en ritmo y dejá que el trabajo hable",
            "Este momento es tuyo",
            "Prepará el cuerpo y enfocá la mente",
            "Cada sesión abre una nueva oportunidad",
            "Tu fuerza no necesita permiso",
            "Hoy entrenás para la versión que estás construyendo",
            "El primer set marca el tono",
            "Respirá profundo y empezá presente",
            "La constancia comienza con este paso",
            "Tu esfuerzo de hoy suma a la historia",
            "Poné intención en cada movimiento",
            "No busques perfección; buscá presencia",
            "El gimnasio es tu espacio para crecer",
            "Comenzá liviano y terminá orgulloso",
            "Tu única competencia es la versión de ayer",
            "El plan es simple: entrar, enfocarte y avanzar",
            "Cada entrenamiento te acerca",
            "Tu energía tiene dirección"
        ]
        let startEnglishOpeners = [
            "Today you choose to move forward",
            "Your next rep begins with a decision",
            "Find your rhythm and let the work speak",
            "This moment is yours",
            "Prepare your body and focus your mind",
            "Every session opens a new opportunity",
            "Your strength needs no permission",
            "Today you train for the version you are building",
            "The first set sets the tone",
            "Breathe deeply and start present",
            "Consistency begins with this step",
            "Today’s effort adds to your story",
            "Put intention into every movement",
            "Do not chase perfection; chase presence",
            "The gym is your space to grow",
            "Start steady and finish proud",
            "Your only competition is yesterday’s version of you",
            "The plan is simple: show up, focus, and move forward",
            "Every workout brings you closer",
            "Your energy has direction"
        ]
        let startSpanishEndings = [
            "una repetición enfocada vale más que una promesa",
            "la técnica y la paciencia hacen equipo",
            "el progreso se construye con pasos que podés repetir",
            "escuchá tu cuerpo y confiá en tu plan",
            "la fuerza aparece cuando la intención se vuelve hábito",
            "hacé espacio para una sesión de la que puedas estar orgulloso",
            "tu ritmo también es parte de tu progreso",
            "dejá que la constancia haga el trabajo pesado",
            "lo importante es presentarte y dar el siguiente paso",
            "entrená con control, respiración y propósito",
            "cada set puede enseñarte algo nuevo",
            "tu futuro yo va a agradecerte este comienzo"
        ]
        let startEnglishEndings = [
            "one focused rep is worth more than a promise",
            "technique and patience make a strong team",
            "progress is built from steps you can repeat",
            "listen to your body and trust your plan",
            "strength appears when intention becomes a habit",
            "make room for a session you can be proud of",
            "your pace is part of your progress too",
            "let consistency carry the heavy work",
            "showing up and taking the next step is what matters",
            "train with control, breath, and purpose",
            "every set can teach you something new",
            "your future self will thank you for this beginning"
        ]

        let completionSpanishOpeners = [
            "Lo hiciste",
            "Entrenamiento terminado",
            "Hoy cumpliste con vos",
            "El trabajo está hecho",
            "Sumaste otra sesión a tu historia",
            "Tu constancia volvió a aparecer",
            "Terminaste más fuerte que cuando empezaste",
            "Cada set cuenta y hoy cuentan todos",
            "El esfuerzo de hoy ya es parte de tu base",
            "Tu disciplina dejó otra marca",
            "Saliste a buscar progreso y lo encontraste",
            "Tu sesión tiene un lugar ganado en la semana",
            "Hoy convertiste intención en acción",
            "Tu energía se transformó en trabajo",
            "El entrenamiento se termina; el progreso continúa",
            "Una sesión más es una base más sólida",
            "Te presentaste y cumpliste",
            "El orgullo también se entrena",
            "Tu compromiso se nota en cada registro",
            "Guardá esta sensación: avanzaste"
        ]
        let completionEnglishOpeners = [
            "You did it",
            "Workout complete",
            "Today you followed through for yourself",
            "The work is done",
            "You added another session to your story",
            "Your consistency showed up again",
            "You finished stronger than you started",
            "Every set counts, and today they all count",
            "Today’s effort is now part of your foundation",
            "Your discipline left another mark",
            "You came looking for progress and found it",
            "This session has earned its place in your week",
            "Today you turned intention into action",
            "You turned energy into work",
            "The workout ends; the progress continues",
            "One more session makes a stronger foundation",
            "You showed up and followed through",
            "Pride is trained too",
            "Your commitment shows in every record",
            "Keep this feeling: you moved forward"
        ]
        let completionSpanishEndings = [
            "respirá, recuperá y celebrá el paso que diste",
            "la próxima sesión empieza con este registro",
            "el descanso también forma parte de tu fuerza",
            "mirá atrás solo para reconocer cuánto avanzaste",
            "tu disciplina acaba de ganar otra repetición",
            "cada sesión terminada vuelve más fácil la siguiente",
            "guardaste evidencia de que podés cumplirte",
            "lo que repetís con paciencia termina transformándote",
            "hoy hiciste algo que tu futuro yo va a agradecer",
            "tu cuerpo trabajó; ahora dale tiempo para adaptarse",
            "el progreso no siempre grita, pero hoy quedó anotado",
            "cerrá el día sabiendo que elegiste avanzar"
        ]
        let completionEnglishEndings = [
            "breathe, recover, and celebrate the step you took",
            "the next session begins with this record",
            "rest is part of your strength too",
            "look back only to recognize how far you have come",
            "your discipline just earned another repetition",
            "every finished session makes the next one easier to begin",
            "you kept proof that you can follow through for yourself",
            "what you repeat with patience eventually transforms you",
            "today you did something your future self will appreciate",
            "your body worked; now give it time to adapt",
            "progress does not always shout, but today it was recorded",
            "close the day knowing you chose to move forward"
        ]

        var phrases: [MotivationPhrase] = []
        phrases.reserveCapacity(480)

        for openerIndex in startSpanishOpeners.indices {
            for endingIndex in startSpanishEndings.indices {
                let index = openerIndex * startSpanishEndings.count + endingIndex
                phrases.append(
                    MotivationPhrase(
                        id: "start-\(index + 1)",
                        phase: .start,
                        spanish: "\(startSpanishOpeners[openerIndex]). \(startSpanishEndings[endingIndex]).",
                        english: "\(startEnglishOpeners[openerIndex]). \(startEnglishEndings[endingIndex])."
                    )
                )
            }
        }

        for openerIndex in completionSpanishOpeners.indices {
            for endingIndex in completionSpanishEndings.indices {
                let index = openerIndex * completionSpanishEndings.count + endingIndex
                phrases.append(
                    MotivationPhrase(
                        id: "completion-\(index + 1)",
                        phase: .completion,
                        spanish: "\(completionSpanishOpeners[openerIndex]). \(completionSpanishEndings[endingIndex]).",
                        english: "\(completionEnglishOpeners[openerIndex]). \(completionEnglishEndings[endingIndex])."
                    )
                )
            }
        }

        return phrases
    }
}
