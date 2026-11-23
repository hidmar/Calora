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
    var pendingDestination: String? = nil
    
    private init() {}
    
    @MainActor
    func openScanner() {
        selectedTab = 0
        showVoiceLog = false
        showBarcodeScanner = false
        showQuickText = false
        pendingDestination = "scan"
        
        // Reset and trigger presentation with a slight delay so SwiftUI registers state transition
        showCameraScanner = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            self.showCameraScanner = true
            self.pendingDestination = nil
            HapticManager.shared.action()
        }
    }
    
    @MainActor
    func openVoice() {
        selectedTab = 0
        showCameraScanner = false
        showBarcodeScanner = false
        showQuickText = false
        pendingDestination = "voice"
        
        showVoiceLog = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            self.showVoiceLog = true
            self.pendingDestination = nil
            HapticManager.shared.action()
        }
    }
    
    @MainActor
    func openBarcode() {
        selectedTab = 0
        showCameraScanner = false
        showVoiceLog = false
        showQuickText = false
        pendingDestination = "barcode"
        
        showBarcodeScanner = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            self.showBarcodeScanner = true
            self.pendingDestination = nil
            HapticManager.shared.action()
        }
    }
    
    @MainActor
    func openQuickText() {
        selectedTab = 0
        showCameraScanner = false
        showVoiceLog = false
        showBarcodeScanner = false
        pendingDestination = "text"
        
        showQuickText = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            self.showQuickText = true
            self.pendingDestination = nil
            HapticManager.shared.action()
        }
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
