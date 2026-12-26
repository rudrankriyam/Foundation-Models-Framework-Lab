import Foundation
import XCTest

/// Uses the two shapes in which iOS 27.2 reports a missing model in a simulator.
final class MissingModelErrorTests: XCTestCase {
    func testNamesTheMissingModel() {
        let missingModel = NSError(domain: "ModelManagerServices.ModelManagerError", code: 1019)

        for error in [missingModel, wrapped(missingModel)] {
            XCTAssertEqual(FoundationModelsErrorHandler.handleError(error), """
            The on-device model couldn’t run here. Try again on a device with Apple Intelligence turned on. \
            Details: ModelManagerServices.ModelManagerError 1019
            """)
        }
    }

    func testKeepsTheTextOfOtherErrors() {
        let other = NSError(domain: "ModelManagerServices.ModelManagerError", code: 1)

        XCTAssertEqual(FoundationModelsErrorHandler.handleError(wrapped(other)), "Something went wrong. Raw text")
    }

    private func wrapped(_ error: NSError) -> NSError {
        NSError(
            domain: "FoundationModels.LanguageModelError",
            code: -1,
            userInfo: [NSLocalizedDescriptionKey: "Raw text", NSMultipleUnderlyingErrorsKey: [error]]
        )
    }
}
