# Foundation Lab — Release Readiness Notes (`release-ready`)

## Summary of Changes

### 1. Build Warnings & Defensive Safety Fixes
- Fixed all 6 Xcode 27.2 `switch must be exhaustive` compiler warnings for the new `.data` case on `Transcript.Entry` and `Transcript.Attachment` in:
  - `Foundation Lab/Views/Playground/PlaygroundView.swift`
  - `Foundation Lab/Views/Chat/TranscriptEntryView.swift`
  - `Foundation Lab/Health/Views/Chat/HealthChatView.swift`
  - `Foundation Lab/Services/GeminiDeveloperVideoLanguageModel.swift`
  - `Foundation Lab/Views/Examples/Xcode27/SessionTranscriptSnapshot.swift`
- Fixed watchOS availability error in `Foundation Lab Watch/WatchResponseView.swift` by handling `LanguageModelError` instead of `LanguageModelSession.GenerationError` (which is unavailable on watchOS).
- Added defensive guards:
  - `Foundation Lab/Models/AppConfiguration.swift`: `TokenManagement.contextSize(for:)` now falls back to `defaultMaxTokens` (`4096`) when `model.contextSize <= 0`.
  - `Foundation Lab/Voice/Services/SpeechRecognizerAudioHelpers.swift`: checks `buffer.format.channelCount > 0` before indexing `floatChannelData?[0]`.
  - `Foundation Lab/Voice/Services/PermissionManager.swift`: enabled `openSettings()` for `os(visionOS)` alongside `os(iOS)`.
  - `Foundation Lab/Views/Examples/Xcode27/ContextBudgetSimulation.swift`: replaced fixed subscripts (`[0]`, `[4]`) with safe `.first` / `.last` access.

### 2. Graceful Handling of Devices Without Apple Intelligence
- Added `Foundation Lab/Models/ModelAvailabilitySupport.swift` and `Foundation Lab/Views/Components/ModelAvailabilityBanner.swift` to provide specific, localized guidance for `.deviceNotEligible`, `.appleIntelligenceNotEnabled` (with an **Open Settings** button), `.modelNotReady`, and unknown unavailability states, plus automatic refresh when returning to the app (`scenePhase == .active`).
- Updated `FoundationModelsErrorHandler` (`Foundation Lab/Models/FoundationModelsError.swift`) so `.assetsUnavailable` checks `SystemLanguageModel.default.availability` instead of reporting "downloading" on ineligible or disabled devices.
- Updated `FoundationLabApp.swift`, `ModelUnavailableView.swift`, and `ModelAvailabilityView.swift` to refresh availability on `scenePhase == .active` and localize availability copy (preserving the `"Browse Foundation Lab"` button label for UI tests).
- Wired upfront availability checks, inline banners, and friendly error formatting across:
  - Playground (`PlaygroundView`, `ChatViewModel`, `ChatViewModel+Voice`) — checks on-device availability before requesting voice permissions or prewarming.
  - Guided Labs & Workshops (`ExampleViewBase`, `ExampleExecutor`, `DynamicSchemaExecutorExtension`, `RAGChatView`, `RAGChatViewModel`, `HealthChatView`, `HealthChatViewModel`, `LanguageDetectionView`, `MultilingualResponsesView`, `SessionManagementView`, `ProductionLanguageExampleView`) — also prevented RAG errors from rendering in a green success box and prevented Health Chat unavailability errors from being saved into SwiftData sessions.
  - Adapter Comparison (`AdapterStudioContent`, `AdapterStudioViewModel`, `ModelCompareEngine`) — replaced raw `String(describing: availability)` debug text with localized user-facing messages.
  - OS 27 Workshop (`UsagePerformanceTraceView`, `ContextBudgetVisualizerView`, `ContextWindowInspectorView`, `SessionObservabilityRunner`, `TranscriptExplorerViewModel`, `ToolCallTrajectoryViewModel`, `SpotlightRAGLiveView`, `SpotlightRAGViewModel`, `ModelRuntimeView`, `PrivateCloudComputeView`, `ImageInputViewModel`, `ToolCallingModeLabViewModel`, `ReasoningLevelComparisonViewModel`).
  - `Foundation Lab Watch` (`WatchHomeView`, `WatchResponseView`) and all 12 model-executing `AppIntents`.

