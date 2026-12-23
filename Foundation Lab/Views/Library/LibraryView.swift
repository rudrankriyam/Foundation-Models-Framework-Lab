//
//  LibraryView.swift
//  Foundation Lab
//

import FoundationLabCore
import FoundationModelsKit
import SwiftUI

struct LibraryView: View {
    @Environment(ExperimentStore.self) private var experimentStore
    @Environment(NavigationCoordinator.self) private var navigationCoordinator
    @Binding var selection: LibraryItem?
    let showsPreviews: Bool
    @State private var searchText = ""
    @State private var showsSettings = false
    @State private var experimentPendingDeletion: FoundationLabExperimentConfiguration?

    var body: some View {
        Group {
            if !hasResults {
                ContentUnavailableView.search
            } else {
                libraryList
            }
        }
        .navigationTitle("Library")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.large)
        #elseif os(macOS)
        .navigationSubtitle("Ready-made recipes and saved experiments")
        #endif
        .searchable(
            text: $searchText,
            prompt: "Search Library"
        )
#if !os(macOS)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                SettingsToolbarButton(isPresented: $showsSettings)
            }
        }
#endif
        .sheet(isPresented: $showsSettings) {
            NavigationStack {
                SettingsView()
            }
        }
        .confirmationDialog(
            "Delete this saved experiment?",
            isPresented: deletionConfirmationBinding,
            titleVisibility: .visible
        ) {
            Button("Delete Experiment", role: .destructive, action: confirmDeletion)
        } message: {
            if let experimentPendingDeletion {
                Text("\(experimentPendingDeletion.name) will be permanently deleted. Recorded runs are not affected.")
            }
        }
    }
}

private extension LibraryView {
    private var libraryList: some View {
        List(selection: listSelection) {
            if !filteredSavedExperiments.isEmpty {
                Section("My Experiments") {
                    ForEach(filteredSavedExperiments) { experiment in
                        savedExperimentRow(experiment)
                            .swipeActions {
                                Button("Delete Experiment", systemImage: "trash", role: .destructive) {
                                    experimentPendingDeletion = experiment
                                }
                            }
                    }
                }
            }

            ForEach(visibleTracks) { track in
                Section(track.title) {
                    ForEach(filteredTemplates(in: track)) { template in
                        templateDestination(template)
                    }
                }
            }
        }
        #if os(iOS)
        .listStyle(.plain)
        #else
        .listStyle(.inset)
        #endif
    }

    @ViewBuilder
    private func savedExperimentRow(_ experiment: FoundationLabExperimentConfiguration) -> some View {
        if showsPreviews {
            NavigationLink(value: LibraryItem.savedExperiment(experiment.id)) {
                SavedExperimentRow(experiment: experiment)
            }
        } else {
            Button(
                action: { openSavedExperiment(experiment) },
                label: { SavedExperimentRow(experiment: experiment) }
            )
            .buttonStyle(.plain)
            .accessibilityHint("Opens this saved experiment in Playground")
        }
    }

    @ViewBuilder
    private func templateDestination(_ template: ExperimentTemplate) -> some View {
        switch template.launch {
        case .recipe(let configuration) where !showsPreviews:
            Button(
                action: { openTemplate(configuration) },
                label: { LibraryTemplateRow(template: template) }
            )
            .buttonStyle(.plain)
            .accessibilityHint("Opens this recipe in Playground")
        default:
            NavigationLink(value: LibraryItem.template(template.id)) {
                LibraryTemplateRow(template: template)
            }
        }
    }

    private var listSelection: Binding<LibraryItem?> {
        Binding(
            get: { selection },
            set: { newValue in
                if newValue == nil, let selection, !isVisible(selection) {
                    return
                }
                selection = newValue
            }
        )
    }

    private func isVisible(_ item: LibraryItem) -> Bool {
        switch item {
        case .template(let id):
            filteredTemplates.contains { $0.id == id }
        case .savedExperiment(let id):
            filteredSavedExperiments.contains { $0.id == id }
        }
    }

    private var hasResults: Bool {
        !filteredTemplates.isEmpty || !filteredSavedExperiments.isEmpty
    }

    private var visibleTracks: [ExperimentTrack] {
        ExperimentTrack.allCases.filter { !filteredTemplates(in: $0).isEmpty }
    }

    private var filteredTemplates: [ExperimentTemplate] {
        ExperimentTemplate.curatedLibrary.filter(matches)
    }

    private var filteredSavedExperiments: [FoundationLabExperimentConfiguration] {
        experimentStore.savedExperiments.filter(matches)
    }

    private func filteredTemplates(in track: ExperimentTrack) -> [ExperimentTemplate] {
        filteredTemplates.filter { $0.track == track }
    }

    private func matches(_ template: ExperimentTemplate) -> Bool {
        let query = trimmedSearchText
        guard !query.isEmpty else { return true }

        let searchableText = [
            template.title,
            template.summary,
            template.launch.displayName,
            template.track.title,
            template.track.subtitle
        ] + template.keywords

        return searchableText.contains { $0.localizedStandardContains(query) }
    }

    private func matches(_ experiment: FoundationLabExperimentConfiguration) -> Bool {
        let query = trimmedSearchText
        guard !query.isEmpty else { return true }

        let searchableText = [
            experiment.name,
            experiment.summary,
            experiment.prompt,
            experiment.instructions,
            experiment.kind.displayName
        ] + experiment.selectedTools.map(\.displayName)

        return searchableText.contains { $0.localizedStandardContains(query) }
    }

    private var trimmedSearchText: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func openSavedExperiment(_ experiment: FoundationLabExperimentConfiguration) {
        experimentStore.open(experiment)
        navigationCoordinator.openPlayground()
    }

    private var deletionConfirmationBinding: Binding<Bool> {
        Binding(
            get: { experimentPendingDeletion != nil },
            set: { isPresented in
                if !isPresented {
                    experimentPendingDeletion = nil
                }
            }
        )
    }

    private func confirmDeletion() {
        guard let experimentPendingDeletion else { return }
        experimentStore.deleteSavedExperiment(id: experimentPendingDeletion.id)
        self.experimentPendingDeletion = nil
    }

    private func openTemplate(_ configuration: FoundationLabExperimentConfiguration) {
        experimentStore.open(configuration.asNewExperiment())
        navigationCoordinator.openPlayground()
    }
}

#Preview {
    NavigationStack {
        LibraryView(selection: .constant(nil), showsPreviews: false)
    }
    .environment(ExperimentStore.shared)
    .environment(NavigationCoordinator.shared)
}
