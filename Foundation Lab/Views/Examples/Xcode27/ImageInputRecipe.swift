//
//  ImageInputRecipe.swift
//  FoundationLab
//

import Foundation
import FoundationModels
import Vision

enum ImageInputRecipe: String, CaseIterable, Identifiable {
    case altText
    case screenshotBug
    case uiAudit
    case textAndCodes

    var id: String { rawValue }

    var title: String {
        switch self {
        case .altText:
            String(localized: "Alt Text")
        case .screenshotBug:
            String(localized: "Bug Report")
        case .uiAudit:
            String(localized: "UI Audit")
        case .textAndCodes:
            String(localized: "Text & Codes")
        }
    }

    var prompt: String {
        switch self {
        case .altText:
            String(localized: "Generate concise alt text for this image. Describe only what is visibly supported.")
        case .screenshotBug:
            String(localized: "Turn this screenshot into a concise bug report. Separate visible evidence from inference.")
        case .uiAudit:
            String(localized: "Audit this UI screenshot for accessibility and layout issues. Describe only visible evidence.")
        case .textAndCodes:
            String(localized: "Read the text and any barcodes or QR codes in this image.")
        }
    }

    var code: String {
        switch self {
        case .altText, .screenshotBug, .uiAudit:
            promptOnlyCode
        case .textAndCodes:
            """
            import CoreGraphics
            import FoundationModels
            import Vision

            func readTextAndCodes(in cgImage: CGImage) async throws {
                let session = LanguageModelSession(tools: [OCRTool(), BarcodeReaderTool()])

                // The tools find the image by its label.
                let image = Attachment<ImageAttachmentContent>(cgImage)
                    .label("selected-image")

                let response = try await session.respond {
                    "Read the text and any barcodes or QR codes in this image."
                    image
                }
                print(response.content)
            }
            """
        }
    }

    private var promptOnlyCode: String {
        """
        import Foundation
        import FoundationModels
        import ImageIO

        func analyzeImage(data: Data, prompt: String) async throws {
            guard let source = CGImageSourceCreateWithData(data as CFData, nil),
                  let cgImage = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
                throw CocoaError(.fileReadCorruptFile)
            }

            let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as NSDictionary?
            let orientationValue = (properties?[kCGImagePropertyOrientation] as? NSNumber)?.uint32Value ?? 1
            let orientation = CGImagePropertyOrientation(rawValue: orientationValue) ?? .up

            let image = Attachment<ImageAttachmentContent>(
                cgImage,
                orientation: orientation
            )
            .label("selected-image")

            let session = LanguageModelSession()
            let response = try await session.respond {
                prompt
                image
            }

            print(response.content)
            print(response.usage.totalTokenCount)
            print(session.transcript)
        }
        """
    }
}

@available(iOS 27.0, macOS 27.0, visionOS 27.0, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
extension ImageInputRecipe {
    var tools: [any Tool] {
        switch self {
        case .altText, .screenshotBug, .uiAudit:
            []
        case .textAndCodes:
            #if canImport(_Vision_FoundationModels)
            [OCRTool(), BarcodeReaderTool()]
            #else
            []
            #endif
        }
    }

    /// Explains why the recipe runs without its tools. The simulator SDKs do not include them.
    var missingToolsMessage: String? {
        #if canImport(_Vision_FoundationModels)
        nil
        #else
        self == .textAndCodes
            ? String(
                localized: "The text and barcode tools are not in the simulator SDK, so this runs without them. Use a device to try them."
            )
            : nil
        #endif
    }
}
