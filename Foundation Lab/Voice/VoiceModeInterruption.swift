//
//  VoiceModeInterruption.swift
//  Foundation Lab
//

import AVFoundation
import Combine
import SwiftUI

/// Ends voice mode when the app leaves the screen or something else takes the microphone.
struct VoiceModeInterruption: ViewModifier {
    let viewModel: ChatViewModel
    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        content
            .onChange(of: scenePhase) { _, newValue in
#if os(macOS)
                if newValue != .active { viewModel.suspendVoiceMode() }
#else
                if newValue == .background { viewModel.suspendVoiceMode() }
#endif
            }
#if !os(macOS)
            .task(id: scenePhase) {
                guard scenePhase == .inactive else { return }
                // A permission prompt can also make the scene inactive, for a moment even after it closes.
                repeat {
                    try? await Task.sleep(for: .seconds(1))
                } while !Task.isCancelled && viewModel.voiceState == .preparing
                if !Task.isCancelled { viewModel.suspendVoiceMode() }
            }
            .onReceive(
                NotificationCenter.default.publisher(for: AVAudioSession.interruptionNotification)
                    .receive(on: DispatchQueue.main)
            ) { notification in
                let type = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
                if type == AVAudioSession.InterruptionType.began.rawValue { viewModel.suspendVoiceMode() }
            }
#endif
    }
}