### 3. Privacy Manifests & Off-Device Disclosures
- Added `Foundation Lab/PrivacyInfo.xcprivacy`:
  - `NSPrivacyTracking = false`, empty `NSPrivacyTrackingDomains`.
  - `NSPrivacyAccessedAPICategoryUserDefaults` (`CA92.1`).
  - `NSPrivacyAccessedAPICategoryFileTimestamp` (`C617.1`, `DDA9.1`).
  - Declared off-device app-functionality data types (`NSPrivacyCollectedDataTypeSearchHistory` for Search1API web search, `NSPrivacyCollectedDataTypePhotosorVideos` for Gemini Video lab, and `NSPrivacyCollectedDataTypeOtherUserContent` for Gemini prompts, Open-Meteo weather queries, and Web Metadata URLs).
- Added `Foundation Lab Watch/PrivacyInfo.xcprivacy` (`NSPrivacyTracking = false`).
- Added `PRIVACY.md` in the repository root documenting on-device execution, local storage, optional off-device services, and permissions.

### 4. Info.plist Privacy Usage Descriptions & Entitlements
- Edited `Foundation Lab/FoundationLab-macOS.entitlements`:
  - Removed unused `com.apple.developer.healthkit` (HealthKit is iOS-only in this app) and unused `com.apple.security.files.bookmarks.app-scope`.
- Edited `FoundationLab.xcodeproj/project.pbxproj` (Debug and Release):
  - Disabled unused `ENABLE_INCOMING_NETWORK_CONNECTIONS` (`NO`) and `REGISTER_APP_GROUPS` (`NO`).
  - Removed unnecessary `INFOPLIST_KEY_NSHealthUpdateUsageDescription` (the app only reads HealthKit data) and legacy `NSCalendarsUsageDescription` / `NSRemindersUsageDescription` / `NSLocationUsageDescription`.
  - Refined `NSAppleMusicUsageDescription`, `NSCalendarsFullAccessUsageDescription`, `NSContactsUsageDescription`, `NSHealthShareUsageDescription`, `NSLocationWhenInUseUsageDescription`, and `NSRemindersFullAccessUsageDescription` to be accurate, specific, and mention Foundation Lab.
  - Added `INFOPLIST_KEY_NSHumanReadableCopyright` on `Foundation Lab` and `INFOPLIST_KEY_ITSAppUsesNonExemptEncryption = NO` on `Foundation Lab Watch`.

### 5. App Store Review Readiness Polish
- Added `Foundation Lab/Views/PrivacyOverviewView.swift` and updated `SettingsView.swift` with an in-app **Privacy & Data** screen, **Source Code & Documentation** link, and **Support** link; replaced `preconditionFailure` URL helpers with optional `URL` bindings; enabled Settings access on non-macOS targets (`#if !os(macOS)`) in `LibraryView.swift`, `PlaygroundView.swift`, `RunsView.swift`, and `SettingsView.swift`.
- Updated `GeminiVideoInputView.swift` and `GeminiDeveloperVideoLanguageModel.swift` to disclose that videos and prompts are sent to Google's Gemini API using the user's own API key, added a Google AI Studio key link in the sheet, and replaced the developer `GEMINI_API_KEY` launch hint with a toolbar instruction.
- Clarified Open-Meteo and Search1API usage in `ExperimentTemplate+Recipes.swift`.
- Removed beta OS build numbers (`macOS 27.0 beta build 26A5353q`), repo-internal script paths (`Tools/ImageInputProbe/...`), and `Xcode 27 SDK` jargon from user-facing views, errors, and stale `Foundation Lab/Localizable.xcstrings` keys.

---

## Final Verification Results

