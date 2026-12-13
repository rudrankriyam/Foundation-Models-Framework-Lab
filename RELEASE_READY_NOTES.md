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

### 6. Phase 2: Simulator/macOS QA, Localization, Screenshots & Metadata

#### Simulator & macOS QA Findings and Fixes (`feb8471`)
Tested booted builds across macOS (`Foundation Lab.app`), `iPad Pro 13-inch (M5)` (`55CE95BE-6E92-427A-9BCF-E897B0B82BB3`), and `iPhone 18 Pro` (`2E67820E-D917-4CE2-BCA0-F7C351269C6C`) across default launch (unavailable sheet), Library, Playground, Tool recipes, Guided Labs, Runs, Settings, Light/Dark modes, Accessibility Extra Large Dynamic Type, and Arabic (`ar_SA`) RTL:
- **Missing unavailability icon**: `"sparkles.slash"` is not a valid SF Symbol and rendered blank in `Foundation Lab/Views/ModelUnavailableView.swift` and `Foundation Lab/Views/Components/ModelAvailabilityBanner.swift`; replaced with `"exclamationmark.triangle"` / `"exclamationmark.triangle.fill"`.
- **iPadOS/iOS `Runtime` row height inflation**: Wrapping a `Label` inside `LabeledContent("Runtime")` in `Foundation Lab/Views/Library/ExperimentPreviewView.swift` and `Foundation Lab/Views/Runs/RunConfigurationSection.swift` inflated that list row to ~200pt of blank vertical space; replaced with `HStack(spacing: Spacing.xSmall)`.
- **Accessibility Extra Large Dynamic Type overflow/truncation**: Under `accessibility-extra-large` on compact iPhone, `PlaygroundHeaderView` and `ModelAvailabilityBanner` truncated and pushed out of safe areas, overlapping the navigation bar and tab bar. Added `.fixedSize(horizontal: false, vertical: true)` and a vertical fallback in `Foundation Lab/Views/Playground/PlaygroundHeaderView.swift`, moved header/banner into `PlaygroundTranscriptView`'s scroll content when `dynamicTypeSize.isAccessibilitySize` (`PlaygroundView.swift`, `PlaygroundTranscriptView.swift`), and adjusted compact banner layout in `ModelAvailabilityBanner.swift`.
- **Guided Lab prompt chip wrapping & result line breaks**: `PromptSuggestions` in `Foundation Lab/Views/Examples/Components/ExampleViewBase.swift` truncated longer prompt chips on macOS (`"Recommend a book about space explo..."`) and gave uneven heights on iPad; switched to full-width multiline `.plain` bordered cards with uniform row height and compact `minimumColumnWidth` (`160` on compact iPhone vs `220` regular/macOS). Left-aligned `StructuredDataView`'s content stack, and updated `ResultDisplay.swift` to use `.inlineOnlyPreservingWhitespace` so `@Generable` line breaks render cleanly instead of collapsing into one line.
- **Re-verification**: Rebuilt iOS Simulator and macOS, re-captured fixed screens (and all 15 raw/final screens), and visually inspected every fix.

#### In-App Localization (15 Languages + RTL) (`5ce56a9`, `fb39d5b`)
- Added `ru`, `nl`, `tr`, `ar`, and `id` alongside existing `en, de, es, fr, it, ja, ko, pt-BR, zh-Hans, zh-Hant` (`knownRegions` updated in `FoundationLab.xcodeproj/project.pbxproj`).
- Filled missing/stale entries across `Foundation Lab/Localizable.xcstrings` (`1,555` keys), `Foundation Lab/AppShortcuts.xcstrings` (`20` keys), `Foundation Lab Watch/Localizable.xcstrings` (`32` keys), and added `Foundation Lab/InfoPlist.xcstrings` (`10` usage-description keys) with 0 missing translations and 0 format-specifier mismatches.
- Updated directional SF Symbols (`chevron.forward` / `.flipsForRightToLeftLayoutDirection`) in `PromptHistory.swift`, `TranscriptEntryBrowserView.swift`, `AgentFlowInspectorView.swift`, and `ToolTrajectoryPathView.swift`, and visually verified Arabic (`ar_SA`) RTL layout on iPhone and iPad.

#### App Store Screenshots (Saved Outside Repo)
- Captured real app screens on `iPhone 18 Pro Max` (`764EA42B-39D6-452B-9EBF-0D1B6AA50843`), `iPad Pro 13-inch (M5)`, and `macOS` (`screencapture -l <windowID> -o`), saved raw captures to `~/Developer/agy-logs/fl-screenshots/raw/`, and composited 15 opaque RGB PNGs (`hasAlpha: no`) into `~/Developer/agy-logs/fl-screenshots/{iphone-6.9,ipad-13,mac}/`:
  - `iphone-6.9/`: `01-library.png` .. `05-runs-transcript.png` (`1320x2868`)
  - `ipad-13/`: `01-library.png` .. `05-runs-transcript.png` (`2064x2752`)
  - `mac/`: `01-library.png` .. `05-runs-transcript.png` (`2880x1800`)

#### App Store Metadata JSONs (Saved Outside Repo)
- Generated and validated all 16 App Store locales (`en-US, de-DE, es-ES, es-MX, fr-FR, it, ja, ko, pt-BR, zh-Hans, zh-Hant, ru, nl-NL, tr, ar-SA, id`) under `~/Developer/agy-logs/fl-asc-metadata/{app-info,version/1.0}/<locale>.json` (name `"Foundation Lab"`, subtitles `<= 30` chars, UTF-8 keywords `<= 100` bytes with no spaces after commas and no overlap with name/subtitle, promo text `<= 170` chars):

