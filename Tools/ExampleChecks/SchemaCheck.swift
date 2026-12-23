import Foundation
import FoundationModels

// The schema builders are extensions of the example views. These stand in for the views,
// so the builders compile without the app.
struct ArrayDynamicSchemaView {}
struct EnumDynamicSchemaView {}
struct FormBuilderSchemaView {}
struct GuidedDynamicSchemaView {}
struct NestedDynamicSchemaView {}
struct ReferencedSchemaView {}
struct SchemaErrorHandlingView {}
struct UnionTypesSchemaView {}

@main
struct SchemaCheck {
    static func main() async {
        var failures = checkPatterns() + checkUnknownContactDetails()
        let model = SystemLanguageModel.default

        for example in examples {
            do {
                let schema = try example.schema()
                if model.isAvailable {
                    try await checkModelAccepts(schema)
                }
                print("ok: \(example.name)")
            } catch {
                print("error: \(example.name): \(error)")
                failures += 1
            }
        }

        if model.isAvailable {
            failures += await checkExtractedContactDetails()
        } else {
            print("The on-device model is unavailable, so it did not check the guides.")
        }
        guard failures == 0 else { exit(1) }
    }

    static func checkPatterns() -> Int {
        let samples: [(pattern: Regex<Substring>, valid: String, invalid: String)] = [
            (SchemaPatterns.usPhoneNumber, "(555) 123-4567", "(5   ) 1   -4    "),
            (SchemaPatterns.phoneExtension, "x1234", "x1   "),
            (SchemaPatterns.productID, "PROD-123456", "PROD-12345"),
            (SchemaPatterns.sku, "ABC-123-XYZ", "AB-123-XYZ"),
            (SchemaPatterns.lastFourDigits, "4242", "424"),
            (SchemaPatterns.routingNumber, "021000021", "02100002"),
            (SchemaPatterns.timestamp, "2026-01-31T09:30:00", "2026-01-31"),
            (SchemaPatterns.errorCode, "NET-404", "NET-4")
        ]

        var failures = 0
        for sample in samples {
            if sample.valid.wholeMatch(of: sample.pattern) == nil {
                print("error: a pattern rejects \"\(sample.valid)\"")
                failures += 1
            }
            if sample.invalid.wholeMatch(of: sample.pattern) != nil {
                print("error: a pattern accepts \"\(sample.invalid)\"")
                failures += 1
            }
        }
        return failures
    }

    static let contactTexts: [(text: String, email: String?, phone: String?)] = [
        ("Lin, lin+jobs@mail.my-firm.co.uk, +44 20 7946 0958, 3 years of experience",
         "lin+jobs@mail.my-firm.co.uk", "+44 20 7946 0958"),
        ("Ada Park, ada.park@example.com, (555) 123-4567, 12 years of experience", "ada.park@example.com", "(555) 123-4567"),
        ("Sean O'Brien, o'brien@example.ie, 5 years of experience", "o'brien@example.ie", nil),
        ("Pat, first_last@sub.example.com, 555.123.4567, 7 years of experience", "first_last@sub.example.com", "555.123.4567"),
        ("Mei, phone 03-1234-5678, 7 years of experience", nil, "03-1234-5678"),
        ("Kim, 4 years of experience", nil, nil)
    ]

