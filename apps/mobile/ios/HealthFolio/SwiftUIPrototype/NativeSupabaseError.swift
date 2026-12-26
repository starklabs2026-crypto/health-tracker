import Foundation

enum HealthFolioUserFacingCopy {
    static let genericRequestFailure = "HealthFolio could not complete this request. Please try again."
    static let genericOCRFailure = "OCR could not read this file. Tap Retry to run OCR again."

    static func sanitized(_ raw: String, fallback: String = genericRequestFailure) -> String {
        let message = raw.replacingOccurrences(of: "null", with: "missing value")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !message.isEmpty else { return fallback }
        if looksInternal(message) { return fallback }
        return message
    }

    static func ocrFailure(_ raw: String?) -> String {
        guard let raw, !raw.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return genericOCRFailure
        }
        let message = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if message.localizedCaseInsensitiveContains("does not look like a medical record")
            || message.localizedCaseInsensitiveContains("not a medical record")
            || message.localizedCaseInsensitiveContains("unsupported_document") {
            return "This file does not look like a medical record."
        }
        if message.localizedCaseInsensitiveContains("timed out")
            || message.localizedCaseInsensitiveContains("timeout") {
            return "OCR timed out. Tap Retry to try this document again."
        }
        if looksInternal(message) { return genericOCRFailure }
        return sanitized(message, fallback: genericOCRFailure)
    }

    static func looksInternal(_ message: String) -> Bool {
        let lower = message.lowercased()
        if message.hasPrefix("{") || message.hasPrefix("[") { return true }
        let markers = [
            "supabase",
            "openai",
            "jwt",
            "pgrst",
            "postgres",
            "sqlstate",
            "row-level security",
            "duplicate key",
            "null value in column",
            "violates",
            "stack",
            "exception",
            "econn",
            "fetch failed",
            "unexpected token",
            "internal server",
            "service role",
            "api key",
            "bearer "
        ]
        return markers.contains { lower.contains($0) }
    }
}

enum NativeSupabaseError: LocalizedError {
    case missingSession
    case emptyFile
    case fileUnavailable
    case fileTooLarge
    case unsupportedFileType
    case uploadProcessing(documentId: UUID, message: String)
    case ocrProcessing(documentId: UUID, message: String)
    case backend(String)
    case http(statusCode: Int, message: String)
    case recoveryLinkExpired(String)

    var indicatesCompletedAccountDeletion: Bool {
        switch self {
        case .missingSession:
            true
        case let .http(statusCode, _):
            statusCode == 401 || statusCode == 404
        default:
            false
        }
    }

    var errorDescription: String? {
        switch self {
        case .missingSession:
            "Sign in once from HealthFolio, then try the upload again."
        case .emptyFile:
            "The selected file was empty. Choose the original PDF or image again."
        case .fileUnavailable:
            "The original file is not available from this device."
        case .fileTooLarge:
            "This file is larger than 25 MB. Choose a smaller PDF, JPG, or PNG."
        case .unsupportedFileType:
            "This file type is not supported. Choose a PDF, JPG, or PNG."
        case let .uploadProcessing(_, message):
            HealthFolioUserFacingCopy.sanitized(message, fallback: "The file was uploaded, but HealthFolio could not finish processing it. Tap Retry to try again.")
        case let .ocrProcessing(_, message):
            HealthFolioUserFacingCopy.ocrFailure(message)
        case let .backend(message):
            HealthFolioUserFacingCopy.sanitized(message, fallback: "HealthFolio could not process this upload.")
        case let .http(_, message):
            HealthFolioUserFacingCopy.sanitized(message)
        case .recoveryLinkExpired:
            "This reset link is invalid or has expired. Send a new link and open the newest email."
        }
    }
}
