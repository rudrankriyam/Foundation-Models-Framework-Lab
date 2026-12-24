//
//  VoiceModeInterruption.swift
//  Foundation Lab
//

import AVFoundation
import Combine
import SwiftUI

/// Ends voice mode when the app leaves the screen or something else takes the microphone.
struct VoiceModeInterruption: ViewModifier {
    let suspendVoiceMode: () -> Void
    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        content
            .onChange(of: scenePhase) { _, newValue in
#if os(macOS)
                if newValue != .active { suspendVoiceMode() }
#else
                // Closing a permission prompt also makes the scene inactive for a moment.
                if newValue == .background { suspendVoiceMode() }
#endif
            }
#if !os(macOS)
            // A call or Siri can take the microphone while the scene is only inactive.
            .onReceive(
                NotificationCenter.default.publisher(for: AVAudioSession.interruptionNotification)
                    .receive(on: DispatchQueue.main)
            ) { notification in
                let type = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
                let reason = notification.userInfo?[AVAudioSessionInterruptionReasonKey] as? UInt
                guard type == AVAudioSession.InterruptionType.began.rawValue,
                      reason != AVAudioSession.InterruptionReason.routeDisconnected.rawValue else { return }
                suspendVoiceMode()
            }
#endif
    }
}
