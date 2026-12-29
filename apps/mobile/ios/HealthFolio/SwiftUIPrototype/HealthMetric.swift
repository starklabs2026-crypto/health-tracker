import Foundation
import SwiftUI

struct HealthMetric: Identifiable, Hashable {
    enum Status: Hashable {
        case normal
        case attention
        case review

        var tint: Color {
            switch self {
            case .normal: HealthFolioTheme.green
            case .attention: HealthFolioTheme.amber
            case .review: HealthFolioTheme.blue
            }
        }

        var label: String {
            switch self {
            case .normal: "In range"
            case .attention: "Out of range"
            case .review: ""
            }
        }
    }

    let id: UUID
    let parameterId: String
    let recordId: UUID?
    let sourceTitle: String?
    let name: String
    let value: String
    let numericValue: Double?
    let unit: String?
    let trend: String
    let status: Status
    let referenceRangeLabel: String?
    let referenceLow: Double?
    let referenceHigh: Double?
    let panel: String?
    let recordedAt: Date
    /// Original range flag from the reading (`normal`, `high`, `low`, `critical`, `unknown`).
    let rangeFlag: String?
    /// Reading status from the database. Dismissed readings are ignored by the health score.
    let readingStatus: String?

    init(
        id: UUID = UUID(),
        parameterId: String? = nil,
        recordId: UUID? = nil,
        sourceTitle: String? = nil,
        name: String,
        value: String,
        numericValue: Double? = nil,
        unit: String? = nil,
        trend: String,
        status: Status,
        referenceRangeLabel: String? = nil,
        referenceLow: Double? = nil,
        referenceHigh: Double? = nil,
        panel: String? = nil,
        recordedAt: Date = Date.now,
        rangeFlag: String? = nil,
        readingStatus: String? = nil
    ) {
        self.id = id
        self.parameterId = parameterId ?? name.lowercased().replacingOccurrences(of: " ", with: "-")
        self.recordId = recordId
        self.sourceTitle = sourceTitle
        self.name = name
        self.value = value
        self.numericValue = numericValue
        self.unit = unit
        self.trend = trend
        self.status = status
        self.referenceRangeLabel = referenceRangeLabel
        self.referenceLow = referenceLow
        self.referenceHigh = referenceHigh
        self.panel = panel
        self.recordedAt = recordedAt
        self.rangeFlag = rangeFlag ?? Self.inferredRangeFlag(from: status)
        self.readingStatus = readingStatus
    }

    private static func inferredRangeFlag(from status: Status) -> String {
        switch status {
        case .normal: "normal"
        case .attention: "high"
        case .review: "unknown"
        }
    }
}