- **Xcode toolchain**: Xcode 27.2 (`27B52`, `/Applications/Xcode.app/Contents/Developer`)
  *(Note: default `xcode-select -p` on this machine pointed to Xcode 27.1; `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer` was used to match the Xcode 27.2+ requirement.)*
- **SwiftLint** (`swiftlint lint --strict --config .swiftlint.yml`):
  - **Passed**: `0 violations, 0 serious` across `333` files.
- **FoundationLabCore Tests** (`swift test --package-path .`):
  - **Passed**: `55` XCTest tests executed (`4` skipped, `0` failures) + `5` Swift Testing tests in `3` suites passed (`0` failures).
- **macOS Build** (`xcodebuild -project FoundationLab.xcodeproj -scheme 'Foundation Lab' -destination 'generic/platform=macOS' CODE_SIGNING_ALLOWED=NO build`):
  - **`** BUILD SUCCEEDED **`**, `0` errors, `0` warnings in `Foundation Lab/` and `FoundationLabCore/`.
  - Verified `PrivacyInfo.xcprivacy` bundled at `Contents/Resources/PrivacyInfo.xcprivacy` and validated generated `Info.plist`.
- **iOS Simulator Build** (`xcodebuild -project FoundationLab.xcodeproj -scheme 'Foundation Lab' -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build`):
  - **`** BUILD SUCCEEDED **`**, `0` errors, `0` warnings in `Foundation Lab/`, `FoundationLabCore/`, and `Foundation Lab Watch/`.
  - Verified `PrivacyInfo.xcprivacy` bundled in `Foundation Lab.app/PrivacyInfo.xcprivacy`.
- **iOS Device Build** (`xcodebuild -project FoundationLab.xcodeproj -scheme 'Foundation Lab' -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build`):
  - **`** BUILD SUCCEEDED **`**, `0` errors, `0` warnings in `Foundation Lab/`, `FoundationLabCore/`, and `Foundation Lab Watch/`.
  - Verified `PrivacyInfo.xcprivacy` bundled in both `Foundation Lab.app/PrivacyInfo.xcprivacy` and `Foundation Lab.app/Watch/Foundation Lab Watch.app/PrivacyInfo.xcprivacy`, and verified generated `Info.plist` usage descriptions.

---

## Open Issues / Pre-Submission Follow-Ups

1. **App Store Connect Privacy Policy URL**: Set the Privacy Policy URL in App Store Connect (for example, pointing to `PRIVACY.md` after merging to `main` or to your website privacy page).
2. **Gemini Video Model ID**: `GeminiVideoInputViewModel.modelName` is set to `"gemini-3.5-flash"`. Confirm this model ID is active on Google's `v1beta` endpoint at submission time.
3. **Release Signing / Bundle ID Disambiguator**: `SampleCode.xcconfig` (`SAMPLE_CODE_DISAMBIGUATOR=${DEVELOPMENT_TEAM}`) is attached only to Project Debug in `FoundationLab.xcodeproj/project.pbxproj`, while both Debug and Release reference `com.rudrankriyam.foundationlab$(SAMPLE_CODE_DISAMBIGUATOR)`. Confirm your intended Release bundle ID and manual provisioning profile settings before archiving.
4. **Optional Platform Icons**: `Foundation Lab.icon/icon.json` does not currently include a `visionOS` (`xros`) entry, and `Foundation Lab TV` does not have an app icon configured—relevant if submitting those platforms alongside iPhone, iPad, and Mac.
5. **Localization Review**: Newer non-English translations in `Foundation Lab/Localizable.xcstrings` (such as Gemini error strings) appear machine-translated and should be reviewed by native speakers before or shortly after release.
6. **Search1API Keyless Endpoint**: The built-in Web Search tool (`Search1WebSearchTool`) uses Search1API's free keyless endpoint (`https://api.search1api.com/search`), which can rate-limit under heavy traffic.
7. **On-Device Hardware QA**: Verify end-to-end flows on physical iPhone, iPad, and Mac hardware both with Apple Intelligence enabled and with Apple Intelligence disabled/ineligible.
