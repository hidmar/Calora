import Foundation
import AppIntents
import SwiftUI

@available(iOS 18.0, *)
struct ScanMealIntent: AppIntent, CameraCaptureIntent {
    static var title: LocalizedStringResource = "Scan Meal"
    static var description = IntentDescription("Opens Calora directly into the AI food scanner.")
    static var openAppWhenRun: Bool = true
    
    @MainActor
    func perform() async throws -> some IntentResult & OpensIntent {
        NavigationCoordinator.shared.openScanner()
        return .result(opensIntent: OpenURLIntent(URL(string: "calora://scan")!))
    }
}

@available(iOS 18.0, *)
struct VoiceLogMealIntent: AppIntent {
    static var title: LocalizedStringResource = "Voice Log Meal"
    static var description = IntentDescription("Opens Calora directly into voice food logging.")
    static var openAppWhenRun: Bool = true
    
    @MainActor
    func perform() async throws -> some IntentResult & OpensIntent {
        NavigationCoordinator.shared.openVoice()
        return .result(opensIntent: OpenURLIntent(URL(string: "calora://voice")!))
    }
}

@available(iOS 18.0, *)
struct ScanBarcodeIntent: AppIntent {
    static var title: LocalizedStringResource = "Scan Barcode"
    static var description = IntentDescription("Opens Calora directly into barcode scanning.")
    static var openAppWhenRun: Bool = true
    
    @MainActor
    func perform() async throws -> some IntentResult & OpensIntent {
        NavigationCoordinator.shared.openBarcode()
        return .result(opensIntent: OpenURLIntent(URL(string: "calora://barcode")!))
    }
}

@available(iOS 18.0, *)
struct CaloraShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: ScanMealIntent(),
            phrases: [
                "Scan meal with \(.applicationName)",
                "Scan my food with \(.applicationName)",
                "Track meal with \(.applicationName)",
                "Log food in \(.applicationName)"
            ],
            shortTitle: "Scan Meal",
            systemImageName: "camera.viewfinder"
        )
        AppShortcut(
            intent: VoiceLogMealIntent(),
            phrases: [
                "Voice log meal with \(.applicationName)",
                "Tell \(.applicationName) what I ate"
            ],
            shortTitle: "Voice Log",
            systemImageName: "waveform"
        )
        AppShortcut(
            intent: ScanBarcodeIntent(),
            phrases: [
                "Scan food barcode with \(.applicationName)"
            ],
            shortTitle: "Barcode Scan",
            systemImageName: "barcode.viewfinder"
        )
    }
}
