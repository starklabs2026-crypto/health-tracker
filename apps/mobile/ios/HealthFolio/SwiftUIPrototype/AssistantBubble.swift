import SwiftUI
import UIKit

struct AssistantSourceRoute: Hashable {
    let recordID: UUID
}

struct AssistantBubble: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let message: AssistantMessage
    let sourceRecords: [HealthRecord]
    @State private var copied = false

    private var isUser: Bool { message.role == .user }
    private var sources: [HealthRecord] {
        var seen = Set<UUID>()
        return sourceRecords.filter { seen.insert($0.id).inserted }
    }
    private var missingSourceCount: Int {
        Set(message.sourceRecordIds).subtracting(Set(sources.map(\.id))).count
    }

    var body: some View {
        HStack(alignment: .bottom, spacing: 0) {
            if isUser { Spacer(minLength: 36) }

            VStack(alignment: isUser ? .trailing : .leading, spacing: 8) {
                messageHeaderLayout {
                    Text(isUser ? "You" : "HealthFolio")
                        .font(.subheadline.bold())
                    if !dynamicTypeSize.isAccessibilitySize { Spacer(minLength: 8) }
                    Text(message.createdAt, style: .time)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)

                messageBody
                    .font(.body)
                    .lineSpacing(5)
                    .foregroundStyle(isUser ? Color.white : HealthFolioTheme.ink)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(isUser ? HealthFolioTheme.blue : HealthFolioTheme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(isUser ? Color.clear : HealthFolioTheme.border, lineWidth: 1)
                    }
                    .contextMenu {
                        Button(action: copyMessage) {
                            Label("Copy message", systemImage: "doc.on.doc")
                        }
                    }

                if !isUser {
                    Button(action: copyMessage) {
                        Label(copied ? "Copied" : "Copy", systemImage: copied ? "checkmark" : "doc.on.doc")
                            .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(HealthFolioTheme.blue)
                    .accessibilityLabel(copied ? "Copied" : "Copy message")
                }

                if !sources.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(sources) { record in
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

            if !isUser { Spacer(minLength: 36) }
        }
        .frame(maxWidth: .infinity, alignment: isUser ? .trailing : .leading)
    }

    private var messageBody: Text {
        guard !isUser, let attributed = try? AttributedString(
            markdown: message.text,
            options: AttributedString.MarkdownParsingOptions(interpretedSyntax: .full)
        ) else {
            return Text(message.text)
        }
        return Text(attributed)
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

    private var messageHeaderLayout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))
    }
}

#Preview {
    AssistantBubble(
        message: AssistantMessage(
            role: .assistant,
            text: "Most notable markers: Uric acid 7.6 mg/dL.",
            sources: HealthFolioPreviewData.records.prefix(1).map { $0 }
        ),
        sourceRecords: HealthFolioPreviewData.records.prefix(1).map { $0 }
    )
    .padding()
    .background(HealthFolioTheme.background)
}
