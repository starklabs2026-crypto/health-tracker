import Foundation

enum HealthRecordKind: String, CaseIterable, Identifiable, Hashable {
    case all
    case labReport
    case prescription
    case imagingReport
    case dischargeSummary
    case vaccinationRecord
    case other

    var id: String { rawValue }

    var label: String {
        switch self {
        case .all: "All"
        case .labReport: "Reports"
        case .prescription: "Prescriptions"
        case .imagingReport: "Scans"
        case .dischargeSummary: "Surgery"
        case .vaccinationRecord: "Vaccines"
        case .other: "Other"
        }
    }

    var fullLabel: String {
        switch self {
        case .all: "All records"
        case .labReport: "Lab reports"
        case .prescription: "Prescriptions"
        case .imagingReport: "Scans and imaging"
        case .dischargeSummary: "Surgery"
        case .vaccinationRecord: "Vaccination"
        case .other: "Other reports"
        }
    }

    var symbol: String {
        switch self {
        case .all: "tray.full"
        case .labReport: "drop"
        case .prescription: "pills"
        case .imagingReport: "waveform.path.ecg.rectangle"
        case .dischargeSummary: "cross.case"
        case .vaccinationRecord: "syringe"
        case .other: "doc.text"
        }
    }

    var storedDocumentType: String {
        switch self {
        case .labReport: "lab_report"
        case .prescription: "prescription"
        case .imagingReport: "imaging_report"
        case .dischargeSummary: "discharge_summary"
        case .vaccinationRecord: "vaccination_record"
        case .all, .other: "other"
        }
    }

    static var assignableCases: [HealthRecordKind] {
        allCases.filter { $0 != .all }
    }

    static func fromDocumentType(_ raw: String?) -> HealthRecordKind {
        let value = normalize(raw)
        switch value {
        case "lab_report", "lab", "labs", "blood", "blood_report", "blood_reports", "lab_reports", "pathology", "biochemistry":
            return .labReport
        case "prescription", "prescriptions", "rx", "medicine", "medication", "medications":
            return .prescription
        case "imaging_report", "imaging", "xray", "x_ray", "ct", "ct_scan", "mri", "scan", "scans", "ultrasound", "usg", "radiology":
            return .imagingReport
        case "discharge_summary", "discharge", "surgery":
            return .dischargeSummary
        case "vaccination_record", "vaccine", "vaccines", "vaccination":
            return .vaccinationRecord
        default:
            if value.contains("prescription") { return .prescription }
            if value.contains("imaging") || value.contains("xray") || value.contains("x_ray") || value.contains("mri") || value.contains("ultrasound") || value.contains("ct_scan") {
                return .imagingReport
            }
            if value.contains("blood") || value.contains("lab_report") || value.contains("pathology") {
                return .labReport
            }
            if value.contains("discharge") || value.contains("surgery") { return .dischargeSummary }
            if value.contains("vaccin") { return .vaccinationRecord }
            return .other
        }
    }

    static func infer(from text: String) -> HealthRecordKind {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return .other }
        if matches(value, #"\b(vaccines?|vaccinations?|immuni[sz]ations?)\b"#) { return .vaccinationRecord }
        if matches(value, #"\b(discharge(?:\s+summary)?|surgery|surgical|operative)\b"#) { return .dischargeSummary }
        if matches(value, #"\b(rx|prescriptions?|medications?|medicines?|dosage|sig|tablets?|capsules?|syrups?)\b"#) ||
            matches(value, #"\b(tab|cap)\."#) ||
            matches(value, #"\b(od|bd|tds|qid|hs|sos)\b"#) {
            return .prescription
        }
        if matches(value, #"\b(x-?rays?|mri|ultrasounds?|sonography|usg|radiology|mammograms?|dexa|ecg|ekg|echocardiograms?|echos?)\b"#) ||
            matches(value, #"\bct(?:\s|-)?scans?\b"#) ||
            matches(value, #"\bpet(?:\s|-)?scans?\b"#) ||
            matches(value, #"\bct\b"#) {
            return .imagingReport
        }
        if matches(value, #"\b(blood reports?|lab reports?|cbc|lipid|hba1c|thyroid|tsh|lft|kft|pathology|biochemistry|urine|haemoglobin|hemoglobin|blood work)\b"#) ||
            matches(value, #"\b(blood|lab|labs)\b"#) {
            return .labReport
        }
        return .other
    }

    static func resolved(
        documentType: String?,
        title: String = "",
        fileName: String = "",
        notes: String = "",
        labName: String? = nil
    ) -> HealthRecordKind {
        let stored = fromDocumentType(documentType)
        if stored != .other { return stored }
        return infer(from: [title, fileName, notes, labName ?? ""].joined(separator: " "))
    }

    private static func normalize(_ raw: String?) -> String {
        (raw ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: "[^a-z0-9]+", with: "_", options: .regularExpression)
            .trimmingCharacters(in: CharacterSet(charactersIn: "_"))
    }

    private static func matches(_ text: String, _ pattern: String) -> Bool {
        text.range(of: pattern, options: [.regularExpression, .caseInsensitive]) != nil
    }
}
