import FoundationLabCore
import FoundationModelsKit
import Testing

struct RunSchemaExampleUseCaseTests {
    @Test(arguments: [FoundationLabSchemaExample.basicObject, .arraySchema, .enumSchema], 0...2)
    func everyPresetBuildsAValidSchema(example: FoundationLabSchemaExample, presetIndex: Int) async {
        let useCase = RunSchemaExampleUseCase(
            generator: FoundationModelDynamicSchemaGenerationUseCase(provider: StubGenerator())
        )

        await #expect(throws: StubGenerator.SchemaReceived.self) {
            try await useCase.execute(
                RunSchemaExampleRequest(
                    example: example,
                    presetIndex: presetIndex,
                    input: "Sample text",
                    context: FoundationModelInvocationContext(source: .app)
                )
            )
        }
    }
}

private struct StubGenerator: FoundationModelDynamicSchemaGenerating {
    struct SchemaReceived: Error {}

    func generate(
        for request: FoundationModelDynamicSchemaGenerationRequest
    ) async throws -> FoundationModelDynamicSchemaGenerationResult {
        throw SchemaReceived()
    }
}
