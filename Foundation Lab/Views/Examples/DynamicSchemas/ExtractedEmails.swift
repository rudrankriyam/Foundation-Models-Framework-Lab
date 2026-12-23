//
//  ExtractedEmails.swift
//  FoundationLab
//

import Foundation

/// Compares the email addresses in a generated result with the text they came from.
///
/// A `.pattern` guide cannot do this. The model must match the pattern, so it changes an address
/// that does not fit (`o'brien@example.ie`) and invents one where the text has none.
nonisolated enum ExtractedEmails {
    /// Adds a warning to `json` if it has addresses that are not in `source`.
    static func flagUnknown(in json: String, source: String) -> String {
        let unknown = unknown(in: json, source: source)
        guard !unknown.isEmpty else { return json }
        return "\(json)\n\nNot in the source text, so do not use: \(unknown.joined(separator: ", "))"
    }

    static func unknown(in json: String, source: String) -> [String] {
        guard let object = try? JSONSerialization.jsonObject(with: Data(json.utf8)) else { return [] }
        let known = Set(source.split { $0.isWhitespace || ",;:<>()[]\"".contains($0) }.map {
            $0.trimmingCharacters(in: CharacterSet(charactersIn: ".!?")).lowercased()
        })
        return emails(in: object).filter { !known.contains($0.lowercased()) }
    }

    private static func emails(in value: Any) -> [String] {
        switch value {
        case let object as [String: Any]:
            object.sorted { $0.key < $1.key }.flatMap { key, value in
                if key.lowercased().hasSuffix("email"), let email = value as? String { return [email] }
                return emails(in: value)
            }
        case let array as [Any]:
            array.flatMap { emails(in: $0) }
        default:
            []
        }
    }
}
