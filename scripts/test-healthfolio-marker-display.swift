import Foundation

@main
struct MarkerDisplayTests {
    static func main() {
        let gravity = MarkerDisplay.normalize(
            parameterId: "urine-specific-gravity",
            name: "Urine Specific Gravity",
            value: 1.01,
            unit: "",
            rangeLow: 1.005,
            rangeHigh: 1.03
        )
        expect(gravity.valueText == "1.010", "specific gravity value should keep 3 decimals, got \(gravity.valueText)")
        expect(gravity.rangeLabel == "1.005–1.030", "specific gravity range should keep 3 decimals, got \(gravity.rangeLabel ?? "nil")")

        let platelets = MarkerDisplay.normalize(
            parameterId: "platelet-count",
            name: "Platelet Count",
            value: 290,
            unit: "cells/µL",
            rangeLow: 150_000,
            rangeHigh: 450_000,
            storedFlag: "low"
        )
        expect(platelets.value == 290_000, "legacy platelet 290 should scale to 290000")
        expect(platelets.valueText == "290,000 cells/µL", "platelet display mismatch: \(platelets.valueText)")
        expect(platelets.statusLabel == "In range", "scaled platelets should be in range")
        expect(platelets.rangeLabel == "150,000–450,000 cells/µL", "platelet range mismatch: \(platelets.rangeLabel ?? "nil")")

        let hcg = MarkerDisplay.normalize(
            parameterId: "beta-hcg",
            name: "Beta hCG",
            value: 14.65,
            unit: "µmol/L",
            rangeLow: nil,
            rangeHigh: 5
        )
        expect(hcg.valueText == "14.65 mIU/mL", "hCG unit should display as mIU/mL, got \(hcg.valueText)")
        expect(hcg.rangeLabel == "≤ 5 mIU/mL", "hCG range should use ≤, got \(hcg.rangeLabel ?? "nil")")
        expect(hcg.statusLabel == "Above range", "hCG 14.65 should be above range")

        let hemoglobin = MarkerDisplay.normalize(
            parameterId: "hemoglobin",
            name: "Hemoglobin",
            value: 13.2,
            unit: "g/dL",
            rangeLow: 12,
            rangeHigh: 15.5
        )
        expect(hemoglobin.statusLabel == "In range", "hemoglobin in range")
        expect(hemoglobin.valueText == "13.2 g/dL", "hemoglobin unit mismatch: \(hemoglobin.valueText)")

        let unknown = MarkerDisplay.normalize(
            parameterId: "custom",
            name: "Custom marker",
            value: 4,
            unit: "x",
            rangeLow: nil,
            rangeHigh: nil,
            storedFlag: "unknown"
        )
        expect(unknown.statusLabel == nil, "markers without a range should have no status")

        expect(FindingsSearch.matches(query: "TSH", name: "Thyroid Stimulating Hormone", parameterId: "tsh"), "TSH alias should match")
        expect(FindingsSearch.matches(query: "Hb", name: "Hemoglobin", parameterId: "hemoglobin"), "Hb alias should match")
        expect(!FindingsSearch.matches(query: "glucose", name: "Hemoglobin", parameterId: "hemoglobin"), "unrelated query should not match")

        print("marker display tests passed")
    }

    private static func expect(_ condition: Bool, _ message: String) {
        if !condition {
            fputs("FAIL: \(message)\n", stderr)
            exit(1)
        }
    }
}
