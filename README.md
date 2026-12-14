<p align="center">
  <img src="Sources/Assets.xcassets/AppIcon.appiconset/flame_c_app_icon.png" width="120" height="120" alt="Calora Icon" style="border-radius: 26px;" />
</p>

<h1 align="center">Calora</h1>

<p align="center">
  <b>Instant, AI-powered nutrition tracking and calorie logging for iOS.</b>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/iOS-17.0+%20%7C%2018.0-black?style=flat-square&logo=apple" alt="iOS 17+" />
  <img src="https://img.shields.io/badge/Swift-5.0-F05138?style=flat-square&logo=swift&logoColor=white" alt="Swift 5" />
  <img src="https://img.shields.io/badge/UI-SwiftUI-007AFF?style=flat-square&logo=swift&logoColor=white" alt="SwiftUI" />
  <img src="https://img.shields.io/badge/AI-Google_Gemini-4285F4?style=flat-square&logo=google" alt="Google Gemini" />
  <img src="https://img.shields.io/badge/Backend-Supabase-3ECF8E?style=flat-square&logo=supabase&logoColor=white" alt="Supabase" />
  <img src="https://img.shields.io/badge/Extensions-WidgetKit-5856D6?style=flat-square&logo=apple" alt="WidgetKit" />
</p>

---

## Overview

**Calora** turns meal logging into a sub-second action designed around Apple Human Interface Guidelines. Tap `+` to jump straight into the AI Camera, speak a meal aloud, scan a packaged barcode, or type a quick note—Calora breaks down calories, macros, micronutrients, portion weights, and personalized coaching insights in real time.

---

## Features

| Feature | Description |
|---|---|
| **1-Tap High-Speed AI Camera** | Launches directly from the `+` button with a 4-card mode dock (`Scan Food`, `Barcode`, `Voice`, `Gallery`), rounded viewfinder, torch toggle, and `1×` / `0.5×` lens switching. Uses `.speed` photo prioritization, single-pass `ImageIO` downsampling, and Gemini TLS pre-warming. |
| **Plate Segmentation & Ingredient Editing** | Interactive bounding-box overlay highlights detected items on the plate alongside gram weights, macro breakdowns, serving multipliers, and in-sheet Voice/Text AI refinement. |
| **Satiety, Energy & Coach's Tip** | Glanceable Apple Health-style metrics (**Fullness**, **Sustained Energy**, **Glucose**) paired with an incoming Apple iMessage-style personal coach tip. |
| **Fast Barcode Scanner (OpenFoodFacts v2)** | Field-projected v2 API lookups, near-focus lock, persistent on-disk barcode cache for instant repeat scans, accurate serving-size macro scaling, and 1-tap switching back to the food camera. |
| **Voice Log, Quick Text & Meal Suggestions** | On-device speech transcription (`SFSpeechRecognizer`), natural-language meal parsing, Favorites quick-add, and AI meal ideas tailored to your remaining daily macros. |
| **Dynamic Dashboard & 7-Day Analytics** | Calorie ring, Protein/Carbs/Fat macro cards, hydration tracker, calorie rollover, daily streaks, and Swift Charts visualizations for calorie adherence, health score trends, and weekly macro splits. |
| **Home Screen Widgets & iOS 18 Controls** | Light & Dark Small and Medium Home Screen widgets (`CaloraWidgets`) synced live via App Groups with automatic midnight reset, plus iOS 18 Control Center actions (`Scan Meal`, `Voice Log`, `Scan Barcode`) and Locked Camera Capture (`CaloraCapture`). |
| **Apple HealthKit & Instant Light/Dark Mode** | Reads active energy burn via `HKHealthStore` to calibrate daily targets, writes local-first with background Supabase sync, and includes a native Dark Mode switch that updates every tab immediately. |

---

## Architecture & Performance Highlights

