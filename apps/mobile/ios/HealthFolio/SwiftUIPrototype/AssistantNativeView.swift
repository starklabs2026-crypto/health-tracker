import SwiftUI

struct AssistantNativeView: View {
    @EnvironmentObject private var model: HealthFolioAppModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var question = ""
    @State private var isShowingClearConfirmation = false
    @State private var stickToBottom = true
    @State private var showJumpPill = false
    @FocusState private var isComposerFocused: Bool

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 14) {
                    assistantHeader

                    ForEach(Array(model.assistantMessages.enumerated()), id: \.element.id) { index, message in
                        AssistantBubble(
                            message: message,
                            sourceRecords: model.sourceRecords(for: message),
                            showsTimestamp: shouldShowTimestamp(at: index),
                            onRetry: { model.retryAssistantMessage(message.id) },
                            onRemoveQueued: { model.removeQueuedAssistantMessage(message.id) }
                        )
                        .id(message.id)
                    }

                    if model.isAssistantThinking {
                        AssistantTypingIndicator()
                    }

                    if showsEmptyState {
                        emptyState
                    }

                    Color.clear.frame(height: 1).id("assistant-bottom")
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 20)
                .frame(maxWidth: 760)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
            .simultaneousGesture(
                DragGesture(minimumDistance: 12).onChanged { value in
                    if value.translation.height > 12 {
                        stickToBottom = false
                    }
                }
            )
            .background(HealthFolioTheme.background)
            .navigationTitle("Assistant")
            .navigationBarTitleDisplayMode(.inline)
            .safeAreaInset(edge: .bottom, spacing: 0) { composer }
            .overlay(alignment: .bottom) {
                if showJumpPill {
                    Button("New message") {
                        stickToBottom = true
                        showJumpPill = false
                        scrollToBottom(proxy)
                    }
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(HealthFolioTheme.blue, in: Capsule())
                    .foregroundStyle(.white)
                    .padding(.bottom, 92)
                    .accessibilityLabel("Jump to newest message")
                }
            }
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done", action: dismissKeyboard)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { isShowingClearConfirmation = true } label: {
                        Label("Clear conversation", systemImage: "trash")
                            .labelStyle(.iconOnly)
                    }
                    .disabled(model.assistantMessages.count <= 1)
                    .accessibilityLabel("Clear conversation")
                }
            }
            .confirmationDialog("Clear this conversation?", isPresented: $isShowingClearConfirmation, titleVisibility: .visible) {
                Button("Clear conversation", role: .destructive, action: model.clearAssistantHistory)
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Messages for this profile will be removed from this device. Your health records will not be deleted.")
            }
            .navigationDestination(for: AssistantSourceRoute.self) { route in
                if let record = model.records.first(where: { $0.id == route.recordID }) {
                    DocumentDetailNativeView(record: record)
                } else {
                    VStack(spacing: 12) {
                        Image(systemName: "doc.badge.clock")
                            .font(.largeTitle)
                            .accessibilityHidden(true)
                        Text("Source unavailable").font(.headline)
                        Text("This record is no longer loaded for the current profile.")
                            .font(.body)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .navigationTitle("Source")
                }
            }
            .onAppear {
                stickToBottom = true
                scrollToBottom(proxy)
            }
            .onChange(of: model.assistantMessages.last?.id) { _ in
                handleNewContent(proxy)
            }
            .onChange(of: model.isAssistantThinking) { thinking in
                if thinking { handleNewContent(proxy) }
            }
        }
    }

    private var assistantHeader: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label {
                Text(model.profile.isPrimary ? model.profile.name : model.profile.displayName)
                    .font(.headline)
                    .fixedSize(horizontal: false, vertical: true)
            } icon: {
                Image(systemName: "person.crop.circle")
                    .foregroundStyle(HealthFolioTheme.blue)
            }

            statsLayout {
                AssistantStat(label: "Records", value: "\(model.records.count)")
                AssistantStat(label: "Markers", value: "\(model.latestMetrics.count)")
                AssistantStat(label: "Flags", value: "\(model.flaggedMetrics.count)")
            }

            if model.hasPendingUploads || model.inProgressCount > 0 {
                HStack(spacing: 10) {
                    ProgressView()
                    Text(model.hasPendingUploads ? "Reading your latest upload" : "Updating markers from records")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
            }

            Text("Based on uploaded records and extracted readings. No diagnosis or medication dosing.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Divider()
        }
    }

    private var showsEmptyState: Bool {
        model.assistantMessages.count <= 1 && !model.isAssistantThinking
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Ask about your records")
                .font(.headline)
            Text(model.records.isEmpty
                 ? "You can start with a question even before the first upload."
                 : "Try one of these, or type your own question.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            ForEach(suggestedQuestions, id: \.self) { prompt in
                Button { ask(prompt, clearsComposer: false) } label: {
                    HStack {
                        Text(prompt)
                            .font(.subheadline)
                            .foregroundStyle(HealthFolioTheme.ink)
                            .multilineTextAlignment(.leading)
                        Spacer(minLength: 0)
                        Image(systemName: "arrow.up.left")
                            .foregroundStyle(.secondary)
                            .accessibilityHidden(true)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .frame(minHeight: 44)
                    .background(HealthFolioTheme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(HealthFolioTheme.border, lineWidth: 1)
                    }
                }
                .buttonStyle(.plain)
                .disabled(model.isSwitchingProfile)
                .accessibilityLabel(prompt)
            }
        }
    }

    private var suggestedQuestions: [String] {
        [
            "What can you help me with?",
            "Add a prescription",
            "Explain a lab term",
            model.records.isEmpty ? "How do I upload a report?" : "Which results need my attention?"
        ]
    }

    private var composer: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .bottom, spacing: 10) {
                TextField("Ask about your records", text: $question, axis: .vertical)
                    .lineLimit(1...(dynamicTypeSize.isAccessibilitySize ? 4 : 5))
                    .focused($isComposerFocused)
                    .textFieldStyle(.plain)
                    .textInputAutocapitalization(.sentences)
                    .accessibilityLabel("Message to HealthFolio Assistant")
                    .disabled(model.isSwitchingProfile)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 12)
                    .background(HealthFolioTheme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(HealthFolioTheme.border, lineWidth: 1)
                    }

                Button(action: sendQuestion) {
                    Label("Send message", systemImage: "arrow.up")
                        .labelStyle(.iconOnly)
                        .font(.headline)
                        .frame(width: 48, height: 48)
                        .background(canSend ? HealthFolioTheme.blue : HealthFolioTheme.border, in: Circle())
                        .foregroundStyle(canSend ? Color.white : HealthFolioTheme.inkSoft)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .disabled(!canSend)
                .accessibilityLabel("Send message")
                .accessibilityHint(canSend ? "Sends this message" : "Type a message to send")
            }

            if cleanQuestion.count > maximumQuestionCharacters {
                Text("Message is too long: \(cleanQuestion.count) of \(maximumQuestionCharacters) characters.")
                    .font(.caption)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Text("Assistant can make mistakes. Check important details with your clinician.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 8)
        .frame(maxWidth: 760)
        .frame(maxWidth: .infinity)
        .background(.regularMaterial)
        .overlay(alignment: .top) { Divider() }
    }

    private var cleanQuestion: String { question.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var maximumQuestionCharacters: Int { model.assistantRemoteConfig?.maxQuestionCharacters ?? 2_000 }
    private var statsLayout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 16))
    }
    private var canSend: Bool {
        !cleanQuestion.isEmpty && cleanQuestion.count <= maximumQuestionCharacters && !model.isSwitchingProfile
    }

    private func sendQuestion() {
        guard canSend else { return }
        ask(cleanQuestion, clearsComposer: true)
    }

    private func ask(_ text: String, clearsComposer: Bool) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !model.isSwitchingProfile, !trimmed.isEmpty, trimmed.count <= maximumQuestionCharacters else { return }
        model.askHealthFolio(trimmed)
        if clearsComposer { question = "" }
        stickToBottom = true
        showJumpPill = false
    }

    private func shouldShowTimestamp(at index: Int) -> Bool {
        guard index > 0 else { return true }
        let current = model.assistantMessages[index]
        let previous = model.assistantMessages[index - 1]
        return current.createdAt.timeIntervalSince(previous.createdAt) > 300
            || !Calendar.current.isDate(current.createdAt, inSameDayAs: previous.createdAt)
    }

    private func handleNewContent(_ proxy: ScrollViewProxy) {
        if stickToBottom {
            scrollToBottom(proxy)
        } else {
            showJumpPill = true
        }
    }

    private func scrollToBottom(_ proxy: ScrollViewProxy) {
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) {
            proxy.scrollTo("assistant-bottom", anchor: .bottom)
        }
    }

    private func dismissKeyboard() {
        isComposerFocused = false
    }
}

private struct AssistantStat: View {
    let label: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(value).font(.headline)
            Text(label).font(.footnote).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(value) \(label)")
    }
}

#Preview {
    NavigationStack {
        AssistantNativeView()
            .environmentObject(HealthFolioAppModel())
    }
}
