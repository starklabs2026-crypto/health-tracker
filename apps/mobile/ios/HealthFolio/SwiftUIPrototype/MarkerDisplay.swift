import Foundation

/// Display and status rules for marker values on the shipping iOS app.
enum MarkerDisplay {
    struct Normalized: Equatable {
        var value: Double?
        var unit: String?
        var rangeLow: Double?
        var rangeHigh: Double?
        var rangeLabel: String?
        var rangeFlag: String?
        var valueText: String
        var statusLabel: String?
    }

    static func normalize(
        parameterId: String,
        name: String,
        value: Double?,
        unit: String?,
        rangeLow: Double?,
        rangeHigh: Double?,
        qualitativeRange: String? = nil,
        storedFlag: String? = nil
    ) -> Normalized {
        let displayUnit = preferredUnit(parameterId: parameterId, name: name, unit: unit)
        var displayValue = value
        let low = rangeLow
        let high = rangeHigh

        if let value, shouldScaleCount(parameterId: parameterId, name: name, value: value, unit: displayUnit, rangeLow: low, rangeHigh: high) {
            displayValue = (value * 1_000).rounded()
        }

        let flag = resolvedFlag(value: displayValue, rangeLow: low, rangeHigh: high, storedFlag: storedFlag)
        let rangeLabel: String?
        if let qualitativeRange, !qualitativeRange.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, low == nil, high == nil {
            rangeLabel = qualitativeRange
        } else {
            rangeLabel = formatRange(low: low, high: high, unit: displayUnit, parameterId: parameterId, name: name)
        }

        return Normalized(
            value: displayValue,
            unit: displayUnit,
            rangeLow: low,
            rangeHigh: high,
            rangeLabel: rangeLabel,
            rangeFlag: flag,
            valueText: formatValue(displayValue, unit: displayUnit, parameterId: parameterId, name: name),
            statusLabel: statusLabel(for: flag)
        )
    }

    static func statusLabel(for flag: String?) -> String? {
        switch flag?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
        case "normal": "In range"
        case "high", "critical": "Above range"
        case "low": "Below range"
        default: nil
        }
    }

    static func formatValue(_ value: Double?, unit: String?, parameterId: String, name: String) -> String {
        guard let value, value.isFinite else { return "—" }
        let number = formatNumber(value, parameterId: parameterId, name: name)
        let cleanUnit = displayUnit(unit)
        return cleanUnit.isEmpty ? number : "\(number) \(cleanUnit)"
    }

    static func formatRange(low: Double?, high: Double?, unit: String?, parameterId: String, name: String) -> String? {
        let cleanUnit = displayUnit(unit)
        let suffix = cleanUnit.isEmpty ? "" : " \(cleanUnit)"
        switch (low, high) {
        case let (.some(min), .some(max)):
            return "\(formatNumber(min, parameterId: parameterId, name: name))–\(formatNumber(max, parameterId: parameterId, name: name))\(suffix)"
        case let (.some(min), nil):
            return "≥ \(formatNumber(min, parameterId: parameterId, name: name))\(suffix)"
        case let (nil, .some(max)):
            return "≤ \(formatNumber(max, parameterId: parameterId, name: name))\(suffix)"
        case (nil, nil):
            return nil
        }
    }

    static func formatNumber(_ value: Double, parameterId: String, name: String) -> String {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en_US")
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = abs(value) >= 1_000
        if isSpecificGravity(parameterId: parameterId, name: name) {
            formatter.minimumFractionDigits = 3
            formatter.maximumFractionDigits = 3
        } else if value.rounded() == value, abs(value) >= 100 {
            formatter.minimumFractionDigits = 0
            formatter.maximumFractionDigits = 0
        } else if abs(value) >= 100 {
            formatter.minimumFractionDigits = 0
            formatter.maximumFractionDigits = 1
        } else if abs(value) >= 10 {
            formatter.minimumFractionDigits = 0
            formatter.maximumFractionDigits = 2
        } else {
            formatter.minimumFractionDigits = 0
            formatter.maximumFractionDigits = 2
        }
        return formatter.string(from: NSNumber(value: value)) ?? String(value)
    }

    static func displayUnit(_ unit: String?) -> String {
        guard var value = unit?.trimmingCharacters(in: .whitespacesAndNewlines), !value.isEmpty else { return "" }
        value = value.replacingOccurrences(of: "μ", with: "µ")
        let compact = value.lowercased().replacingOccurrences(of: " ", with: "")
        switch compact {
        case "ul", "µl", "/ul", "/µl", "cells/ul", "cells/µl", "cells/cumm", "/cumm":
            return "cells/µL"
        case "miu/ml", "miu/ml.", "uiu/ml":
            return "mIU/mL"
        case "g/dl":
            return "g/dL"
        case "mg/dl":
            return "mg/dL"
        case "mmol/l":
            return "mmol/L"
        case "umol/l", "µmol/l":
            return "µmol/L"
        case "iu/l", "u/l":
            return "U/L"
        default:
            return value
                .replacingOccurrences(of: "uL", with: "µL")
                .replacingOccurrences(of: "ul", with: "µL")
        }
    }

    private static func preferredUnit(parameterId: String, name: String, unit: String?) -> String? {
        if isHCG(parameterId: parameterId, name: name) {
            return "mIU/mL"
        }
        let displayed = displayUnit(unit)
        return displayed.isEmpty ? unit : displayed
    }

    private static func shouldScaleCount(
        parameterId: String,
        name: String,
        value: Double,
        unit: String?,
        rangeLow: Double?,
        rangeHigh: Double?
    ) -> Bool {
        guard isCountMarker(parameterId: parameterId, name: name) else { return false }
        guard value > 0, value < 1_000 else { return false }
        let rangeAnchor = rangeHigh ?? rangeLow ?? 0
        guard rangeAnchor >= 1_000 else { return false }
        let unitToken = displayUnit(unit).lowercased()
        return unitToken.isEmpty || unitToken.contains("µl") || unitToken.contains("cell")
    }

    private static func resolvedFlag(value: Double?, rangeLow: Double?, rangeHigh: Double?, storedFlag: String?) -> String? {
        if let value, rangeLow != nil || rangeHigh != nil {
            if let rangeLow, value < rangeLow { return "low" }
            if let rangeHigh, value > rangeHigh { return "high" }
            return "normal"
        }
        let stored = storedFlag?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if stored == "unknown" || stored?.isEmpty == true { return nil }
        return stored
    }

    private static func isCountMarker(parameterId: String, name: String) -> Bool {
        let token = "\(parameterId) \(name)".lowercased()
        return token.contains("platelet")
            || token.contains("wbc")
            || token.contains("rbc")
            || token.contains("leukocyte")
            || parameterId == "platelet-count"
            || parameterId == "total-wbc-count"
            || parameterId == "total-rbc-count"
    }

    private static func isHCG(parameterId: String, name: String) -> Bool {
        let token = "\(parameterId) \(name)".lowercased()
        return token.contains("hcg")
    }

    private static func isSpecificGravity(parameterId: String, name: String) -> Bool {
        let token = "\(parameterId) \(name)".lowercased()
        return token.contains("specific-gravity") || token.contains("specific gravity")
    }
}
