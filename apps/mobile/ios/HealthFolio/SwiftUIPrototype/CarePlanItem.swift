import Foundation

struct CarePlanItem: Identifiable, Codable, Equatable {
    var id: UUID
    var kind: CarePlanKind
    var title: String
    var detail: String
    var date: Date
    var time: Date
    var sourceNote: String
    var linkedRecordId: UUID?
    var linkedRecordTitle: String?
    var completedAt: Date?
    var skippedAt: Date?
    var createdAt: Date

    init(
        id: UUID = UUID(),
        kind: CarePlanKind = .medicine,
        title: String,
        detail: String,
        date: Date,
        time: Date,
        sourceNote: String = "",
        linkedRecordId: UUID? = nil,
        linkedRecordTitle: String? = nil,
        completedAt: Date? = nil,
        skippedAt: Date? = nil,
        createdAt: Date = Date.now
    ) {
        self.id = id
        self.kind = kind
        self.title = title
        self.detail = detail
        self.date = date
        self.time = time
        self.sourceNote = sourceNote
        self.linkedRecordId = linkedRecordId
        self.linkedRecordTitle = linkedRecordTitle
        self.completedAt = completedAt
        self.skippedAt = skippedAt
        self.createdAt = createdAt
    }

    enum CodingKeys: String, CodingKey {
        case id, kind, title, detail, date, time, sourceNote
        case linkedRecordId, linkedRecordTitle, completedAt, skippedAt, createdAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        kind = try container.decode(CarePlanKind.self, forKey: .kind)
        title = try container.decode(String.self, forKey: .title)
        detail = try container.decode(String.self, forKey: .detail)
        date = try container.decode(Date.self, forKey: .date)
        time = try container.decode(Date.self, forKey: .time)
        sourceNote = try container.decodeIfPresent(String.self, forKey: .sourceNote) ?? ""
        linkedRecordId = try container.decodeIfPresent(UUID.self, forKey: .linkedRecordId)
        linkedRecordTitle = try container.decodeIfPresent(String.self, forKey: .linkedRecordTitle)
        completedAt = try container.decodeIfPresent(Date.self, forKey: .completedAt)
        skippedAt = try container.decodeIfPresent(Date.self, forKey: .skippedAt)
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date.now
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(kind, forKey: .kind)
        try container.encode(title, forKey: .title)
        try container.encode(detail, forKey: .detail)
        try container.encode(date, forKey: .date)
        try container.encode(time, forKey: .time)
        try container.encode(sourceNote, forKey: .sourceNote)
        try container.encodeIfPresent(linkedRecordId, forKey: .linkedRecordId)
        try container.encodeIfPresent(linkedRecordTitle, forKey: .linkedRecordTitle)
        try container.encodeIfPresent(completedAt, forKey: .completedAt)
        try container.encodeIfPresent(skippedAt, forKey: .skippedAt)
        try container.encode(createdAt, forKey: .createdAt)
    }

    var isCompleted: Bool {
        completedAt != nil
    }

    var isSkipped: Bool {
        skippedAt != nil && completedAt == nil
    }

    var isSettled: Bool {
        isCompleted || isSkipped
    }

    var notificationIdentifier: String {
        Self.notificationIdentifier(for: id)
    }

    static func notificationIdentifier(for id: UUID) -> String {
        "healthfolio.care.\(id.uuidString)"
    }

    func dueAt(calendar: Calendar = .current) -> Date {
        let day = calendar.dateComponents([.year, .month, .day], from: date)
        let clock = calendar.dateComponents([.hour, .minute], from: time)
        var components = DateComponents()
        components.year = day.year
        components.month = day.month
        components.day = day.day
        components.hour = clock.hour
        components.minute = clock.minute

        return calendar.date(from: components) ?? date
    }

    func dueState(now: Date = Date.now, calendar: Calendar = .current) -> CarePlanDueState {
        if isCompleted || isSkipped {
            return .completed
        }

        let due = dueAt(calendar: calendar)
        if calendar.isDate(due, inSameDayAs: now) {
            return .today
        }

        if due < now {
            return .overdue
        }

        return .upcoming
    }

    func isDueToday(now: Date = Date.now, calendar: Calendar = .current) -> Bool {
        calendar.isDate(dueAt(calendar: calendar), inSameDayAs: now)
    }
}