- **Local-First Optimistic Persistence**: Meals update in memory and disk cache (`cachedFoodLogs.json`) immediately on save while syncing to Supabase in the background.
- **Low-Latency Gemini Cascade**: Uses `gemini-3.5-flash-lite` with `MINIMAL` thinking and a `10s` failover timeout cascading to `gemini-3.5-flash`, split `visionPrompt` / `textPrompt` schemas to cut token overhead, and SHA-256 response caching.
- **App Group Widget Sync**: Shares snapshots via both an App Group JSON container (`calora_widget_data.json`) and shared `UserDefaults` (`group.com.hidegmark.Calora`), reloading `WidgetKit` timelines on meal save, target changes, and app lifecycle transitions.

---

## Tech Stack

- **UI & Charts**: SwiftUI, Swift Charts, PhotosUI
- **Camera & Media**: AVFoundation, ImageIO, Speech (`SFSpeechRecognizer`)
- **System Extensions**: WidgetKit, AppIntents, LockedCameraCapture, ExtensionKit
- **Health**: Apple HealthKit (`HKHealthStore`)
- **AI & Food Data**: Google Gemini REST API, OpenFoodFacts API v2
- **Backend & Auth**: [Supabase](https://supabase.com/) (`supabase-swift`)
- **Project Spec**: [XcodeGen](https://github.com/yonaskolb/XcodeGen)

---

## Getting Started

### Prerequisites

- macOS with Xcode 16+
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`)
- A [Google AI Studio](https://aistudio.google.com/) API key
- A [Supabase](https://supabase.com/) project URL and Anon key

### 1. Clone the Repository

```bash
git clone https://github.com/hidmar/Calora.git
cd Calora
```

### 2. Configure API Secrets

Copy the template secrets file into `Sources/Managers/` and fill in your credentials:

```bash
cp Secrets.example.swift Sources/Managers/Secrets.swift
```

```swift
import Foundation

enum Secrets {
    static let geminiAPIKey = "YOUR_GEMINI_API_KEY"
    static let supabaseURL = URL(string: "https://YOUR_PROJECT.supabase.co")!
    static let supabaseKey = "YOUR_SUPABASE_ANON_KEY"
}
```

> `Sources/Managers/Secrets.swift` is git-ignored and excluded from commits.

### 3. Generate the Xcode Project

```bash
xcodegen generate
```

### 4. Signing & Physical Device Setup

If running on a physical iPhone, open `Calora.xcodeproj` in Xcode and set your own Development Team and Bundle Identifier prefix across `Calora`, `CaloraWidgets`, and `CaloraCapture`, and ensure the App Group (`group.com.hidegmark.Calora` or your custom group ID) is enabled under **Signing & Capabilities** for all three targets.

### 5. Build and Run

Select your iPhone or iOS Simulator target in Xcode and press **⌘R**.

---

## Project Structure

```text
Calora/
├── Sources/
│   ├── App/                 # CaloraApp entry point & system AppIntents
│   ├── Assets.xcassets/     # AppIcon, CaloraLogo, and scaled CaloraWidgetLogo assets
│   ├── Camera/              # AVFoundation camera session, lens toggle, torch & ImageIO downsampling
│   ├── Managers/            # AIManager, AppearanceManager, AuthManager, HealthKit, Nutrition, Supabase
│   ├── Models/              # FoodLog, UserProfile, OnboardingState, WidgetSharedData
│   └── Views/
│       ├── Auth/            # Sign-in and onboarding authentication views
│       ├── Home/            # Dashboard, MainScreen camera, BarcodeScanner, Results, History, Profile
│       └── Onboarding/      # Biometric onboarding and target calculation
├── CaloraWidgets/           # Home Screen widgets & iOS 18 Control Center controls
├── CaloraCapture/           # iOS 18 Locked Camera Capture extension
├── Secrets.example.swift    # Safe template for API keys (copy to Sources/Managers/Secrets.swift)
└── project.yml              # XcodeGen declarative specification
```

---

<p align="center">
  <sub>Built with SwiftUI, Google Gemini, Supabase, and WidgetKit.</sub>
</p>
