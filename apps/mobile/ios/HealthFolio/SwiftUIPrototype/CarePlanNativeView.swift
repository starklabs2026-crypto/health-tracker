import SwiftUI

struct CarePlanNativeView: View {
    @EnvironmentObject private var model: HealthFolioAppModel
    @State private var isAdding = false
    @State private var addFromPrescription = false
    @State private var statusMessage: String?
    @State private var reminderPendingDeletion: CarePlanItem?
    @State private var isShowingDeleteConfirmation = false

    private var todayMedicines: [CarePlanItem] {
        model.careItems
            .filter { $0.kind == .medicine && $0.isDueToday() }
            .sorted { $0.dueAt() < $1.dueAt() }
    }

    private var upcomingCare: [CarePlanItem] {
        model.sortedCareItems.filter { $0.kind != .medicine || !$0.isDueToday() }
    }

    private var prescriptions: [HealthRecord] {
        model.records.filter { $0.category == .prescription }
    }

    private var takenToday: Int {
        todayMedicines.filter(\.isCompleted).count
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: HealthFolioTheme.spacing) {
                if todayMedicines.isEmpty && upcomingCare.isEmpty {
                    emptyState
                } else {
                    todaySection
                    upcomingSection
                }

                if let statusMessage {
                    Text(statusMessage)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Text("Reminders are for your own tracking and don't change your prescription.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding()
            .padding(.bottom, 110)
        }
        .background(HealthFolioTheme.background)
        .navigationTitle("Care")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Add", systemImage: "plus") {
                    addFromPrescription = false
                    isAdding = true
                }
                .accessibilityLabel("Add a reminder")
            }
        }
        .sheet(isPresented: $isAdding) {
            NavigationStack {
                CareReminderSheet(prefillFromPrescription: addFromPrescription) { message in
                    statusMessage = message
                }
            }
            .presentationDetents([.large])
        }
        .confirmationDialog(
            "Remove reminder?",
            isPresented: $isShowingDeleteConfirmation,
            titleVisibility: .visible,
            presenting: reminderPendingDeletion
        ) { item in
            Button("Remove \(item.title)", role: .destructive) {
                removeReminder(item)
            }
            Button("Cancel", role: .cancel) {
                reminderPendingDeletion = nil
            }
        } message: { item in
            Text("This cancels the reminder for \(item.title).")
        }
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: "bell")
                .font(.title)
                .foregroundStyle(HealthFolioTheme.blue)
            Text("No reminders yet")
                .font(.title3.bold())
            Text("Add a medicine, test, or visit to see today's schedule.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button("Add a medicine") {
                addFromPrescription = false
                isAdding = true
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)

            if !prescriptions.isEmpty {
                Button("Add from a prescription") {
                    addFromPrescription = true
                    isAdding = true
                }
                .buttonStyle(.bordered)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 36)
    }

    private var todaySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            NativeSectionHeader(title: "Today", systemImage: "sun.max")
            if todayMedicines.isEmpty {
                Text("No medicines scheduled for today.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Text("\(takenToday) of \(todayMedicines.count) taken today")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(HealthFolioTheme.ink)

                ForEach(groupedToday, id: \.label) { group in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(group.label)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                        ForEach(group.items) { item in
                            CareDoseRow(
                                item: item,
                                onTaken: { toggleDone(item) },
                                onSkip: { skip(item) },
                                onDelete: { confirmDelete(item) }
                            )
                        }
                    }
                }
            }
        }
    }

    private var upcomingSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            NativeSectionHeader(title: "Tests and visits", systemImage: "calendar")
            if upcomingCare.isEmpty {
                Text("No upcoming tests or visits.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(upcomingCare) { item in
                    CarePlanRow(
                        item: item,
                        linkedRecord: model.record(with: item.linkedRecordId),
                        onToggleDone: { toggleDone(item) },
                        onDelete: { confirmDelete(item) }
                    )
                }
            }
        }
    }

    private var groupedToday: [(label: String, items: [CarePlanItem])] {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        var groups: [(String, [CarePlanItem])] = []
        for item in todayMedicines {
            let label = formatter.string(from: item.dueAt())
            if let index = groups.firstIndex(where: { $0.0 == label }) {
                groups[index].1.append(item)
            } else {
                groups.append((label, [item]))
            }
        }
        return groups.map { (label: $0.0, items: $0.1) }
    }

    private func toggleDone(_ item: CarePlanItem) {
        Task {
            if let result = await model.toggleCareReminderCompletion(id: item.id) {
                statusMessage = result.message
            }
        }
    }

    private func skip(_ item: CarePlanItem) {
        Task {
            await model.skipCareReminder(id: item.id)
            statusMessage = "Skipped \(item.title)."
        }
    }

    private func confirmDelete(_ item: CarePlanItem) {
        reminderPendingDeletion = item
        isShowingDeleteConfirmation = true
    }

    private func removeReminder(_ item: CarePlanItem) {
        Task {
            await model.removeCareReminder(id: item.id)
            statusMessage = "Reminder removed."
            reminderPendingDeletion = nil
        }
    }
}

