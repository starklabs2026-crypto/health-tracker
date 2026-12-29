import SwiftUI

struct NextActionCard: View {
    let outOfRangeCount: Int
    let hasRecords: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: outOfRangeCount > 0 ? "exclamationmark.circle" : "plus.circle")
                    .font(.title3)
                    .foregroundStyle(outOfRangeCount > 0 ? HealthFolioTheme.amber : HealthFolioTheme.blue)
                    .frame(width: 44, height: 44)
                    .background((outOfRangeCount > 0 ? HealthFolioTheme.amber : HealthFolioTheme.blue).opacity(0.12), in: RoundedRectangle(cornerRadius: 16))

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(HealthFolioTheme.ink)
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .foregroundStyle(.secondary)
            }
            .padding()
            .background(HealthFolioTheme.card, in: RoundedRectangle(cornerRadius: 22))
        }
        .buttonStyle(.plain)
        .accessibilityInputLabels([title])
    }

    private var title: String {
        if outOfRangeCount > 0 {
            return outOfRangeCount == 1 ? "1 result out of range" : "\(outOfRangeCount) results out of range"
        }
        return hasRecords ? "Add another report" : "Add a report"
    }

    private var subtitle: String {
        if outOfRangeCount > 0 {
            return "Open Records to see the latest values."
        }
        return "Upload a lab report, prescription, or scan."
    }
}

#Preview {
    NextActionCard(outOfRangeCount: 2, hasRecords: true, action: {})
        .padding()
        .background(HealthFolioTheme.background)
}
