import Foundation
import SwiftUI

@Observable
final class NavigationCoordinator: @unchecked Sendable {
    static let shared = NavigationCoordinator()
    
    var selectedTab: Int = 0
    var showCameraScanner: Bool = false
    var showVoiceLog: Bool = false
    var showBarcodeScanner: Bool = false
    var showQuickText: Bool = false
    
    private init() {}
    
    @MainActor
    func openScanner() {
        selectedTab = 0
        showVoiceLog = false
        showBarcodeScanner = false
        showQuickText = false
        showCameraScanner = true
        HapticManager.shared.action()
    }
    
    @MainActor
    func openVoice() {
        selectedTab = 0
        showCameraScanner = false
        showBarcodeScanner = false
        showQuickText = false
        showVoiceLog = true
        HapticManager.shared.action()
    }
    
    @MainActor
    func openBarcode() {
        selectedTab = 0
        showCameraScanner = false
        showVoiceLog = false
        showQuickText = false
        showBarcodeScanner = true
        HapticManager.shared.action()
    }
    
    @MainActor
    func openQuickText() {
        selectedTab = 0
        showCameraScanner = false
        showVoiceLog = false
        showBarcodeScanner = false
        showQuickText = true
        HapticManager.shared.action()
    }
    
    @MainActor
    func handle(url: URL) -> Bool {
        guard url.scheme?.lowercased() == "calora" else { return false }
        
        let host = (url.host ?? "").lowercased()
        let path = url.path.lowercased()
        
        if host == "scan" || path.contains("scan") || host == "camera" {
            openScanner()
            return true
        } else if host == "voice" || path.contains("voice") {
            openVoice()
            return true
        } else if host == "barcode" || path.contains("barcode") {
            openBarcode()
            return true
        } else if host == "text" || path.contains("text") || host == "quick" {
            openQuickText()
            return true
        }
        return false
    }
}
