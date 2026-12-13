//
//  WatchResponseView.swift
//  Foundation Lab Watch
//

import FoundationModels
import SwiftUI

struct WatchResponseView: View {
    let model: PrivateCloudComputeLanguageModel
    let prompt: String

    @State private var response = ""
    @State private var errorMessage: String?
    @State private var hasCompleted = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                Text(prompt)
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                if let errorMessage {
                    Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                } else if response.isEmpty && !hasCompleted {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                } else if response.isEmpty {
                    Text("The model returned an empty response.")
                        .foregroundStyle(.secondary)
                } else {
                    Text(response)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle("Response")
        .task { await respond() }
    }

    private func respond() async {
        guard !hasCompleted else { return }
        response = ""
        errorMessage = nil

        let session = LanguageModelSession(
            model: model,
            instructions: "Answer in a few short sentences that fit on an Apple Watch screen."
        )

        do {
            for try await snapshot in session.streamResponse(to: prompt) {
                response = snapshot.content
            }
            hasCompleted = true
        } catch is CancellationError {
            return
        } catch {
            errorMessage = friendlyMessage(for: error)
            hasCompleted = true
        }
    }

    private func friendlyMessage(for error: Error) -> String {
        if let pccError = error as? PrivateCloudComputeLanguageModel.Error {
            switch pccError {
            case .networkFailure:
                return String(localized: "Private Cloud Compute couldn’t connect. Check your network and try again.")
            case .quotaLimitReached:
                return String(localized: "Private Cloud Compute has reached its request limit. Try again later.")
            case .serviceUnavailable:
                return String(localized: "Private Cloud Compute is temporarily unavailable. Try again later.")
            @unknown default:
                return String(localized: "Private Cloud Compute couldn’t complete the request. Try again later.")
            }
        }

        if let generationError = error as? LanguageModelSession.GenerationError {
            switch generationError {
            case .exceededContextWindowSize:
                return String(localized: "This prompt was too long for the model context window.")
            case .guardrailViolation, .refusal:
                return String(localized: "The model declined this request. Try a different prompt.")
            case .rateLimited:
                return String(localized: "Too many requests right now. Try again in a moment.")
            default:
                return String(localized: "The model couldn’t generate a response. Try again later.")
            }
        }

        return error.localizedDescription
    }
}
