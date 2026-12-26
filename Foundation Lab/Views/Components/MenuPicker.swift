//
//  MenuPicker.swift
//  FoundationLab
//

import SwiftUI

/// A menu picker that stays readable at the accessibility text sizes.
/// There, the system's menu picker keeps the height of one line and cuts off a value that wraps.
struct MenuPicker<Selection: Hashable, Options: View>: View {
    private let title: LocalizedStringKey
    @Binding private var selection: Selection
    private let value: String
    private let showsTitle: Bool
    private let options: Options
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    init(
        _ title: LocalizedStringKey,
        selection: Binding<Selection>,
        value: String,
        showsTitle: Bool = false,
        @ViewBuilder options: () -> Options
    ) {
        self.title = title
        _selection = selection
        self.value = value
        self.showsTitle = showsTitle
        self.options = options()
    }

    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: Spacing.small) {
                if showsTitle {
                    Text(title)
                        .accessibilityHidden(true)
                }
                menu
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else if showsTitle {
            LabeledContent(title) {
                picker
                    .labelsHidden()
            }
        } else {
            picker
        }
    }

    private var picker: some View {
        Picker(title, selection: $selection) {
            options
        }
        .pickerStyle(.menu)
    }

    private var menu: some View {
        Menu {
            Picker(title, selection: $selection) {
                options
            }
            .pickerStyle(.inline)
            .labelsHidden()
        } label: {
            HStack(spacing: Spacing.small) {
                Text(value)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Image(systemName: "chevron.up.chevron.down")
                    .imageScale(.small)
            }
        }
        .accessibilityLabel(title)
        .accessibilityValue(value)
    }
}

#Preview {
    @Previewable @State var selection = "Too Much Text"

    MenuPicker("Scenario", selection: $selection, value: selection) {
        ForEach(["Too Much Text", "Session Busy"], id: \.self) { Text($0) }
    }
    .dynamicTypeSize(.accessibility5)
}
