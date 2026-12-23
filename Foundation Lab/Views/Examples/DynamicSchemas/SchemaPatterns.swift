//
//  SchemaPatterns.swift
//  FoundationLab
//

/// The regular expressions that the dynamic schema examples pass to `GenerationGuide.pattern(_:)`.
///
/// `Tools/ExampleChecks/check-patterns.sh` runs each one against sample values.
nonisolated enum SchemaPatterns {
    static var usPhoneNumber: Regex<Substring> { /\(\d{3}\) \d{3}-\d{4}/ }
    static var phoneExtension: Regex<Substring> { /x\d{3,4}/ }
    static var email: Regex<Substring> { /^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$/ }
    static var productID: Regex<Substring> { /^PROD-\d{6}$/ }
    static var sku: Regex<Substring> { /^[A-Z]{3}-\d{3}-[A-Z]{3}$/ }
}
