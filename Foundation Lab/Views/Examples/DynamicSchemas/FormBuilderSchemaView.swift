//
//  FormBuilderSchemaView.swift
//  FoundationLab
//
//  Created by Rudrank Riyam on 27/10/2025.
//

import SwiftUI
import FoundationModels

struct FormBuilderSchemaView: View {
    @State private var executor = ExampleExecutor()
    @State private var formDescription = "Create a job application form with fields for personal info, experience, and skills"
    @State private var formData = """
    Name: John Smith
    Email: john.smith@email.com
    Phone: (555) 123-4567
    Years of Experience: 8
    Current Position: Senior Software Engineer
    Skills: Swift, iOS, Python, Machine Learning
    Available to Start: Immediately
    Salary Expectation: $150,000 - $180,000
    Remote Work: Yes
    """
    @State private var generationMode = 0

    private let modes = ["Build and Extract", "Build Schema", "Use Template"]

    var body: some View {
        ExampleViewBase(
            title: "Form Builder",
            description: "Build a runtime schema from a field description, then extract matching data.",
            currentPrompt: $formDescription,
            isRunning: executor.isRunning,
            errorMessage: executor.errorMessage,
            codeExample: exampleCode,
            promptTitle: "Form Description",
            promptPlaceholder: "Describe the fields the form needs",
            onRun: { await runExample() },
            onReset: {
                executor.reset()
                formDescription = "Create a job application form with fields for personal info, experience, and skills"
                generationMode = 0
            },
            content: {
            VStack(alignment: .leading, spacing: Spacing.medium) {
                GroupBox("Configuration") {
                    Picker("Mode", selection: $generationMode) {
                        ForEach(0..<modes.count, id: \.self) { index in
                            Text(modes[index]).tag(index)
                        }
                    }
                    .pickerStyle(.menu)
                    .padding(.top, Spacing.small)
                }

                SchemaTextView(title: "Sample Form Data", text: formData, maximumHeight: 240)

                // Results
                if !executor.results.isEmpty {
                    SchemaTextView(title: "Schema and Extracted Data", text: executor.results)
                }
            }
        }
    )
}

    private func runExample() async {
        switch generationMode {
        case 0:
            do {
                let formSchema = try createFormSchemaFromDescription(formDescription)
                let schemaDescription = try describeSchema(formSchema)
                let expectsPhone = asksForPhone(formDescription.lowercased())

                await executor.executeDynamicSchema(
                    prompt: "Extract form data from: \(formData)",
                    schema: formSchema
                ) { content in
                    let extractedData = extractedText(from: content, expectsPhone: expectsPhone)
                    return """
                    Generated Form Schema

                    \(schemaDescription)

                    Extracted Data

                    \(extractedData)
                    """
                }
            } catch {
                executor.errorMessage = FoundationModelsErrorHandler.handleError(error)
                executor.result = ""
            }

        case 1:
            await executor.execute {
                let formSchema = try createFormSchemaFromDescription(formDescription)
                return """
                Generated Form Schema

                \(try describeSchema(formSchema))

                Use this schema to extract structured data from unstructured text.
                """
            }

        case 2:
            do {
                let predefinedSchema = createPredefinedJobApplicationSchema()
                let extractionSchema = try GenerationSchema(root: predefinedSchema, dependencies: [])

                await executor.executeDynamicSchema(
                    prompt: "Extract job application data from: \(formData)",
                    schema: extractionSchema
                ) { content in
                    let extractedData = extractedText(from: content, expectsPhone: true)
                    return """
                    Job Application Schema Template

                    Extracted Data

                    \(extractedData)
                    """
                }
            } catch {
                executor.errorMessage = FoundationModelsErrorHandler.handleError(error)
                executor.result = ""
            }

        default:
            await executor.execute { "The selected mode is unavailable." }
        }
    }

    private func extractedText(from content: GeneratedContent, expectsPhone: Bool) -> String {
        ExtractedContactDetails.flagUnknown(
            in: formatGeneratedContent(content),
            source: formData,
            expectsPhone: expectsPhone
        )
    }

    private func createFormSchemaFromDescription(_ description: String) throws -> GenerationSchema {
        let lowercased = description.lowercased()
        var properties: [DynamicGenerationSchema.Property] = []

        // Add field types based on description content
        addPersonalInfoFields(to: &properties, for: lowercased)
        addExperienceFields(to: &properties, for: lowercased)
        addSkillsFields(to: &properties, for: lowercased)
        addCommonFields(to: &properties)

        let formSchema = DynamicGenerationSchema(
            name: "FormData",
            description: "Form data extracted from user input",
            properties: properties
        )
        return try GenerationSchema(root: formSchema, dependencies: [])
    }

    private var exampleCode: String {
        """
        // Generate form schema from description
        func generateFormSchema(from description: String) -> DynamicGenerationSchema {
            // Analyze description to determine fields
            var properties: [DynamicGenerationSchema.Property] = []

            if description.contains("email") {
                properties.append(.init(
                    name: "email",
                    description: "Email address",
                    schema: .init(type: String.self),
                    isOptional: true
                ))
            }

            if description.contains("experience") {
                properties.append(.init(
                    name: "yearsOfExperience",
                    description: "Years of experience",
                    schema: .init(
                        type: Int.self,
                        guides: [.range(0...50)]
                    )
                ))
            }

            return DynamicGenerationSchema(
                name: "FormData",
                properties: properties
            )
        }

        // Extract data using generated schema
        let schema = try GenerationSchema(
            root: generateFormSchema(from: userDescription),
            dependencies: []
        )
        let response = try await session.respond(
            to: Prompt("Extract: " + formData),
            schema: schema
        )

        // The model can write an address that is not in the text, so check it
        let email = try response.content.value(String?.self, forProperty: "email")
        let address = /[\\p{Latin}\\d_][\\p{Latin}\\d._%+'-]*@[\\p{Latin}\\d.-]+\\.\\p{Latin}{2,}/
        let addresses = formData.matches(of: address).map { $0.output.lowercased() }
        if let email, !addresses.contains(email.lowercased()) {
            print("Not in the text: \\(email)")
        }
        """
    }
}

#Preview {
    NavigationStack {
        FormBuilderSchemaView()
    }
}
