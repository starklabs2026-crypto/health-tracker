import Foundation

enum FindingsSearch {
    static func matches(query: String, name: String, parameterId: String) -> Bool {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return true }
        return searchableText(name: name, parameterId: parameterId).localizedStandardContains(trimmed)
    }

    static func searchableText(name: String, parameterId: String) -> String {
        ([name, parameterId.replacingOccurrences(of: "-", with: " ")] + aliases(for: parameterId, name: name))
            .joined(separator: " ")
    }

    static func aliases(for parameterId: String, name: String) -> [String] {
        let key = parameterId.lowercased()
        if let known = aliasMap[key] {
            return known
        }
        let lowered = name.lowercased()
        if lowered.contains("hemoglobin"), !lowered.contains("glycated") {
            return ["hb", "hgb", "haemoglobin"]
        }
        if lowered.contains("thyroid stimulating") || lowered.contains("tsh") {
            return ["tsh"]
        }
        return []
    }

    private static let aliasMap: [String: [String]] = [
        "hemoglobin": ["hb", "hgb", "haemoglobin"],
        "tsh": ["tsh", "thyroid stimulating hormone", "thyroid"],
        "platelet-count": ["plt", "platelets", "platelet"],
        "total-wbc-count": ["wbc", "tlc", "leukocytes", "white blood cells"],
        "total-rbc-count": ["rbc", "red blood cells"],
        "hba1c": ["a1c", "hba1c"],
        "beta-hcg": ["hcg", "beta hcg"],
        "urine-specific-gravity": ["sg", "specific gravity"],
        "hdl-cholesterol": ["hdl"],
        "ldl-cholesterol": ["ldl"],
        "total-cholesterol": ["tc", "cholesterol"]
    ]
}
