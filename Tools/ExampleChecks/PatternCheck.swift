import Darwin

@main
struct PatternCheck {
    static func main() {
        let samples: [(name: String, pattern: Regex<Substring>, valid: String, invalid: String)] = [
            ("usPhoneNumber", SchemaPatterns.usPhoneNumber, "(555) 123-4567", "(5   ) 1   -4    "),
            ("phoneExtension", SchemaPatterns.phoneExtension, "x1234", "x1   "),
            ("email", SchemaPatterns.email, "john.smith@email.com", "john.smith@email.m  "),
            ("productID", SchemaPatterns.productID, "PROD-123456", "PROD-1      "),
            ("sku", SchemaPatterns.sku, "ABC-123-XYZ", "A   -1   -X   ")
        ]

        var failures = 0
        for sample in samples {
            if sample.valid.wholeMatch(of: sample.pattern) == nil {
                print("error: \(sample.name) rejects \"\(sample.valid)\"")
                failures += 1
            }
            if sample.invalid.wholeMatch(of: sample.pattern) != nil {
                print("error: \(sample.name) accepts \"\(sample.invalid)\"")
                failures += 1
            }
        }

        guard failures == 0 else { exit(1) }
        print("\(samples.count) schema patterns match their sample values")
    }
}
