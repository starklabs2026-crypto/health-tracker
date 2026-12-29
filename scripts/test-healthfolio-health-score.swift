import Foundation

@main
struct HealthScoreTests {
    static func main() {
        let nowFormatter = ISO8601DateFormatter()
        nowFormatter.formatOptions = [.withInternetDateTime]
        let now = nowFormatter.date(from: "2026-12-29T00:00:00Z")!

        let empty = HealthScore.compute([], now: now)
        expect(empty.status == .insufficientData && empty.total == nil, "empty readings should have no score")

        let unknown = HealthScore.compute(panel(["unknown", "unknown"]), now: now)
        expect(unknown.status == .insufficientData && unknown.total == nil && unknown.latestMarkers == 2, "unknown ranges should have no score")

        let allNormal = HealthScore.compute(panel(Array(repeating: "normal", count: 10)), now: now)
        let mostlyNormal = HealthScore.compute(panel(Array(repeating: "normal", count: 8) + ["high", "low"]), now: now)
        let mixed = HealthScore.compute(
            panel(Array(repeating: "normal", count: 6) + ["high", "high", "low", "critical"]),
            now: now
        )
        expect(allNormal.total == 100, "all normal should score 100, got \(String(describing: allNormal.total))")
        expect(mostlyNormal.total == 88, "mostly normal should score 88, got \(String(describing: mostlyNormal.total))")
        expect(mixed.total == 73, "mixed panel should score 73, got \(String(describing: mixed.total))")
        expect(Set([allNormal.total, mostlyNormal.total, mixed.total]).count == 3, "different panels should score differently")

        let high = HealthScore.compute(panel(["normal", "high"]), now: now)
        let critical = HealthScore.compute(panel(["normal", "critical"]), now: now)
        expect((critical.total ?? 0) < (high.total ?? 0), "critical should score below high")

        let glucose = [
            reading("glucose", "high", "2026-01-10T00:00:00Z"),
            reading("glucose", "normal", "2026-12-10T00:00:00Z"),
            reading("glucose", "low", "2025-06-10T00:00:00Z"),
        ]
        expect(HealthScore.latestReadingsByParameter(glucose).count == 1, "latest per marker should keep one reading")
        let latestOnly = HealthScore.compute(glucose, now: now)
        expect(latestOnly.total == 100 && latestOnly.rangedLatest == 1, "latest normal glucose should score 100")

        let dismissed = HealthScore.compute([
            reading("a", "normal", "2026-12-01T00:00:00Z"),
            reading("b", "critical", "2026-12-02T00:00:00Z", status: "dismissed"),
        ], now: now)
        expect(dismissed.total == 100, "dismissed readings should be ignored")

        let flags = Array(repeating: "normal", count: 8) + ["high", "low"]
        let recent = HealthScore.compute(panel(flags, recordedAt: "2026-11-01T00:00:00Z"), now: now)
        let old = HealthScore.compute(panel(flags, recordedAt: "2025-06-01T00:00:00Z"), now: now)
        let veryOld = HealthScore.compute(panel(flags, recordedAt: "2022-03-26T00:00:00Z"), now: now)
        expect(recent.recencyFactor == 1, "recent results should not be discounted")
        expect((old.total ?? 0) < (recent.total ?? 0), "results over a year old should score lower")
        expect((veryOld.total ?? 0) < (old.total ?? 0), "results over two years old should score lower still")
        expect(veryOld.recencyLabel == "Latest results are over 2 years old", "very old label mismatch")

        let summary = HealthScore.compute(panel(["normal", "normal", "low", "unknown"]), now: now)
        expect(
            summary.rangedLatest == 3 && summary.inRangeLatest == 2 && summary.flaggedLatest == 1 && summary.latestMarkers == 4,
            "summary counts mismatch"
        )

        print("health score tests passed")
    }

    private static func reading(
        _ parameterId: String,
        _ rangeFlag: String,
        _ recordedAt: String,
        status: String = "confirmed"
    ) -> HealthScore.Reading {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return HealthScore.Reading(
            parameterId: parameterId,
            rangeFlag: rangeFlag,
            recordedAt: formatter.date(from: recordedAt)!,
            status: status
        )
    }

    private static func panel(_ flags: [String], recordedAt: String = "2026-12-01T00:00:00Z") -> [HealthScore.Reading] {
        flags.enumerated().map { reading("p\($0.offset)", $0.element, recordedAt) }
    }

    private static func expect(_ condition: Bool, _ message: String) {
        if !condition {
            fputs("FAIL: \(message)\n", stderr)
            exit(1)
        }
    }
}
