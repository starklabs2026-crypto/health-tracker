import Foundation

enum CareDoseFrequency: String, CaseIterable, Identifiable {
    case once
    case twice
    case thrice
    case custom

    var id: String { rawValue }

    var label: String {
        switch self {
        case .once: "Once a day"
        case .twice: "Twice a day"
        case .thrice: "Three times a day"
        case .custom: "Custom"
        }
    }

    var suggestedHours: [Int] {
        switch self {
        case .once: [9]
        case .twice: [9, 21]
        case .thrice: [8, 14, 20]
        case .custom: [9]
        }
    }
}

enum CareFoodTiming: String, CaseIterable, Identifiable {
    case before
    case after
    case withFood
    case any

    var id: String { rawValue }

    var label: String {
        switch self {
        case .before: "Before"
        case .after: "After"
        case .withFood: "With"
        case .any: "Any"
        }
    }

    var detailLabel: String {
        switch self {
        case .before: "Before food"
        case .after: "After food"
        case .withFood: "With food"
        case .any: "Any time"
        }
    }
}

enum CarePlanSchedule {
    static func times(for frequency: CareDoseFrequency, custom: [Date], calendar: Calendar = .current, on day: Date = Date()) -> [Date] {
        let hours: [Int]
        if frequency == .custom {
            return custom.isEmpty ? [clock(hour: 9, on: day, calendar: calendar)] : custom
        }
        hours = frequency.suggestedHours
        return hours.map { clock(hour: $0, on: day, calendar: calendar) }
    }

    static func occurrences(
        start: Date,
        days: Int,
        times: [Date],
        calendar: Calendar = .current
    ) -> [(date: Date, time: Date)] {
        let count = max(1, days)
        let startDay = calendar.startOfDay(for: start)
        var result: [(Date, Date)] = []
        for offset in 0..<count {
            guard let day = calendar.date(byAdding: .day, value: offset, to: startDay) else { continue }
            for time in times {
                result.append((day, time))
            }
        }
        return result
    }

    static func clock(hour: Int, minute: Int = 0, on day: Date, calendar: Calendar = .current) -> Date {
        calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day) ?? day
    }
}