    static func checkUnknownContactDetails() -> Int {
        var samples: [(key: String, value: String, text: String, isKnown: Bool)] = [
            // A part of an address or a number is not the whole one.
            ("email", "park@example.com", contactTexts[1].text, false),
            ("phone", "7946 0958", contactTexts[0].text, false),
            ("phone", "03-1234-567", contactTexts[4].text, false),
            ("email", "", contactTexts[5].text, true),
            ("email", " ada.park@example.com ", contactTexts[1].text, true),
            ("email", "ada@example.com", "Write to 'ada@example.com'.", true),
            ("email", "ada@example.com", "\u{201C}ada@example.com\u{201D}", true),
            ("email", "ada@example.com", "\u{30E1}\u{30FC}\u{30EB}\u{FF1A}ada@example.com\u{3002}", true),
            ("email", "ada@example.com", "\u{300C}ada\u{FF20}example.com\u{300D}\u{3067}\u{3059}", true),
            ("phone", "03-1234-5678", "\u{96FB}\u{8A71}\u{FF1A}\u{FF08}03\u{FF09}1234-5678\u{3002}", true),
            ("phone", "555-123-4567", "Call me (555-123-4567).", true),
            ("phone", "03-1234-5678", "03\u{2010}1234\u{2212}5678, 03\u{2013}1111\u{30FC}2222", true),
            ("phone", "03-1111-2222", "03\u{2010}1234\u{2212}5678, 03\u{2013}1111\u{30FC}2222", true),
            ("phone", "03\u{30FC}1234\u{30FC}5678", "03\u{30FC}1234\u{30FC}5678", true),
            ("phone", "03-1234-5678", "\u{3012}100-0001 03-1234-5678", true),
            ("phone", "555-123-4567", "555-123-4567 8 years", true),
            ("phone", "123-4567", "(555) 123-4567", false),
            ("phone", "12 years of experience", contactTexts[1].text, false),
            ("phone", "no phone", contactTexts[5].text, false),
            ("phone", "no phone", "Kim has no phone.", false),
            ("phone", "(212) 555-0187 ext. 42", "Call (212) 555-0187 ext. 42, or write.", true),
            ("phone", "415-555-0136 x903", "Call 415-555-0136 x903.", true),
            ("phone", "415-555-0136 extension 903", "Zip 94105 415-555-0136 extension 903", true),
            ("phone", "(212) 555-0187", "Call (212) 555-0187 ext. 42.", true),
            ("phone", "415-555-0136 x903", "Call 415-555-0136.", false),
            ("phone", "415-555-0136 x90", "Call 415-555-0136 x903.", false),
            ("phone", "555-0136 x903", "Call 415-555-0136 x903.", false),
            ("phone", "(212) 555-0187", "Zip 94105 (212) 555-0187", true),
            ("phone", "+44 20 7946 0958", "Zip 94105 +44 20 7946 0958", true),
            ("phone", "(212) 555-0187 x42", "Zip 94105 (212) 555-0187 x42", true),
            ("phone", "(20) 7946 0958", "Call +44 (20) 7946 0958.", false),
            ("phone", "+44 20 7946 0958", "Call +44\u{A0}20\u{202F}7946\u{A0}0958.", true),
            ("phone", "7946 0958", "Call +44\u{A0}20\u{202F}7946\u{A0}0958.", false),
            ("phone", "+44 20 7946 0958", "Call +44\u{2009}20\u{2009}7946\u{2009}0958.", true),
            ("phone", "(212) 555-0187", "Zip 94105-1234 (212) 555-0187", true),
            ("phone", "(212) 555-0187", "San Francisco, CA  94105 (212) 555-0187", true),
            ("phone", "(567) 8901", "Call +49  12345 (567) 8901.", false),
            ("phone", "(567) 8901", "Call +49 1234 (567) 8901.", false),
            ("phone", "+49 1234", "Call +49 1234 (567) 8901.", false),
            ("phone", "(30) 123456", "Call 0049 (30) 123456.", false)
        ]
        for (text, email, phone) in contactTexts {
            samples.append(("email", "someone@example.com", text, false))
            samples.append(("phone", "(020) 794-6094", text, false))
            if let email { samples.append(("email", email, text, true)) }
            if let phone { samples.append(("phone", phone, text, true)) }
        }

        var failures = 0
        for sample in samples {
            let json = "{\"personalInfo\": {\"\(sample.key)\": \"\(sample.value)\"}}"
            if ExtractedContactDetails.unknown(in: json, source: sample.text).isEmpty != sample.isKnown {
                print("error: \(sample.value) is \(sample.isKnown ? "" : "not ")in \"\(sample.text)\"")
                failures += 1
            }
        }
        let leftOut = contactTexts.map { ExtractedContactDetails.leavesOutPhone(in: "{\"name\": \"Mei\"}", source: $0.text) }
        if leftOut != contactTexts.map({ $0.phone != nil }) {
            print("error: a phone number that was left out: \(leftOut)")
            failures += 1
        }
        return failures
    }

