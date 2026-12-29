import Foundation

enum AssistantDeliveryState: String, Codable, Hashable {
    case sent
    case queued
    case sending
    case failed
}

struct AssistantMessage: Identifiable, Hashable, Codable {
    enum Role: String, Hashable, Codable {
        case user
        case assistant
    }

    let id: UUID
    let role: Role
    let text: String
    let sourceRecordIds: [UUID]
    let createdAt: Date
    var deliveryState: AssistantDeliveryState

    init(
        id: UUID = UUID(),
        role: Role,
        text: String,
        sources: [HealthRecord] = [],
        sourceRecordIds: [UUID]? = nil,
        createdAt: Date = Date.now,
        deliveryState: AssistantDeliveryState = .sent
    ) {
        self.id = id
        self.role = role
        self.text = text
        self.sourceRecordIds = sourceRecordIds ?? sources.map(\.id)
        self.createdAt = createdAt
        self.deliveryState = deliveryState
    }

    enum CodingKeys: String, CodingKey {
        case id, role, text, sourceRecordIds, createdAt, deliveryState
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        role = try container.decode(Role.self, forKey: .role)
        text = try container.decode(String.self, forKey: .text)
        sourceRecordIds = try container.decode([UUID].self, forKey: .sourceRecordIds)
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        deliveryState = try container.decodeIfPresent(AssistantDeliveryState.self, forKey: .deliveryState) ?? .sent
    }
}
