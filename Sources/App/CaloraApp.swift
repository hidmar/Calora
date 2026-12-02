import SwiftUI
#if canImport(LockedCameraCapture)
import LockedCameraCapture
#endif

@main
struct CaloraApp: App {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding: Bool = false
    @State private var authManager = AuthManager.shared
    @State private var appearance = AppearanceManager.shared

    var body: some Scene {
        WindowGroup {
            Group {
                if authManager.isCheckingSession {
                    ZStack {
                        Color(hex: "0D0D0F").ignoresSafeArea()
                        PulsingLogoView(text: "Calora")
                    }
                } else if authManager.currentUser == nil {
                    AuthView()
                } else if !hasCompletedOnboarding {
                    OnboardingView()
                } else {
                    MainTabView()
                }
            }
            .preferredColorScheme(appearance.preferredColorScheme)
            .onAppear {
                appearance.applyToWindows()
            }
            .onOpenURL { url in
                guard url.scheme == "calora" else { return }
                
                // 1. Check for quick-action shortcuts (calora://scan, calora://voice, etc.)
                if NavigationCoordinator.shared.handle(url: url) {
                    return
                }
                
                // 2. Intercept the calora:// OAuth callback from Apple/Google
                // and hand it to Supabase to exchange for a real session.
                Task {
                    do {
                        try await SupabaseManager.shared.handleAuthCallback(url: url)
                        // Refresh the observable auth state so the root view
                        // automatically transitions from AuthView → MainTabView.
                        await authManager.checkSession()
                    } catch {
                        print("[CaloraApp] OAuth callback handling failed: \(error)")
                    }
                }
            }
            .onContinueUserActivity(NSUserActivityTypeLockedCameraCapture) { _ in
                NavigationCoordinator.shared.openScanner()
            }
        }
    }
}

