<p align="center">
  <img src="Sources/Assets.xcassets/AppIcon.appiconset/flame_c_app_icon.png" width="120" height="120" alt="Calora Icon" style="border-radius: 26px;" />
</p>

<h1 align="center">Calora</h1>

<p align="center">
  <b>Instant, AI-powered nutrition tracking and calorie logging for iOS.</b>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/iOS-18.0+-black?style=flat-square&logo=apple" alt="iOS 18+" />
  <img src="https://img.shields.io/badge/Swift-5.0-F05138?style=flat-square&logo=swift&logoColor=white" alt="Swift 5" />
  <img src="https://img.shields.io/badge/Gemini_3.5_Flash-Google_AI-4285F4?style=flat-square&logo=google" alt="Google Gemini" />
  <img src="https://img.shields.io/badge/Backend-Supabase-3ECF8E?style=flat-square&logo=supabase&logoColor=white" alt="Supabase" />
  <img src="https://img.shields.io/badge/UI-SwiftUI-007AFF?style=flat-square&logo=swift&logoColor=white" alt="SwiftUI" />
</p>

---

## ⚡ Overview

**Calora** turns meal logging into a sub-second action. Point your phone at any plate, describe it with your voice, or scan a barcode—Calora's multi-modal AI breaks down calories, macros, micronutrients, and ingredients in real time.

---

## ✨ Features

| Feature | Description |
|---|---|
| 📸 **0.5x Ultra-Wide AI Scanner** | Instant food recognition using the ultra-wide lens. Fast vision analysis via Gemini 3.5 Flash-Lite with minimal latency (~1.5s). |
| 🎙️ **Voice & Quick Text** | Speak or type what you ate (e.g., *"2 scrambled eggs on sourdough with an iced latte"*) and get structured macro breakdowns. |
| 📊 **Dynamic Macro Dashboard** | Real-time tracking of Calories, Protein, Carbs, and Fats with visual progress rings, rollover budgets, and streak tracking. |
| 🥗 **AI Meal Suggestions** | Generates 3 balanced meal recommendations specifically calculated to fit your remaining macro budget for the day. |
| 🏷️ **Barcode Scanner** | Built-in camera scanner with automatic nutrition and ingredient lookup. |
| ⚡ **Instant Optimistic Logging** | 0ms UI delay—meals save locally and dismiss immediately while syncing to Supabase in the background. |
| 🩺 **Apple HealthKit Sync** | Automatically pulls active calorie burn to dynamically calibrate daily calorie targets. |
| 🔒 **iOS 18 Lock Screen & Controls** | Direct capture from Lock Screen (`CaloraCapture`) and Control Center widgets (`CaloraWidgets`). |
| 🎨 **Appearance & Liquid Glass** | Dark, Light, and System themes with customizable glassmorphic UI elements. |

---

## 🛠️ Tech Stack

* **Client**: SwiftUI, AVFoundation, WidgetKit, LockedCameraCapture
* **AI Engine**: Google Gemini API (`gemini-3.5-flash-lite` with `gemini-3.5-flash` fallback)
* **Backend & Auth**: [Supabase](https://supabase.com/) (PostgreSQL, Row Level Security, Auth)
* **Health & Fitness**: Apple HealthKit (`HKHealthStore`)
* **Project Generation**: [XcodeGen](https://github.com/yonaskolb/XcodeGen)

---

## 🚀 Getting Started

### Prerequisites

* macOS running Xcode 16+
* [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`)
* A free [Google AI Studio](https://aistudio.google.com/) API key
* A [Supabase](https://supabase.com/) project URL and Anon key

### 1. Clone the repository

```bash
git clone git@github.com:hidmar/Calora.git
cd Calora
```

### 2. Configure API Secrets

Copy the example secrets file and add your credentials:

```bash
cp Sources/Managers/Secrets.example.swift Sources/Managers/Secrets.swift
```

Fill in `Sources/Managers/Secrets.swift`:

```swift
enum Secrets {
    static let geminiAPIKey = "YOUR_GEMINI_API_KEY"
    static let supabaseURL = URL(string: "https://YOUR_PROJECT.supabase.co")!
    static let supabaseKey = "YOUR_SUPABASE_ANON_KEY"
}
```

> **Note:** `Secrets.swift` is strictly git-ignored to prevent accidental exposure of your private keys.

### 3. Generate the Xcode Project

```bash
xcodegen
```

This generates `Calora.xcodeproj` from `project.yml`.

### 4. Build and Run

Open `Calora.xcodeproj` in Xcode, select your connected iPhone (or Simulator), and press **⌘R**.

---

## 📂 Project Structure

```
Calora/
├── Sources/
│   ├── App/             # Entry point & system AppIntents
│   ├── Camera/          # 0.5x Ultra-Wide AVFoundation camera pipeline
│   ├── Managers/        # AI, Supabase, HealthKit, Haptics, Appearance
│   ├── Models/          # FoodLog, UserProfile, Onboarding models
│   └── Views/
│       ├── Auth/        # Authentication & login screens
│       ├── Home/        # Dashboard, Camera Scanner, Results, History, Profile
│       └── Onboarding/  # Initial biometric goal setup
├── CaloraWidgets/       # iOS 18 Control Center widgets
├── CaloraCapture/       # iOS 18 Locked Camera Capture extension
└── project.yml          # XcodeGen declarative project spec
```

---

<p align="center">
  <sub>Built with SwiftUI & Google Gemini.</sub>
</p>
