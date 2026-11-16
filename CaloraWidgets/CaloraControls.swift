import WidgetKit
import SwiftUI
import AppIntents

@available(iOS 18.0, *)
struct ScanMealControlWidget: ControlWidget {
    static let kind: String = "com.hidegmark.Calora.ScanMealControl"

    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: Self.kind) {
            ControlWidgetButton(action: ScanMealIntent()) {
                Label("Scan Meal", systemImage: "camera.viewfinder")
            }
        }
        .displayName("Scan Meal")
        .description("Instantly open Calora AI food scanner.")
    }
}

@available(iOS 18.0, *)
struct VoiceLogControlWidget: ControlWidget {
    static let kind: String = "com.hidegmark.Calora.VoiceLogControl"

    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: Self.kind) {
            ControlWidgetButton(action: VoiceLogMealIntent()) {
                Label("Voice Log", systemImage: "waveform")
            }
        }
        .displayName("Voice Log")
        .description("Instantly describe your meal with voice in Calora.")
    }
}

@available(iOS 18.0, *)
struct ScanBarcodeControlWidget: ControlWidget {
    static let kind: String = "com.hidegmark.Calora.ScanBarcodeControl"

    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: Self.kind) {
            ControlWidgetButton(action: ScanBarcodeIntent()) {
                Label("Scan Barcode", systemImage: "barcode.viewfinder")
            }
        }
        .displayName("Scan Barcode")
        .description("Instantly scan packaged food barcodes in Calora.")
    }
}