| Locale | Subtitle | KW Bytes | Promo | Desc |
| --- | --- | --- | --- | --- |
| `en-US` | 28 | 98 | 113 | 1003 |
| `de-DE` | 27 | 97 | 118 | 1119 |
| `es-ES` | 25 | 95 | 123 | 1177 |
| `es-MX` | 25 | 95 | 124 | 1140 |
| `fr-FR` | 25 | 96 | 132 | 1128 |
| `it` | 24 | 92 | 131 | 1099 |
| `ja` | 20 | 85 | 64 | 622 |
| `ko` | 21 | 99 | 80 | 651 |
| `pt-BR` | 25 | 94 | 124 | 1112 |
| `zh-Hans` | 21 | 99 | 53 | 517 |
| `zh-Hant` | 21 | 89 | 52 | 524 |
| `ru` | 23 | 95 | 129 | 1128 |
| `nl-NL` | 26 | 94 | 114 | 1077 |
| `tr` | 24 | 94 | 139 | 1103 |
| `ar-SA` | 23 | 97 | 95 | 980 |
| `id` | 27 | 86 | 114 | 1075 |

---

## Final Verification Results (Phase 2 Final)

- **Xcode toolchain**: Xcode 27.2 (`27B52`, `/Applications/Xcode.app/Contents/Developer`)
  *(Note: default `xcode-select -p` on this machine pointed to Xcode 27.1; `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer` was used to match the Xcode 27.2+ requirement.)*
- **SwiftLint** (`swiftlint lint --strict --config .swiftlint.yml`):
  - **Passed**: `0 violations, 0 serious` across `333` files.
- **Tests** (`swift test --package-path FoundationLabCore` & root `swift test`):
  - **Passed**: `55` XCTest tests executed (`4` skipped, `0` failures) + `5` Swift Testing tests in `3` suites passed (`0` failures).
- **macOS Build** (`xcodebuild -project FoundationLab.xcodeproj -scheme 'Foundation Lab' -destination 'generic/platform=macOS' CODE_SIGNING_ALLOWED=NO build`):
  - **`** BUILD SUCCEEDED **`**, `0` errors, `0` warnings in `Foundation Lab/`, `FoundationLabCore/`, and `Foundation Lab Watch/`.
- **iOS Simulator Build** (`xcodebuild -project FoundationLab.xcodeproj -scheme 'Foundation Lab' -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build`):
  - **`** BUILD SUCCEEDED **`**, `0` errors, `0` warnings in `Foundation Lab/`, `FoundationLabCore/`, and `Foundation Lab Watch/`.
- **iOS Device Build** (`xcodebuild -project FoundationLab.xcodeproj -scheme 'Foundation Lab' -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build`):
  - **`** BUILD SUCCEEDED **`**, `0` errors, `0` warnings in `Foundation Lab/`, `FoundationLabCore/`, and `Foundation Lab Watch/`.
- **Localization Bundle Check**: Verified all `15` `.lproj` bundles (`ar, de, en, es, fr, id, it, ja, ko, nl, pt-BR, ru, tr, zh-Hans, zh-Hant`) compile cleanly in built `.app` targets.

---

## Open Issues / Pre-Submission Follow-Ups

1. **App Store Connect Privacy Policy URL**: Set the Privacy Policy URL in App Store Connect (for example, pointing to `PRIVACY.md` after merging to `main` or to your website privacy page).
2. **Gemini Video Model ID**: `GeminiVideoInputViewModel.modelName` is set to `"gemini-3.5-flash"`. Confirm this model ID is active on Google's `v1beta` endpoint at submission time.
3. **Release Signing / Bundle ID Disambiguator**: `SampleCode.xcconfig` (`SAMPLE_CODE_DISAMBIGUATOR=${DEVELOPMENT_TEAM}`) is attached only to Project Debug in `FoundationLab.xcodeproj/project.pbxproj`, while both Debug and Release reference `com.rudrankriyam.foundationlab$(SAMPLE_CODE_DISAMBIGUATOR)`. Confirm your intended Release bundle ID and manual provisioning profile settings before archiving.
4. **Optional Platform Icons**: `Foundation Lab.icon/icon.json` does not currently include a `visionOS` (`xros`) entry, and `Foundation Lab TV` does not have an app icon configured—relevant if submitting those platforms alongside iPhone, iPad, and Mac.
5. **Native Speaker Review**: All 15 localizations (`ru, nl, tr, ar, id` plus filled keys in the existing 10 languages) and 16 App Store metadata locales are complete and validated, and should receive a quick native-speaker sanity pass before release.
6. **Search1API Keyless Endpoint**: The built-in Web Search tool (`Search1WebSearchTool`) uses Search1API's free keyless endpoint (`https://api.search1api.com/search`), which can rate-limit under heavy traffic.
7. **`iPhone Duo` Simulator Runtime Note**: The requested `"iPhone Duo"` simulator (`B9B3A8B7-4CF1-4799-ADFC-5EE8A1ACD285`, runtime `iOS-27-2-iPhone19-4` build `24B91016s`) repeatedly failed CoreSimulator data migration on boot (`Data Migration Failed`) and timed out on `simctl install`, so iPhone QA was run on `iPhone 18 Pro` (`2E67820E-D917-4CE2-BCA0-F7C351269C6C`) and 6.9-inch App Store captures on `iPhone 18 Pro Max` (`764EA42B-39D6-452B-9EBF-0D1B6AA50843`).
8. **On-Device Hardware QA**: Verify end-to-end flows on physical iPhone, iPad, and Mac hardware both with Apple Intelligence enabled and with Apple Intelligence disabled/ineligible.
