import Foundation

/// Health score shown on the native Today screen.
///
/// Matches `apps/mobile/src/lib/healthScore.ts`: latest ranged marker share,
/// with high/low at 0.4, critical at 0.1, and a small recency discount.
enum HealthScore {
    static let highLowWeight = 0.4
    static let criticalWeight = 0.1
    private static let day: TimeInterval = 24 * 60 * 60

    struct Reading: Equatable {
        var parameterId: String
        var rangeFlag: String?
        var recordedAt: Date
        var status: String?
    }

    struct Result: Equatable {
        enum Status: Equatable {
            case ready
            case insufficientData
        }

        var status: Status
        var total: Int?
        var latestMarkers: Int
        var rangedLatest: Int
        var inRangeLatest: Int
        var flaggedLatest: Int
        var criticalLatest: Int
        var markerScore: Int?
        var recencyFactor: Double
        var latestRecordedAt: Date?
        var recencyLabel: String
    }

    static func rangeWeight(_ flag: String?) -> Double? {
        switch normalize(flag) {
        case "normal": 1
        case "high", "low": highLowWeight
        case "critical": criticalWeight
        default: nil
        }
    }

    static func recencyFactor(daysSinceLatest: Int?) -> Double {
        guard let daysSinceLatest else { return 1 }
        if daysSinceLatest <= 365 { return 1 }
        if daysSinceLatest <= 730 { return 0.96 }
        return 0.92
    }

    static func latestReadingsByParameter(_ readings: [Reading]) -> [Reading] {
        var latest: [String: Reading] = [:]
        for reading in readings {
            if normalize(reading.status) == "dismissed" { continue }
            guard let existing = latest[reading.parameterId] else {
                latest[reading.parameterId] = reading
                continue
            }
            if reading.recordedAt > existing.recordedAt {
                latest[reading.parameterId] = reading
            }
        }
        return Array(latest.values)
    }

    static func compute(_ readings: [Reading], now: Date = Date()) -> Result {
        let latest = latestReadingsByParameter(readings)
        let ranged = latest.filter { rangeWeight($0.rangeFlag) != nil }
        let inRangeLatest = ranged.filter { normalize($0.rangeFlag) == "normal" }.count
        let criticalLatest = ranged.filter { normalize($0.rangeFlag) == "critical" }.count
        let flaggedLatest = ranged.count - inRangeLatest

        if ranged.isEmpty {
            return Result(
                status: .insufficientData,
                total: nil,
                latestMarkers: latest.count,
                rangedLatest: 0,
                inRangeLatest: 0,
                flaggedLatest: 0,
                criticalLatest: 0,
                markerScore: nil,
                recencyFactor: 1,
                latestRecordedAt: nil,
                recencyLabel: latest.isEmpty ? "No marker results yet" : "No reference ranges for these results"
            )
        }

        let weightSum = ranged.reduce(0.0) { $0 + (rangeWeight($1.rangeFlag) ?? 0) }
        let markerAverage = weightSum / Double(ranged.count)
        let markerScore = Int((markerAverage * 100).rounded())

        let newest = ranged.map(\.recordedAt).max()
        let daysSinceLatest: Int?
        if let newest {
            daysSinceLatest = Int(floor(now.timeIntervalSince(newest) / day))
        } else {
            daysSinceLatest = nil
        }
        let factor = recencyFactor(daysSinceLatest: daysSinceLatest)
        let total = min(100, max(0, Int((markerAverage * 100 * factor).rounded())))

        var recencyLabel = "Based on latest marker results"
        if let daysSinceLatest, daysSinceLatest > 730 {
            recencyLabel = "Latest results are over 2 years old"
        } else if let daysSinceLatest, daysSinceLatest > 365 {
            recencyLabel = "Latest results are over a year old"
        }

        return Result(
            status: .ready,
            total: total,
            latestMarkers: latest.count,
            rangedLatest: ranged.count,
            inRangeLatest: inRangeLatest,
            flaggedLatest: flaggedLatest,
            criticalLatest: criticalLatest,
            markerScore: markerScore,
            recencyFactor: factor,
            latestRecordedAt: newest,
            recencyLabel: recencyLabel
        )
    }

    private static func normalize(_ value: String?) -> String {
        value?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() ?? ""
    }
}
