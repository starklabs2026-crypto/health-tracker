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
        expect(HealthRecordKind.fromDocumentType("CT Scan") == .imagingReport, "legacy CT Scan types must map to scans")
        expect(HealthRecordKind.fromDocumentType("MRI") == .imagingReport, "MRI types must map to scans")
        expect(HealthRecordKind.fromDocumentType("X-Ray") == .imagingReport, "X-Ray types must map to scans")
        expect(HealthRecordKind.fromDocumentType("Blood Report") == .labReport, "legacy blood report types must map to lab reports")
        expect(
            HealthRecordKind.resolved(documentType: "other", fileName: "rx-follow-up.jpg") == .prescription,
            "an uncategorized prescription filename must appear under prescriptions"
        )
        expect(
            HealthRecordKind.resolved(documentType: "other", notes: "Original file: ultrasound-pelvis.pdf") == .imagingReport,
            "an uncategorized ultrasound filename must appear under scans"
        )
        expect(
            HealthRecordKind.resolved(documentType: "other", labName: "CBC blood report") == .labReport,
            "an uncategorized blood report must appear under lab reports"
        )
        expect(
            HealthRecordKind.infer(from: "scan.jpg") == .other,
            "a generic camera scan filename must not be treated as imaging"
        )
        expect(HealthRecordKind.labReport.label == "Reports", "lab reports must use the Reports chip label")
        expect(HealthRecordKind.imagingReport.label == "Scans", "imaging must use the Scans chip label")
        print("HealthFolio record search tests passed.")
    }

    private static func expect(_ condition: Bool, _ message: String) {
        if !condition {
            fputs("FAIL: \(message)\n", stderr)
            exit(1)
        }
    }
}
