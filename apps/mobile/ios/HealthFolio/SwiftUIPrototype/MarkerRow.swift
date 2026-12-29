import SwiftUI

struct MarkerRow: View {
    let metric: HealthMetric

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Circle()
                .fill(metric.status == .review ? HealthFolioTheme.border : metric.status.tint)
                .frame(width: 10, height: 10)
                .padding(.top, 6)

            VStack(alignment: .leading, spacing: 4) {
                Text(metric.name)
                    .font(.headline)
                    .foregroundStyle(HealthFolioTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                if let range = metric.referenceRangeLabel, !range.isEmpty {
                    Text("Range \(range)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 6) {
                Text(metric.value)
                    .font(.headline)
                    .foregroundStyle(HealthFolioTheme.ink)
                    .multilineTextAlignment(.trailing)
                    .fixedSize(horizontal: false, vertical: true)
                if let status = MarkerDisplay.statusLabel(for: metric.rangeFlag) {
                    Text(status)
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(metric.status.tint.opacity(0.12), in: Capsule())
                        .foregroundStyle(metric.status.tint)
                }
            }
        }
        .padding()
        .background(HealthFolioTheme.card, in: RoundedRectangle(cornerRadius: 20))
        .overlay {
            RoundedRectangle(cornerRadius: 20)
                .stroke(HealthFolioTheme.border, lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityText)
    }

    private var accessibilityText: String {
        var parts = [metric.name, metric.value]
        if let status = MarkerDisplay.statusLabel(for: metric.rangeFlag) {
            parts.append(status)
        }
        if let range = metric.referenceRangeLabel {
            parts.append("Range \(range)")
        }
        return parts.joined(separator: ", ")
    }
}

#Preview {
    MarkerRow(metric: HealthFolioPreviewData.metrics[0])
        .padding()
        .background(HealthFolioTheme.background)
}
