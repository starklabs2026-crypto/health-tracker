import Foundation

@main
struct HealthFolioRecordSearchTests {
    static func main() {
        let prescriptionHaystack = HealthFolioRecordSearch.searchableText(
            title: "Apollo Pharmacy",
            subtitle: "Prescriptions · 10 Sep 2026",
            category: .prescription,
            statusLabel: "Ready",
            fileName: "scan.jpg",
            notes: "Take as directed.",
            metricNames: []
        )
        expect(prescriptionHaystack.localizedStandardContains("prescription"), "category aliases must include prescription")
        expect(
            HealthFolioRecordSearch.matches(
                query: "prescription",
                title: "Apollo Pharmacy",
                subtitle: "Prescriptions · 10 Sep 2026",
                category: .prescription,
                statusLabel: "Ready",
                fileName: "scan.jpg",
                notes: "Take as directed.",
                metricNames: []
            ),
            "searching prescription must find a prescription record even when the title is a pharmacy name"
        )
        expect(
            HealthFolioRecordSearch.matches(
                query: "rx",
                title: "City clinic",
                subtitle: "Other reports · 10 Sep 2026",
                category: .prescription,
                statusLabel: "Ready",
                fileName: "IMG_1001.jpg",
                notes: "",
                metricNames: []
            ),
            "rx must match prescription records"
        )
        expect(
            !HealthFolioRecordSearch.matches(
                query: "prescription",
                title: "CBC report",
                subtitle: "Blood reports · 10 Sep 2026",
                category: .labReport,
                statusLabel: "Ready",
                fileName: "cbc.pdf",
                notes: "Haemoglobin 13.2",
                metricNames: ["Haemoglobin"]
            ),
            "a blood report must not match a prescription search"
        )
        expect(HealthRecordKind.fromDocumentType("Prescription") == .prescription, "document type matching must be case-insensitive")
        expect(HealthRecordKind.fromDocumentType("rx") == .prescription, "rx document types must map to prescriptions")
        print("HealthFolio record search tests passed.")
    }

    private static func expect(_ condition: Bool, _ message: String) {
        if !condition {
            fputs("FAIL: \(message)\n", stderr)
            exit(1)
        }
    }
}
