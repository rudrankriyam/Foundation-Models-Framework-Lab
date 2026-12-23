// The names that the displayed samples use without declaring them.

@_exported import Foundation
@_exported import FoundationModels

public let session = LanguageModelSession()
public let prompt = "Hello"
public let text = "Hello"
public let apiKey = ""
public let data = Data()
public let language = "English"
public let description = "Two eggs and toast"
public let transcriptEntries: [Transcript.Entry] = []

public let userDescription = "A form with an email address"
public let formData = "ada@example.com"
public let invoiceText = "Invoice 1"
public let itemSchema = DynamicGenerationSchema(name: "Item", properties: [])
public let schema = String.generationSchema
public let nameProperty = property("name")
public let emailProperty = property("email")
public let companyNameProperty = property("companyName")
public let industryProperty = property("industry")

public typealias MyLanguageModel = PrivateCloudComputeLanguageModel

public func inspect(_ values: Any...) {}
public func inspectUnknown(_ value: Any) {}

private func property(_ name: String) -> DynamicGenerationSchema.Property {
    .init(name: name, schema: .init(type: String.self))
}
