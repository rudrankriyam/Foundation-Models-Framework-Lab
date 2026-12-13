# Foundation Lab Privacy Policy

Foundation Lab is an Apple Foundation Models developer workbench for iPhone, iPad, Mac, visionOS, and Apple Watch.

## Summary

- **On-device by default:** Core Playground experiments, structured output, schemas, languages, and Health Chat run locally using Apple Intelligence and the on-device Foundation Models runtime when available on your device.
- **No tracking or developer servers:** Foundation Lab does not track you, show advertisements, include third-party analytics SDKs, or send data to developer-hosted servers.
- **User-initiated off-device services:** Certain optional labs and built-in tools send the specific inputs required for that feature to Apple or third-party services when you choose to run them.

## Local Storage

Foundation Lab stores your active experiment configuration, saved experiments, run history, and Document Q&A source references locally on your device using `UserDefaults`, Application Support files, and SwiftData (for authorized Health chat sessions).

## Optional Off-Device Services

When you explicitly select or run one of the following features, Foundation Lab sends only the data needed to perform that action:

- **Apple Private Cloud Compute:** When you switch the runtime to Private Cloud Compute in Playground, supported labs, or the Apple Watch companion app, prompts are processed by Apple's Private Cloud Compute service.
- **Apple Speech Recognition:** When you use Voice input in Playground, speech audio may be processed by Apple's speech recognition servers when server-based recognition is active.
- **Google Gemini API (Gemini Video Lab):** When you supply your own Google AI Studio API key and run the Gemini Video lab, your selected video file (under 14 MB), prompt, and instructions are sent directly to `generativelanguage.googleapis.com`. Your API key is held in memory for the current session only.
- **Search1API (Web Search Tool):** When you enable and trigger the Web Search tool in Playground or Shortcuts, the search query is sent to `api.search1api.com`.
- **Open-Meteo (Weather Tool):** When you enable and trigger the Weather tool, the resolved city coordinates for your weather query are sent to `api.open-meteo.com`.
- **Web Metadata Tool:** When you ask the model to inspect a URL with the Web Metadata tool, Apple's `LinkPresentation` framework fetches metadata from that URL.
- **Apple Music & Apple Maps:** When you run the Music or Location tools, queries are sent to Apple Music catalog services or Apple Maps geocoding and local search services.
- **Hugging Face (Document Q&A):** On first use of Document Q&A (RAG), the app downloads the open-source local text-embedding model (`minishlab/potion-base-4M`) from `huggingface.co` so document indexing and retrieval run locally afterward.

## System Permissions

Foundation Lab requests system permissions only when you run a feature or tool that needs them:

- **Microphone & Speech Recognition:** For Voice input in Playground.
- **Contacts, Calendar & Reminders:** For the Contacts, Calendar, and Reminders tools in Playground and Shortcuts. Write actions require your explicit confirmation in the app.
- **Location:** For the Location tool in Playground and Shortcuts.
- **HealthKit (iOS, read-only):** For the Health dashboard and Health Chat. Foundation Lab only reads the metrics you authorize and never writes Health data.
- **Apple Music:** For searching the Apple Music catalog and controlling playback with the Music tool.

You can review or revoke any permission at any time in your device's System Settings.

## Contact & Support

If you have privacy questions or feedback, please open an issue at [GitHub Issues](https://github.com/rudrankriyam/Foundation-Models-Framework-Lab/issues).
