//
//  LocaleSupportSection.swift
//  FoundationLab
//

import FoundationModels
import SwiftUI

struct LocaleSupportSection: View {
    @State private var identifier = Locale.current.identifier

    private let identifiers = [Locale.current.identifier]
        + ["en_GB", "fr_CA", "pt_BR", "da_DK", "hi_IN", "ar_SA", "sw_KE"].filter { $0 != Locale.current.identifier }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            Text("Check a Locale")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)

            VStack(alignment: .leading, spacing: Spacing.medium) {
                Picker("Locale", selection: $identifier) {
                    ForEach(identifiers, id: \.self) { identifier in
                        Text(verbatim: name(for: identifier)).tag(identifier)
                    }
                }
                .frame(minHeight: FoundationLabLayout.minimumTouchTarget)

                Label {
                    Text(isSupported ? "The on-device model supports this locale" : "The on-device model does not support this locale")
                } icon: {
                    Image(systemName: isSupported ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .foregroundStyle(isSupported ? .green : .orange)
                }
                .font(.callout)
                .accessibilityElement(children: .combine)

                if let unavailableMessage = SystemLanguageModel.default.unavailableMessage {
                    Label {
                        Text(unavailableMessage)
                    } icon: {
                        Image(systemName: "exclamationmark.circle.fill")
                            .foregroundStyle(.orange)
                    }
                    .font(.callout)
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(Spacing.medium)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.secondaryBackgroundColor, in: .rect(cornerRadius: CornerRadius.medium))

            CodeDisclosure(code: codeExample)
        }
    }

    private var isSupported: Bool {
        SystemLanguageModel.default.supportsLocale(Locale(identifier: identifier))
    }

    private func name(for identifier: String) -> String {
        Locale.current.localizedString(forIdentifier: identifier) ?? identifier
    }

    private var codeExample: String {
        """
        import FoundationModels

        // Uses the person's current locale unless you pass another one.
        if SystemLanguageModel.default.supportsLocale() {
            let session = LanguageModelSession()
            let response = try await session.respond(to: "Suggest a weekend trip.")
            print(response.content)
        } else {
            print("This feature is not available in your language yet.")
        }
        """
    }
}

#Preview {
    LocaleSupportSection()
        .padding()
}
