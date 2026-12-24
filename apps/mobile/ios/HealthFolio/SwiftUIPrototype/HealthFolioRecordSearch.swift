import Foundation

enum HealthFolioRecordSearch {
    static func matches(
        query: String,
        title: String,
        subtitle: String,
        category: HealthRecordKind,
        statusLabel: String,
        fileName: String,
        notes: String,
        metricNames: [String]
    ) -> Bool {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return true }
        return searchableText(
            title: title,
            subtitle: subtitle,
            category: category,
            statusLabel: statusLabel,
            fileName: fileName,
            notes: notes,
            metricNames: metricNames
        ).localizedStandardContains(trimmed)
    }

    static func searchableText(
        title: String,
        subtitle: String,
        category: HealthRecordKind,
        statusLabel: String,
        fileName: String,
        notes: String,
        metricNames: [String]
    ) -> String {
        (
            [
                title,
                subtitle,
                category.label,
                category.fullLabel,
                category.rawValue,
                statusLabel,
                fileName,
                notes,
                metricNames.joined(separator: " ")
            ] + category.searchAliases
        ).joined(separator: " ")
    }
}

extension HealthRecordKind {
    var searchAliases: [String] {
        switch self {
        case .all:
            []
        case .labReport:
            ["blood", "lab", "lab report", "blood report", "cbc"]
        case .prescription:
            ["prescription", "prescriptions", "rx", "medicine", "medication", "medicines", "drug"]
        case .imagingReport:
            ["imaging", "xray", "x-ray", "ct", "mri", "scan"]
        case .dischargeSummary:
            ["surgery", "discharge", "hospital"]
        case .vaccinationRecord:
            ["vaccine", "vaccination", "vaccines"]
        case .other:
            ["report", "note", "document"]
        }
    }

    static func fromDocumentType(_ raw: String?) -> HealthRecordKind {
        let value = (raw ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: "-", with: "_")
            .replacingOccurrences(of: " ", with: "_")
        switch value {
        case "lab_report", "lab", "blood", "blood_report":
            return .labReport
        case "prescription", "prescriptions", "rx", "medicine", "medication":
            return .prescription
        case "imaging_report", "imaging", "xray", "x_ray", "ct", "mri", "scan":
            return .imagingReport
        case "discharge_summary", "discharge", "surgery":
            return .dischargeSummary
        case "vaccination_record", "vaccine", "vaccination":
            return .vaccinationRecord
        default:
            return .other
        }
    }
}
