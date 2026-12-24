import CryptoKit
import Foundation

enum HealthFolioTelemetry {
    private static let allowedEvents: Set<String> = [
        "screen_viewed",
        "document_uploaded",
        "assistant_message_sent",
        "pdf_opened",
        "search_used",
        "profile_added",
        "profile_deleted"
    ]
    private static let allowedPropertyKeys: Set<String> = [
        "screen",
        "source",
        "category"
    ]
    private static var distinctId = hashed("anonymous")
    private static var started = false

    static func start() {
        guard !started else { return }
        started = true
        NSSetUncaughtExceptionHandler { exception in
            HealthFolioTelemetry.captureCrash(
                name: exception.name.rawValue,
                reason: exception.reason ?? "uncaught exception",
                stack: exception.callStackSymbols
            )
        }
    }

    static func identify(userId: String?) {
        if let userId, !userId.isEmpty {
            distinctId = hashed(userId)
        } else {
            distinctId = hashed("anonymous")
        }
    }

    static func screen(_ name: String) {
        capture("screen_viewed", properties: ["screen": sanitizeToken(name)])
    }

    static func capture(_ event: String, properties: [String: String] = [:]) {
        guard allowedEvents.contains(event) else { return }
        let safeProperties = properties.reduce(into: [String: String]()) { result, pair in
            guard allowedPropertyKeys.contains(pair.key) else { return }
            result[pair.key] = sanitizeToken(pair.value)
        }
        sendPostHog(event: event, properties: safeProperties)
        addSentryBreadcrumb(event: event, properties: safeProperties)
    }

    static func captureCrash(name: String, reason: String, stack: [String]) {
        sendSentryEvent(
            message: sanitizeToken(name),
            level: "fatal",
            stack: stack.map(sanitizeStackFrame)
        )
        _ = reason
    }

    private static var sentryDSN: String? {
        firstNonEmpty(
            Bundle.main.object(forInfoDictionaryKey: "HealthFolioSentryDSN") as? String,
            ProcessInfo.processInfo.environment["EXPO_PUBLIC_SENTRY_DSN"]
        )
    }

    private static var postHogKey: String? {
        firstNonEmpty(
            Bundle.main.object(forInfoDictionaryKey: "HealthFolioPostHogKey") as? String,
            ProcessInfo.processInfo.environment["EXPO_PUBLIC_POSTHOG_KEY"]
        )
    }

    private static var postHogHost: String {
        firstNonEmpty(
            Bundle.main.object(forInfoDictionaryKey: "HealthFolioPostHogHost") as? String,
            ProcessInfo.processInfo.environment["EXPO_PUBLIC_POSTHOG_HOST"]
        ) ?? "https://us.i.posthog.com"
    }

    private static func sendPostHog(event: String, properties: [String: String]) {
        guard let key = postHogKey, let url = URL(string: postHogHost.trimmingCharacters(in: CharacterSet(charactersIn: "/")) + "/capture/") else {
            return
        }
        var body: [String: Any] = [
            "api_key": key,
            "event": event,
            "distinct_id": distinctId,
            "properties": properties.merging(["$lib": "healthfolio-ios"]) { current, _ in current }
        ]
        body["timestamp"] = ISO8601DateFormatter().string(from: Date())
        postJSON(url: url, body: body)
    }

    private static func addSentryBreadcrumb(event: String, properties: [String: String]) {
        sendSentryEvent(message: event, level: "info", stack: [], extra: properties)
    }

    private static func sendSentryEvent(
        message: String,
        level: String,
        stack: [String],
        extra: [String: String] = [:]
    ) {
        guard let dsn = sentryDSN, let parsed = parseDSN(dsn) else { return }
        let eventId = UUID().uuidString.replacingOccurrences(of: "-", with: "")
        let header: [String: Any] = [
            "event_id": eventId,
            "dsn": dsn,
            "sent_at": ISO8601DateFormatter().string(from: Date())
        ]
        var payload: [String: Any] = [
            "event_id": eventId,
            "timestamp": ISO8601DateFormatter().string(from: Date()),
            "platform": "cocoa",
            "level": level,
            "logger": "healthfolio",
            "message": ["formatted": message],
            "user": ["id": distinctId],
            "tags": extra,
            "sdk": ["name": "healthfolio.telemetry", "version": "1.0.1"]
        ]
        if !stack.isEmpty {
            payload["threads"] = [[
                "crashed": true,
                "stacktrace": ["frames": stack.reversed().map { ["function": $0] }]
            ]]
        }
        guard
            let headerData = try? JSONSerialization.data(withJSONObject: header),
            let itemHeader = try? JSONSerialization.data(withJSONObject: ["type": "event"]),
            let payloadData = try? JSONSerialization.data(withJSONObject: payload),
            let headerLine = String(data: headerData, encoding: .utf8),
            let itemLine = String(data: itemHeader, encoding: .utf8),
            let payloadLine = String(data: payloadData, encoding: .utf8)
        else { return }

        var request = URLRequest(url: parsed.envelopeURL)
        request.httpMethod = "POST"
        request.setValue("application/x-sentry-envelope", forHTTPHeaderField: "Content-Type")
        request.setValue(
            "Sentry sentry_version=7, sentry_key=\(parsed.publicKey), sentry_client=healthfolio.telemetry/1.0.1",
            forHTTPHeaderField: "X-Sentry-Auth"
        )
        request.httpBody = [headerLine, itemLine, payloadLine].joined(separator: "\n").data(using: .utf8)
        URLSession.shared.dataTask(with: request).resume()
    }

    private static func postJSON(url: URL, body: [String: Any]) {
        guard let data = try? JSONSerialization.data(withJSONObject: body) else { return }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = data
        URLSession.shared.dataTask(with: request).resume()
    }

    private static func parseDSN(_ dsn: String) -> (envelopeURL: URL, publicKey: String)? {
        guard let url = URL(string: dsn), let host = url.host, let key = url.user, !key.isEmpty else {
            return nil
        }
        let project = url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard !project.isEmpty else { return nil }
        let scheme = url.scheme ?? "https"
        guard let envelopeURL = URL(string: "\(scheme)://\(host)/api/\(project)/envelope/") else {
            return nil
        }
        return (envelopeURL, key)
    }

    private static func hashed(_ value: String) -> String {
        SHA256.hash(data: Data(value.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    private static func sanitizeToken(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.contains("@") || looksLikePHI(trimmed) {
            return "redacted"
        }
        return String(trimmed.prefix(40))
    }

    private static func sanitizeStackFrame(_ raw: String) -> String {
        looksLikePHI(raw) ? "redacted" : String(raw.prefix(180))
    }

    private static func looksLikePHI(_ raw: String) -> Bool {
        let lower = raw.lowercased()
        let markers = ["@", "prescription", "mg/dl", "lab", "assistant", "patient"]
        return markers.contains { lower.contains($0) } && raw.contains(" ")
    }

    private static func firstNonEmpty(_ values: String?...) -> String? {
        for value in values {
            let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if !trimmed.isEmpty, !trimmed.hasPrefix("$("), !trimmed.contains("YOUR_") {
                return trimmed
            }
        }
        return nil
    }
}