    /// The details must come out as written. The model can leave an optional one out, and where the
    /// text has none, the app must warn about what the model writes.
    static func checkExtractedContactDetails() async -> Int {
        var failures = 0
        for (text, email, phone) in contactTexts {
            do {
                let response = try await LanguageModelSession().respond(
                    to: "Extract form data from: \(text)",
                    schema: root(generatedFormSchema())
                )
                for (key, expected) in [("email", email), ("phone", phone)] {
                    let extracted = try response.content.value(String?.self, forProperty: key)
                    let json = "{\"\(key)\": \"\(extracted ?? "")\"}"
                    if extracted == expected {
                        print("ok: \(expected ?? "no \(key)")")
                    } else if extracted == nil {
                        print("ok: the model left out \(expected ?? "")")
                    } else if expected == nil, !ExtractedContactDetails.unknown(in: json, source: text).isEmpty {
                        print("ok: the app warns about \(extracted ?? "")")
                    } else {
                        print("error: expected \(expected ?? "no \(key)"), got \(extracted ?? "none")")
                        failures += 1
                    }
                }
            } catch {
                print("error: \(text): \(error)")
                failures += 1
            }
        }
        return failures
    }

    /// The model checks the guides before it generates, so the first partial response is enough.
    static func checkModelAccepts(_ schema: GenerationSchema) async throws {
        let stream = LanguageModelSession().streamResponse(to: "Write a short example.", schema: schema)
        for try await _ in stream {
            break
        }
    }

    static let examples: [(name: String, schema: () throws -> GenerationSchema)] = [
        ("Phone directory", { try root(GuidedDynamicSchemaView().createPhoneDirectorySchema()) }),
        ("Product catalog", { try root(GuidedDynamicSchemaView().createProductCatalogSchema()) }),
        ("Shopping list", { try root(GuidedDynamicSchemaView().createShoppingListSchema()) }),
        ("Company directory", { try root(GuidedDynamicSchemaView().createCompanyDirectorySchema()) }),
        ("Basic product", { try root(SchemaErrorHandlingView().createBasicProductSchema()) }),
        ("Strict product", { try root(SchemaErrorHandlingView().createStrictProductSchema()) }),
        ("Type-sensitive product", { try root(SchemaErrorHandlingView().createTypeSensitiveProductSchema()) }),
        ("Validated product", { try root(SchemaErrorHandlingView().createValidatedProductSchema()) }),
        ("Contact", { try root(UnionTypesSchemaView().createContactSchema()) }),
        ("Payment", { try root(UnionTypesSchemaView().createPaymentSchema()) }),
        ("Notification", { try root(UnionTypesSchemaView().createNotificationSchema()) }),
        ("Job application", { try root(FormBuilderSchemaView().createPredefinedJobApplicationSchema()) }),
        ("Generated form", { try root(generatedFormSchema()) }),
        ("Company", { try NestedDynamicSchemaView().createCompanySchema() }),
        ("Order", { try NestedDynamicSchemaView().createOrderSchema() }),
        ("Event", { try NestedDynamicSchemaView().createEventSchema() }),
        ("Blog", { try ReferencedSchemaView().createBlogSchema().0 }),
        ("Project", { try ReferencedSchemaView().createProjectSchema().0 }),
        ("Library", { try ReferencedSchemaView().createLibrarySchema().0 }),
        ("Invoice", { try root(InvoiceSchemas.createFullInvoiceSchema()) }),
        ("Invoice line items", { try root(InvoiceSchemas.createLineItemsSchema()) }),
        ("Invoice summary", { try root(InvoiceSchemas.createSummarySchema()) })
    ]

    static func root(_ schema: DynamicGenerationSchema) throws -> GenerationSchema {
        try GenerationSchema(root: schema, dependencies: [])
    }

    static func generatedFormSchema() -> DynamicGenerationSchema {
        let view = FormBuilderSchemaView()
        let description = "name, email, phone, experience, skills"
        var properties: [DynamicGenerationSchema.Property] = []
        view.addPersonalInfoFields(to: &properties, for: description)
        view.addExperienceFields(to: &properties, for: description)
        view.addSkillsFields(to: &properties, for: description)
        view.addCommonFields(to: &properties)
        return DynamicGenerationSchema(name: "FormData", properties: properties)
    }
}
