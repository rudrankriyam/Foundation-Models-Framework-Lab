//
//  ExtractedContactDetails.swift
//  FoundationLab
//

import Foundation

/// Compares the email addresses and phone numbers in a generated result with the text they came from.
///
/// A `.pattern` guide cannot do this. The model must match the pattern, so it changes a value
/// that does not fit: `+44 20 7946 0958` becomes `(020) 794-6094` with a pattern for US numbers.
nonisolated enum ExtractedContactDetails {
    /// Adds a warning to `json` if it has addresses or phone numbers that are not in `source`.
    static func flagUnknown(in json: String, source: String) -> String {
        let unknown = unknown(in: json, source: source)
        guard !unknown.isEmpty else { return json }
        return "\(json)\n\nNot in the source text, so do not use: \(unknown.joined(separator: ", "))"
    }

    static func unknown(in json: String, source: String) -> [String] {
        guard let object = try? JSONSerialization.jsonObject(with: Data(json.utf8)) else { return [] }
        let addresses = Set(source.split { $0.isWhitespace || ",;:<>()[]\"".contains($0) }.map {
            $0.trimmingCharacters(in: CharacterSet(charactersIn: ".!?")).lowercased()
        })
        return values(withKeySuffix: "email", in: object).filter { !addresses.contains($0.lowercased()) }
            + values(withKeySuffix: "phone", in: object).filter { !containsPhoneNumber($0, in: source) }
    }

    /// Finds the whole number only, so `7946 0958` does not pass for `+44 20 7946 0958`.
    private static func containsPhoneNumber(_ number: String, in source: String) -> Bool {
        guard !number.isEmpty else { return false }
        return source.ranges(of: number).contains { range in
            let before = source[..<range.lowerBound].last { $0 != " " }
            let after = source[range.upperBound...].first
            return !(before.map { $0.isNumber || "+()-./".contains($0) } ?? false)
                && !(after?.isNumber ?? false)
        }
    }

    private static func values(withKeySuffix suffix: String, in value: Any) -> [String] {
        switch value {
        case let object as [String: Any]:
            object.sorted { $0.key < $1.key }.flatMap { key, value in
                if key.lowercased().hasSuffix(suffix), let text = value as? String { return [text] }
                return values(withKeySuffix: suffix, in: value)
            }
        case let array as [Any]:
            array.flatMap { values(withKeySuffix: suffix, in: $0) }
        default:
            []
        }
    }
}