private struct CareDoseRow: View {
    let item: CarePlanItem
    let onTaken: () -> Void
    let onSkip: () -> Void
    let onDelete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.title)
                        .font(.headline)
                    Text(item.detail.isEmpty ? "Dose not set" : item.detail)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if item.isCompleted {
                    Text("Taken")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(HealthFolioTheme.green)
                } else if item.isSkipped {
                    Text("Skipped")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
            }

            HStack(spacing: 10) {
                Button(item.isCompleted ? "Undo" : "Taken", action: onTaken)
                    .buttonStyle(.borderedProminent)
                Button("Skip", action: onSkip)
                    .buttonStyle(.bordered)
                    .disabled(item.isSkipped)
                Spacer()
                Button("Remove", role: .destructive, action: onDelete)
                    .font(.caption.weight(.semibold))
            }
        }
        .padding()
        .background(HealthFolioTheme.card, in: RoundedRectangle(cornerRadius: 20))
        .overlay {
            RoundedRectangle(cornerRadius: 20)
                .stroke(HealthFolioTheme.border, lineWidth: 1)
        }
    }
}

private struct CareReminderSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var model: HealthFolioAppModel
    let prefillFromPrescription: Bool
    let onSaved: (String) -> Void

    @State private var kind = CarePlanKind.medicine
    @State private var title = ""
    @State private var dose = ""
    @State private var frequency = CareDoseFrequency.once
    @State private var customTime = CarePlanSchedule.clock(hour: 9, on: Date())
    @State private var food = CareFoodTiming.after
    @State private var startDate = Date()
    @State private var days = 7
    @State private var note = ""
    @State private var selectedRecordId: UUID?
    @State private var selectedPrescriptionId: UUID?
    @State private var isSaving = false
    @State private var message: String?

    private var prescriptions: [HealthRecord] {
        model.records.filter { $0.category == .prescription }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Picker("Type", selection: $kind) {
                    Text("Medicine").tag(CarePlanKind.medicine)
                    Text("Test").tag(CarePlanKind.test)
                    Text("Visit").tag(CarePlanKind.visit)
                }
                .pickerStyle(.segmented)

                if prefillFromPrescription, !prescriptions.isEmpty {
                    Picker("Prescription", selection: $selectedPrescriptionId) {
                        Text("Choose a prescription").tag(nil as UUID?)
                        ForEach(prescriptions) { record in
                            Text(record.title).tag(Optional(record.id))
                        }
                    }
                    .onChange(of: selectedPrescriptionId) { id in
                        applyPrescription(id)
                    }
                }

                TextField(kind == .medicine ? "Medicine name" : kind.inputLabel, text: $title)
                    .textFieldStyle(.roundedBorder)

                if kind == .medicine {
                    TextField("Dose", text: $dose)
                        .textFieldStyle(.roundedBorder)

                    Picker("How often", selection: $frequency) {
                        ForEach(CareDoseFrequency.allCases) { option in
                            Text(option.label).tag(option)
                        }
                    }

                    if frequency == .custom {
                        DatePicker("Time", selection: $customTime, displayedComponents: .hourAndMinute)
                    } else {
                        Text(suggestedTimesLabel)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    Picker("Food", selection: $food) {
                        ForEach(CareFoodTiming.allCases) { option in
                            Text(option.label).tag(option)
                        }
                    }
                    .pickerStyle(.segmented)
                } else {
                    DatePicker("Time", selection: $customTime, displayedComponents: .hourAndMinute)
                }

                DatePicker("Start date", selection: $startDate, displayedComponents: .date)
                if kind == .medicine {
                    Stepper("\(days) day\(days == 1 ? "" : "s")", value: $days, in: 1...90)
                }

                TextField("Note (optional)", text: $note, axis: .vertical)
                    .lineLimit(2...4)
                    .textFieldStyle(.roundedBorder)

                Picker("Linked record", selection: $selectedRecordId) {
                    Text("No linked record").tag(nil as UUID?)
                    ForEach(model.records) { record in
                        Text(record.title).tag(Optional(record.id))
                    }
                }

                if let message {
                    Text(message)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .padding()
            .padding(.bottom, 88)
        }
        .background(HealthFolioTheme.background)
        .navigationTitle("Add reminder")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Close", action: dismiss.callAsFunction)
            }
        }
        .safeAreaInset(edge: .bottom) {
            Button(isSaving ? "Saving" : "Save") {
                Task { await save() }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .frame(maxWidth: .infinity)
            .padding()
            .background(.bar)
            .disabled(isSaving)
        }
        .onAppear {
            if prefillFromPrescription, selectedPrescriptionId == nil {
                selectedPrescriptionId = prescriptions.first?.id
                applyPrescription(selectedPrescriptionId)
            }
        }
    }

    private var suggestedTimesLabel: String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        let times = CarePlanSchedule.times(for: frequency, custom: [customTime])
        return "Times: " + times.map { formatter.string(from: $0) }.joined(separator: " and ")
    }

    private func applyPrescription(_ id: UUID?) {
        guard let record = model.record(with: id) else { return }
        selectedRecordId = record.id
        if title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            title = record.title
        }
        if dose.isEmpty {
            dose = firstDoseHint(from: record)
        }
        if note.isEmpty {
            note = record.notes
        }
        frequency = frequencyHint(from: record)
    }

    private func firstDoseHint(from record: HealthRecord) -> String {
        let text = "\(record.notes) \(record.subtitle)"
        if let match = text.range(of: #"\d+(\.\d+)?\s?(mg|mcg|g|ml|IU)"#, options: [.regularExpression, .caseInsensitive]) {
            return String(text[match])
        }
        return ""
    }

    private func frequencyHint(from record: HealthRecord) -> CareDoseFrequency {
        let text = record.notes.lowercased()
        if text.contains("three times") || text.contains("tds") || text.contains("tid") { return .thrice }
        if text.contains("twice") || text.contains("bd") || text.contains("bid") { return .twice }
        return .once
    }

    @MainActor
    private func save() async {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            message = "Add a name."
            return
        }
        isSaving = true
        let linked = model.record(with: selectedRecordId)
        let times = kind == .medicine
            ? CarePlanSchedule.times(for: frequency, custom: [customTime], on: startDate)
            : [customTime]
        let dayCount = kind == .medicine ? days : 1
        let detailParts = kind == .medicine
            ? [dose, food.detailLabel, frequency.label]
            : [note]
        let detail = detailParts.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }.joined(separator: " · ")
        let items = CarePlanSchedule.occurrences(start: startDate, days: dayCount, times: times).map { occurrence in
            CarePlanItem(
                kind: kind,
                title: trimmed,
                detail: detail,
                date: occurrence.date,
                time: occurrence.time,
                sourceNote: note,
                linkedRecordId: linked?.id,
                linkedRecordTitle: linked?.title
            )
        }
        let result = await model.addCareReminders(items)
        isSaving = false
        onSaved(result.message)
        if result != .missingTitle {
            dismiss()
        } else {
            message = result.message
        }
    }
}

#Preview {
    NavigationStack {
        CarePlanNativeView()
            .environmentObject(HealthFolioAppModel())
    }
}
