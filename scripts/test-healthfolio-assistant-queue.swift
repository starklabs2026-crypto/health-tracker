import Foundation

struct HealthRecord {
    let id: UUID
}

@main
struct AssistantQueueTests {
    static func main() {
        var queue = AssistantSendQueue(duplicateWindow: 0.7)
        let start = Date(timeIntervalSince1970: 1_000)

        let first = queue.enqueue(text: "What is my glucose?", profileKey: "self", profileId: "self", now: start)
        let duplicate = queue.enqueue(text: "What is my glucose?", profileKey: "self", profileId: "self", now: start.addingTimeInterval(0.2))
        let second = queue.enqueue(text: "What about HDL?", profileKey: "self", profileId: "self", now: start.addingTimeInterval(0.3))
        expect(first != nil, "first message should enqueue")
        expect(duplicate == nil, "double-tap of the same text should not enqueue twice")
        expect(second != nil, "a different follow-up should enqueue")
        expect(queue.items.map(\.text) == ["What is my glucose?", "What about HDL?"], "queue must stay FIFO")

        let sending = queue.markSending(id: first!.id)
        expect(sending?.text == "What is my glucose?", "the first queued message should send first")
        expect(queue.nextToSend(for: "self") == nil, "a second send must wait while one message is in flight")

        queue.markFailed(id: first!.id)
        expect(queue.nextToSend(for: "self")?.text == "What about HDL?", "a failed message must not block the rest of the queue")

        let retried = queue.retry(id: first!.id)
        expect(retried?.state == .queued, "retry should put the failed message back in line")

        expect(queue.removeQueued(id: second!.id), "a queued message can be removed")
        expect(!queue.items.contains(where: { $0.id == second!.id }), "removed queued messages leave the queue")
        _ = queue.markSending(id: first!.id)
        expect(!queue.removeQueued(id: first!.id), "a message that is already sending cannot be removed")

        var store = AssistantSendQueueStore()
        _ = store.enqueue(text: "Profile A question", profileKey: "a", profileId: "a", now: start)
        _ = store.enqueue(text: "Profile B question", profileKey: "b", profileId: "b", now: start)
        expect(store.queue(for: "a").items.map(\.text) == ["Profile A question"], "profile A queue stays isolated")
        expect(store.queue(for: "b").items.map(\.text) == ["Profile B question"], "profile B queue stays isolated")
        store.clear(profileKey: "a")
        expect(store.queue(for: "a").items.isEmpty, "clearing one profile must not keep that profile queue")
        expect(store.queue(for: "b").items.count == 1, "clearing one profile must not drop another profile queue")

        print("HealthFolio assistant queue tests passed.")
    }

    private static func expect(_ condition: Bool, _ message: String) {
        if !condition {
            fputs("FAIL: \(message)\n", stderr)
            exit(1)
        }
    }
}
