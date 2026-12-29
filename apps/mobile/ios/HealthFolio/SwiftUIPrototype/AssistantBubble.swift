import SwiftUI
import UIKit

struct AssistantSourceRoute: Hashable {
    let recordID: UUID
}

struct AssistantBubble: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let message: AssistantMessage
    let sourceRecords: [HealthRecord]
    var showsTimestamp = true
    var onRetry: (() -> Void)?
    var onRemoveQueued: (() -> Void)?
    @State private var copied = false
    @State private var sourcesExpanded = false

    private var isUser: Bool { message.role == .user }
    private var sources: [HealthRecord] {
        var seen = Set<UUID>()
        return sourceRecords.filter { seen.insert($0.id).inserted }
    }
    private var missingSourceCount: Int {
        Set(message.sourceRecordIds).subtracting(Set(sources.map(\.id))).count
    }
    private var visibleSources: [HealthRecord] {
        sourcesExpanded ? sources : Array(sources.prefix(2))
    }

    var body: some View {
        HStack(alignment: .bottom, spacing: 0) {
            if isUser { Spacer(minLength: 56) }

            VStack(alignment: isUser ? .trailing : .leading, spacing: 6) {
                if showsTimestamp {
                    Text(message.createdAt, style: .time)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .accessibilityLabel(message.createdAt.formatted(date: .omitted, time: .shortened))
                }

                messageBody
                    .font(.body)
                    .lineSpacing(4)
                    .foregroundStyle(isUser ? Color.white : HealthFolioTheme.ink)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: 520, alignment: .leading)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(isUser ? HealthFolioTheme.blue : HealthFolioTheme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(isUser ? Color.clear : HealthFolioTheme.border, lineWidth: 1)
                    }
                    .opacity(message.deliveryState == .queued ? 0.78 : 1)
                    .contextMenu {
                        Button(action: copyMessage) {
                            Label("Copy message", systemImage: "doc.on.doc")
                        }
                        if message.deliveryState == .queued, let onRemoveQueued {
                            Button(role: .destructive, action: onRemoveQueued) {
                                Label("Remove queued message", systemImage: "xmark")
                            }
                        }
                    }
                    .onLongPressGesture {
                        if message.deliveryState == .queued {
                            onRemoveQueued?()
                        }
                    }

                if isUser {
                    deliveryStatus
                } else {
                    Button(action: copyMessage) {
                        Label(copied ? "Copied" : "Copy", systemImage: copied ? "checkmark" : "doc.on.doc")
                            .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(HealthFolioTheme.blue)
                    .accessibilityLabel(copied ? "Copied" : "Copy message")
                }

                if !sources.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(visibleSources) { record in
                            NavigationLink(value: AssistantSourceRoute(recordID: record.id)) {
                                Text(sourceChipLabel(record))
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(HealthFolioTheme.ink)
                                    .lineLimit(1)
                                    .padding(.horizontal, 12)
                                    .frame(minHeight: 36)
                                    .background(HealthFolioTheme.blueSoft, in: Capsule())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(sourceChipLabel(record))
                            .accessibilityHint("Opens the source health record")
                        }
                        if sources.count > 2 {
                            Button(sourcesExpanded ? "Hide sources" : "Show \(sources.count) sources") {
                                sourcesExpanded.toggle()
                            }
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(HealthFolioTheme.blue)
                            .accessibilityLabel(sourcesExpanded ? "Hide sources" : "Show sources")
                        }
                    }
                }

                if missingSourceCount > 0 {
                    Label(
                        missingSourceCount == 1 ? "1 source is not loaded for this profile." : "\(missingSourceCount) sources are not loaded for this profile.",
                        systemImage: "doc.badge.clock"
                    )
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                }
            }

            if !isUser { Spacer(minLength: 56) }
        }
        .frame(maxWidth: .infinity, alignment: isUser ? .trailing : .leading)
        .accessibilityElement(children: .contain)
    }

    @ViewBuilder
    private var deliveryStatus: some View {
        switch message.deliveryState {
        case .queued:
            HStack(spacing: 8) {
                Text("Queued")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if let onRemoveQueued {
                    Button(action: onRemoveQueued) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Remove queued message")
                }
            }
        case .sending:
            Text("Waiting")
                .font(.caption)
                .foregroundStyle(.secondary)
                .accessibilityLabel("Waiting for answer")
        case .failed:
            Button(action: { onRetry?() }) {
                Text("Didn't send · Tap to retry")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.red)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Didn't send. Tap to retry")
        case .sent:
            EmptyView()
        }
    }

    @ViewBuilder
    private var messageBody: some View {
        if isUser {
            Text(message.text)
        } else {
            AssistantFormattedText(text: message.text)
        }
    }

    private func copyMessage() {
        UIPasteboard.general.string = message.text
        copied = true
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_400_000_000)
            copied = false
        }
    }

    private func sourceChipLabel(_ record: HealthRecord) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_GB")
        formatter.dateFormat = "d MMM yyyy"
        let name = record.title.trimmingCharacters(in: .whitespacesAndNewlines)
        return "Source: \(name.isEmpty ? "Record" : name) · \(formatter.string(from: record.sourceDate))"
    }
}

struct AssistantFormattedText: View {
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                if line.isBullet {
                    HStack(alignment: .top, spacing: 8) {
                        Text("•")
                        formatted(line.text)
                    }
                } else {
                    formatted(line.text)
                }
            }
        }
    }

    private var lines: [(text: String, isBullet: Bool)] {
        text.split(separator: "\n", omittingEmptySubsequences: false).map { raw in
            var value = String(raw).trimmingCharacters(in: .whitespaces)
            if value.hasPrefix("- ") || value.hasPrefix("* ") || value.hasPrefix("• ") {
                value = String(value.dropFirst(2))
                return (value, true)
            }
            if let match = value.range(of: #"^\d+\.\s+"#, options: .regularExpression) {
                return (String(value[match.upperBound...]), true)
            }
            return (value, false)
        }
    }

    private func formatted(_ value: String) -> Text {
        if let attributed = try? AttributedString(
            markdown: value,
            options: AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        ) {
            return Text(attributed)
        }
        return Text(value.replacingOccurrences(of: "**", with: ""))
    }
}

struct AssistantTypingIndicator: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var phase = 0

    var body: some View {
        HStack(alignment: .bottom, spacing: 0) {
            HStack(spacing: 5) {
                ForEach(0..<3, id: \.self) { index in
                    Circle()
                        .fill(HealthFolioTheme.blue.opacity(phase == index ? 1 : 0.35))
                        .frame(width: 7, height: 7)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(HealthFolioTheme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(HealthFolioTheme.border, lineWidth: 1)
            }
            Spacer(minLength: 48)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Assistant is answering")
        .onAppear(perform: start)
    }

    private func start() {
        guard !reduceMotion else { return }
        Timer.scheduledTimer(withTimeInterval: 0.28, repeats: true) { _ in
            phase = (phase + 1) % 3
        }
    }
}
