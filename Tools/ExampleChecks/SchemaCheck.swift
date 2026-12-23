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
        var failures = checkPatterns()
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

        if !model.isAvailable {
            print("The on-device model is unavailable, so it did not check the guides.")
        }
        guard failures == 0 else { exit(1) }
    }

    static func checkPatterns() -> Int {
        let samples: [(pattern: Regex<Substring>, valid: String, invalid: String)] = [
            (SchemaPatterns.usPhoneNumber, "(555) 123-4567", "(5   ) 1   -4    "),
            (SchemaPatterns.phoneExtension, "x1234", "x1   "),
            (SchemaPatterns.email, "john.smith@email.com", "john.smith@email"),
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
