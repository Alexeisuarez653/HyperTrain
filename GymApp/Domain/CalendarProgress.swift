import Foundation

struct CalendarDaySummary: Equatable, Identifiable, Sendable {
    var date: Date
    var workoutCount: Int
    var bodyWeightCount: Int

    var id: Date { date }
    var hasActivity: Bool { workoutCount > 0 || bodyWeightCount > 0 }
}

enum TrainingCalendarDayState: Equatable, Sendable {
    case untrained
    case trained
    case today
    case trainedToday

    static func resolve(isTrained: Bool, isToday: Bool) -> Self {
        switch (isTrained, isToday) {
        case (true, true): .trainedToday
        case (true, false): .trained
        case (false, true): .today
        case (false, false): .untrained
        }
    }

    static func resolve(summary: CalendarDaySummary, isToday: Bool) -> Self {
        resolve(isTrained: summary.workoutCount > 0, isToday: isToday)
    }
}

enum CalendarMonthGrid {
    static func weeks(containing date: Date, calendar: Calendar = .current) -> [[Date?]] {
        guard let monthInterval = calendar.dateInterval(of: .month, for: date),
              let dayRange = calendar.range(of: .day, in: .month, for: date) else {
            return []
        }

        let monthStart = calendar.startOfDay(for: monthInterval.start)
        let firstWeekday = calendar.component(.weekday, from: monthStart)
        let leadingDayCount = (firstWeekday - calendar.firstWeekday + 7) % 7
        let dayCount = dayRange.count
        let cellCount = ((leadingDayCount + dayCount + 6) / 7) * 7
        let cells: [Date?] = (0..<cellCount).map { cellIndex in
            let dayOffset = cellIndex - leadingDayCount
            guard (0..<dayCount).contains(dayOffset) else { return nil }
            return calendar.date(byAdding: .day, value: dayOffset, to: monthStart)
        }

        return stride(from: 0, to: cellCount, by: 7).map { start in
            Array(cells[start..<(start + 7)])
        }
    }
}

extension ProgressCalculator {
    static func calendarSummary(
        sessions: [WorkoutSession],
        bodyWeightRecords: [BodyWeightRecord],
        from startDate: Date,
        through endDate: Date,
        calendar: Calendar = .current
    ) -> [CalendarDaySummary] {
        let start = calendar.startOfDay(for: startDate)
        let end = calendar.startOfDay(for: endDate)
        guard start <= end else { return [] }

        var summaries: [Date: CalendarDaySummary] = [:]
        var day = start
        while day <= end {
            summaries[day] = CalendarDaySummary(date: day, workoutCount: 0, bodyWeightCount: 0)
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
        }

        for session in sessions where session.completedAt != nil {
            let sessionDay = calendar.startOfDay(for: session.date)
            guard summaries[sessionDay] != nil else { continue }
            summaries[sessionDay]?.workoutCount += 1
        }
        for record in bodyWeightRecords {
            let recordDay = calendar.startOfDay(for: record.date)
            guard summaries[recordDay] != nil else { continue }
            summaries[recordDay]?.bodyWeightCount += 1
        }

        return summaries.values.sorted { $0.date < $1.date }
    }
}
