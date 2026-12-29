import SwiftUI

struct TodayNativeView: View {
    @EnvironmentObject private var model: HealthFolioAppModel
    @Binding var selectedTab: HealthFolioTab
    @State private var isShowingProfile = false
    @State private var selectedMetric: HealthMetric?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: HealthFolioTheme.spacing) {
                ProfileSwitcherNativeView()

                if model.isSignedIn {
                    HealthScoreCard()
                }

                TodayProfileContextCard(openProfile: openProfile)

                if let sessionMessage = model.sessionMessage, !sessionMessage.isEmpty {
                    if model.isSignedIn {
                        SessionStatusBanner(message: sessionMessage)
                    } else {
                        AuthRequiredCard(
                            title: "Sign in to sync records",
                            message: sessionMessage
                        )
                    }
                }

                if model.latestMetrics.isEmpty, model.isSignedIn {
                    AuthRequiredCard(
                        title: "No markers yet",
                        message: "Add a lab report to see marker results here."
                    )
                } else {
                    VStack(spacing: 10) {
                        ForEach(model.latestMetrics.prefix(4)) { metric in
                            Button {
                                selectedMetric = metric
                            } label: {
                                MarkerRow(metric: metric)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                NativeSectionHeader(title: "Next", systemImage: "target")
                NextActionCard(
                    outOfRangeCount: model.flaggedMetrics.count,
                    hasRecords: !model.records.isEmpty,
                    action: openRecords
                )
            }
            .padding()
            .padding(.bottom, 96)
        }
        .background(HealthFolioTheme.background)
        .navigationTitle("Today")
        .navigationBarTitleDisplayMode(.large)
        .refreshable {
            await model.loadLiveData()
        }
        .sheet(isPresented: $isShowingProfile) {
            NavigationStack {
                ProfileNativeView()
            }
            .presentationDetents([.large])
        }
        .sheet(item: $selectedMetric) { metric in
            NavigationStack {
                TrendDetailNativeView(metric: metric)
            }
            .presentationDetents([.large])
        }
    }

    private func openProfile() {
        isShowingProfile = true
    }

    private func openRecords() {
        selectedTab = .records
    }
}

private struct TodayProfileContextCard: View {
    @EnvironmentObject private var model: HealthFolioAppModel
    let openProfile: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 12) {
                Image(systemName: model.profile.isPrimary ? "person.crop.circle" : "person.2")
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(HealthFolioTheme.blue)
                    .frame(width: 42, height: 42)
                    .background(HealthFolioTheme.blueSoft, in: RoundedRectangle(cornerRadius: 14))

                VStack(alignment: .leading, spacing: 4) {
                    Text(displayName)
                        .font(.headline)
                        .foregroundStyle(HealthFolioTheme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(profileSubtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)

                Button("Manage", systemImage: "slider.horizontal.3", action: openProfile)
                    .labelStyle(.iconOnly)
                    .frame(minWidth: 44, minHeight: 44)
                    .accessibilityLabel("Manage profiles")
            }

            HStack(spacing: 8) {
                TodayProfileMetric(label: "Records", value: "\(model.records.count)")
                TodayProfileMetric(label: "Markers", value: "\(model.latestMetrics.count)")
                TodayProfileMetric(label: "Out of range", value: "\(model.flaggedMetrics.count)")
            }
        }
        .padding()
        .background(HealthFolioTheme.card, in: RoundedRectangle(cornerRadius: 22))
        .overlay {
            RoundedRectangle(cornerRadius: 22)
                .stroke(HealthFolioTheme.border, lineWidth: 1)
        }
    }

    private var profileSubtitle: String {
        guard model.isSignedIn else {
            return "Sign in to see this profile"
        }
        return model.profile.relationshipLabel
    }

    private var displayName: String {
        model.isSignedIn ? model.profile.displayName : "Profile"
    }
}

private struct TodayProfileMetric: View {
    let label: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(HealthFolioTheme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.78)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
        .background(HealthFolioTheme.blueSoft, in: RoundedRectangle(cornerRadius: 12))
    }
}

#Preview {
    NavigationStack {
        TodayNativeView(selectedTab: .constant(.today))
            .environmentObject(HealthFolioAppModel())
            .environmentObject(HealthFolioAppLock())
    }
}
