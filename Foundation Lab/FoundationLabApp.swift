//
//  FoundationLabApp.swift
//  Foundation Lab
//
//  Created by Rudrank Riyam on 6/9/25.
//

import SwiftUI
import AppIntents
import FoundationLabCore
import FoundationModelsKit
import SwiftData

@main
struct FoundationLabApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var unavailabilityReason: FoundationModelAvailabilityUnavailableReason?
    @State private var showModelUnavailableWarning = false

    var body: some Scene {
        WindowGroup {
            AdaptiveNavigationView()
                .modelContainer(for: [HealthMetric.self, HealthSession.self])
#if os(macOS)
                .frame(
                    minWidth: FoundationLabLayout.macOSMinimumWindowWidth,
                    minHeight: FoundationLabLayout.macOSMinimumWindowHeight
                )
#endif
                .onAppear {
                    FoundationLabAppShortcuts.updateAppShortcutParameters()
                    checkModelAvailability()
                }
                .onChange(of: scenePhase) { _, newPhase in
                    if newPhase == .active {
                        checkModelAvailability()
                    }
                }
                .tint(.main)
                .sheet(isPresented: $showModelUnavailableWarning) {
                    ModelUnavailableView(reason: unavailabilityReason)
                }
        }
#if os(macOS)
        .defaultSize(
            width: FoundationLabLayout.macOSDefaultWindowWidth,
            height: FoundationLabLayout.macOSDefaultWindowHeight
        )
        .commands {
            SidebarCommands()
            InspectorCommands()
            FoundationLabNavigationCommands()
        }
#endif

#if os(macOS)
        Settings {
            SettingsView()
                .frame(minWidth: 520, minHeight: 420)
        }
#endif
    }

    private func checkModelAvailability() {
        let availability = FoundationModelAvailabilityUseCase().execute()
        if availability.isAvailable {
            showModelUnavailableWarning = false
        } else {
            unavailabilityReason = availability.reason
            showModelUnavailableWarning = true
        }
    }
}
