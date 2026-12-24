import Foundation
import XCTest

final class MissingModelErrorTests: XCTestCase {
    /// The shape in which iOS 27.2 reports a missing model in a simulator.
    func testFindsTheMissingModelInsideTheFrameworksError() {
        for domain in ["ModelManagerServices.ModelManagerError", "ModelCatalog.CatalogErrors.AssetErrors"] {
            let message = FoundationModelsErrorHandler.handleError(wrapped(NSError(domain: domain, code: 1019)))
            XCTAssertTrue(message.hasPrefix("The on-device model couldn’t run here."), message)
            XCTAssertTrue(message.hasSuffix("\(domain) 1019"), message)
        }
    }

    func testKeepsTheTextOfOtherErrors() {
        let message = FoundationModelsErrorHandler.handleError(wrapped(NSError(domain: "Other", code: 1)))
        XCTAssertEqual(message, "Something went wrong. Raw text")
    }

    private func wrapped(_ error: NSError) -> NSError {
        NSError(
            domain: "FoundationModels.LanguageModelError",
            code: -1,
            userInfo: [NSLocalizedDescriptionKey: "Raw text", NSMultipleUnderlyingErrorsKey: [error]]
        )
    }
}
