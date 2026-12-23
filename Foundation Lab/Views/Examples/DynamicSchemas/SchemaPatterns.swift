//
//  SchemaPatterns.swift
//  FoundationLab
//

/// The regular expressions that the dynamic schema examples pass to `GenerationGuide.pattern(_:)`.
///
/// The model matches the whole string and throws `unsupportedGenerationGuide` for anchors
/// (`^`, `$`) and for character classes in brackets (`[A-Z]`), so these use neither.
///
/// A pattern also forces the model to write something that fits, even if the text does not.
/// Text to extract, such as an email address, has no pattern here for that reason: see
/// `ExtractedContactDetails`.
nonisolated enum SchemaPatterns {
    static var usPhoneNumber: Regex<Substring> { /\(\d{3}\) \d{3}-\d{4}/ }
    static var phoneExtension: Regex<Substring> { /x\d{3,4}/ }
    static var productID: Regex<Substring> { /PROD-\d{6}/ }
    static var sku: Regex<Substring> { /\w{3}-\d{3}-\w{3}/ }
    static var lastFourDigits: Regex<Substring> { /\d{4}/ }
    static var routingNumber: Regex<Substring> { /\d{9}/ }
    static var timestamp: Regex<Substring> { /\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}/ }
    static var errorCode: Regex<Substring> { /\w{3}-\d{3,4}/ }
}
