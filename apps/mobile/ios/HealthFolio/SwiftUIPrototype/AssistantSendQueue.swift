import Foundation

struct AssistantQueuedItem: Identifiable, Equatable {
    let id: UUID
    let profileKey: String
    let profileId: String
    let text: String
    let createdAt: Date
    var state: AssistantDeliveryState
}

struct AssistantSendQueue {
    private(set) var items: [AssistantQueuedItem] = []
    private var lastAcceptedText: String?
    private var lastAcceptedAt: Date?
    private let duplicateWindow: TimeInterval

    init(duplicateWindow: TimeInterval = 0.7) {
        self.duplicateWindow = duplicateWindow
    }

    var isSending: Bool {
        items.contains { $0.state == .sending }
    }

    mutating func enqueue(
        text: String,
        profileKey: String,
        profileId: String,
        now: Date = Date()
    ) -> AssistantQueuedItem? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if lastAcceptedText == trimmed,
           let lastAcceptedAt,
           now.timeIntervalSince(lastAcceptedAt) < duplicateWindow {
            return nil
        }

        let item = AssistantQueuedItem(
            id: UUID(),
            profileKey: profileKey,
            profileId: profileId,
            text: trimmed,
            createdAt: now,
            state: .queued
        )
        items.append(item)
        lastAcceptedText = trimmed
        lastAcceptedAt = now
        return item
    }

    func nextToSend(for profileKey: String) -> AssistantQueuedItem? {
        guard !isSending else { return nil }
        return items.first { $0.profileKey == profileKey && $0.state == .queued }
    }

    mutating func markSending(id: UUID) -> AssistantQueuedItem? {
        guard let index = items.firstIndex(where: { $0.id == id && $0.state == .queued }) else { return nil }
        items[index].state = .sending
        return items[index]
    }

    mutating func markFailed(id: UUID) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        items[index].state = .failed
    }

    mutating func markSent(id: UUID) {
        items.removeAll { $0.id == id }
    }

    mutating func retry(id: UUID) -> AssistantQueuedItem? {
        guard let index = items.firstIndex(where: { $0.id == id && $0.state == .failed }) else { return nil }
        items[index].state = .queued
        return items[index]
    }

    mutating func removeQueued(id: UUID) -> Bool {
        guard let index = items.firstIndex(where: { $0.id == id && $0.state == .queued }) else { return false }
        items.remove(at: index)
        return true
    }

    mutating func clear() {
        items.removeAll()
        lastAcceptedText = nil
        lastAcceptedAt = nil
    }

    func items(for profileKey: String) -> [AssistantQueuedItem] {
        items.filter { $0.profileKey == profileKey }
    }
}

struct AssistantSendQueueStore {
    private var queues: [String: AssistantSendQueue] = [:]

    mutating func enqueue(
        text: String,
        profileKey: String,
        profileId: String,
        now: Date = Date()
    ) -> AssistantQueuedItem? {
        var queue = queues[profileKey] ?? AssistantSendQueue()
        let item = queue.enqueue(text: text, profileKey: profileKey, profileId: profileId, now: now)
        queues[profileKey] = queue
        return item
    }

    mutating func queue(for profileKey: String) -> AssistantSendQueue {
        queues[profileKey] ?? AssistantSendQueue()
    }

    mutating func update(_ profileKey: String, _ body: (inout AssistantSendQueue) -> Void) {
        var queue = queues[profileKey] ?? AssistantSendQueue()
        body(&queue)
        queues[profileKey] = queue
    }

    mutating func clear(profileKey: String) {
        queues[profileKey] = AssistantSendQueue()
    }

    mutating func clearAll() {
        queues.removeAll()
    }
}
