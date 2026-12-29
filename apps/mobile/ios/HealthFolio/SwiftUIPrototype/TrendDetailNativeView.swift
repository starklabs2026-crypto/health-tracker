import SwiftUI

struct TrendDetailNativeView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @EnvironmentObject private var model: HealthFolioAppModel
    let metric: HealthMetric
    @State private var isEditing = false
    @State private var draftValue = ""
    @State private var editMessage: String?
    @State private var isSaving = false

    private var history: [HealthMetric] {
        model.metrics(for: metric.parameterId).sorted {
            $0.recordedAt == $1.recordedAt ? $0.id.uuidString < $1.id.uuidString : $0.recordedAt > $1.recordedAt
        }
    }

    var body: some View {
        let readings = history
        let current = readings.first(where: { $0.id == metric.id && $0.recordedAt == readings.first?.recordedAt })
            ?? readings.first ?? metric
        let data = TrendChartData(readings: readings.map(\.chartReading), selected: current.chartReading)

        ScrollView {
            LazyVStack(alignment: .leading, spacing: HealthFolioTheme.spacing) {
                if !readings.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(current.name)
                            .font(.title2.bold())
                            .foregroundStyle(HealthFolioTheme.ink)
                        TrendReadingValue(metric: current)
                        Text(current.recordedAt, format: .dateTime.day().month(.abbreviated).year())
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        TrendSparkChart(data: data, detailed: true)

                        Divider()
                        LazyVGrid(
                            columns: Array(repeating: GridItem(.flexible(), alignment: .topLeading), count: dynamicTypeSize.isAccessibilitySize ? 1 : 2),
                            alignment: .leading,
                            spacing: 16
                        ) {
                            MarkerDetailCell(label: "Range", value: current.referenceRangeLabel ?? "Not available")
                            if let status = MarkerDisplay.statusLabel(for: current.rangeFlag) {
                                MarkerDetailCell(label: "Status", value: status)
                            }
                            MarkerDetailCell(label: "Panel", value: current.panel ?? "Not recorded")
                            MarkerDetailCell(label: "Source", value: current.sourceTitle ?? "HealthFolio record")
                        }

                        Button("Edit") {
                            draftValue = current.numericValue.map { MarkerDisplay.formatNumber($0, parameterId: current.parameterId, name: current.name).replacingOccurrences(of: ",", with: "") } ?? ""
                            isEditing = true
                        }
                        .buttonStyle(.bordered)

                        if let editMessage {
                            Text(editMessage)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                Divider()
                NativeSectionHeader(title: "History", systemImage: "clock.arrow.circlepath")
                if readings.isEmpty {
                    EmptyRecordsState(searchText: "")
                } else {
                    ForEach(readings) { item in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(item.recordedAt, format: .dateTime.day().month(.abbreviated).year())
                                .font(.headline)
                            TrendReadingValue(metric: item)
                            Text(item.sourceTitle ?? "HealthFolio record")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            if TrendChartData.normalizedUnit(item.unit) != data.unit || (data.unit == nil && item.id != current.id) {
                                Label("Different or unknown unit", systemImage: "info.circle")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                        .background(HealthFolioTheme.card, in: RoundedRectangle(cornerRadius: 20))
                        .overlay {
                            RoundedRectangle(cornerRadius: 20)
                                .stroke(HealthFolioTheme.border, lineWidth: 1)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
            .padding()
        }
        .background(HealthFolioTheme.background)
        .navigationTitle("Marker")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Done", action: dismiss.callAsFunction)
                    .frame(minWidth: 44, minHeight: 44)
            }
        }
        .alert("Edit value", isPresented: $isEditing) {
            TextField("Value", text: $draftValue)
                .keyboardType(.decimalPad)
            Button("Save") {
                Task { await saveEditedValue() }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Change this value if it was read incorrectly.")
        }
    }

    @MainActor
    private func saveEditedValue() async {
        let cleaned = draftValue.replacingOccurrences(of: ",", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard let value = Double(cleaned) else {
            editMessage = "Enter a number."
            return
        }
        isSaving = true
        let saved = await model.updateMarkerValue(metric, value: value)
        isSaving = false
        editMessage = saved ? "Value updated." : (model.sessionMessage ?? "The value could not be saved.")
    }
}

private struct MarkerDetailCell: View {
    let label: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.subheadline.bold())
                .foregroundStyle(HealthFolioTheme.ink)
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview {
    NavigationStack {
        TrendDetailNativeView(metric: HealthFolioPreviewData.metrics[0])
            .environmentObject(HealthFolioAppModel())
    }
}
