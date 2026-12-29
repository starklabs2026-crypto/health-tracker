import SwiftUI

struct HealthScoreCard: View {
    @EnvironmentObject private var model: HealthFolioAppModel
    @State private var isShowingInfo = false

    private var result: HealthScore.Result { model.healthScoreResult }
    private var hasScore: Bool { result.total != nil }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Health score")
                        .font(.headline)
                        .foregroundStyle(.white.opacity(0.82))
                    Text(hasScore ? result.recencyLabel : "Not enough data yet")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.58))
                }

                Spacer()

                Button("Health score info", systemImage: "info.circle", action: showInfo)
                    .labelStyle(.iconOnly)
                    .foregroundStyle(HealthFolioTheme.green)
                    .frame(minWidth: 44, minHeight: 44)
            }

            HStack(spacing: 20) {
                HealthScoreRing(score: result.total)

                VStack(spacing: 10) {
                    MetricCapsule(label: "Records", value: "\(model.records.count)", tint: HealthFolioTheme.blue)
                    MetricCapsule(label: "Markers", value: "\(result.rangedLatest)", tint: HealthFolioTheme.green)
                    MetricCapsule(label: "Flagged", value: "\(result.flaggedLatest)", tint: HealthFolioTheme.amber)
                }
            }

            ProgressView(value: Double(result.total ?? 0), total: 100)
                .tint(HealthFolioTheme.green)
                .accessibilityLabel("Health score progress")
                .accessibilityValue(hasScore ? "\(result.total ?? 0) out of 100" : "Not enough data yet")

            VStack(alignment: .leading, spacing: 10) {
                Text(hasScore ? "Why this score" : "How to get a score")
                    .font(.subheadline.bold())
                    .foregroundStyle(.white.opacity(0.82))
                Text(
                    hasScore
                        ? "\(result.inRangeLatest) of \(result.rangedLatest) latest markers are in range."
                        : "Add a lab report with reference ranges to see a health score."
                )
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.7))
                .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(20)
        .background {
            RoundedRectangle(cornerRadius: HealthFolioTheme.cardRadius)
                .fill(
                    LinearGradient(
                        colors: [HealthFolioTheme.inkSoft, HealthFolioTheme.ink],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        }
        .accessibilityElement(children: .contain)
        .alert("Health score", isPresented: $isShowingInfo) {
        } message: {
            Text(infoMessage)
        }
    }

    private var infoMessage: String {
        if !hasScore {
            return "Not enough data yet. The score appears once this profile has at least one marker result with a reference range, usually from a lab report. It is not a diagnosis or medical risk score."
        }
        var lines = [
            "Based on the latest result for each marker that has a reference range. Results in range count fully, high or low results count partly, and critical results count least. It is not a diagnosis or medical risk score.",
            "In range: \(result.inRangeLatest)/\(result.rangedLatest) latest markers.",
            "Out of range: \(result.flaggedLatest)\(result.criticalLatest > 0 ? " (\(result.criticalLatest) critical)" : "")."
        ]
        if result.recencyFactor < 1 {
            lines.append("\(result.recencyLabel), so the score is adjusted slightly.")
        }
        return lines.joined(separator: "\n")
    }

    private func showInfo() {
        isShowingInfo = true
    }
}

#Preview {
    HealthScoreCard()
        .padding()
        .background(HealthFolioTheme.background)
}
