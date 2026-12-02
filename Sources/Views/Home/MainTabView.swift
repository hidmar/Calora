import SwiftUI

struct MainTabView: View {
    @State private var coordinator = NavigationCoordinator.shared
    @State private var appearance = AppearanceManager.shared
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        TabView(selection: $coordinator.selectedTab) {
            DashboardView()
                .tag(0)
                .tabItem {
                    Label("Dashboard", systemImage: "chart.pie.fill")
                }
            
            HistoryView()
                .tag(1)
                .tabItem {
                    Label("History", systemImage: "clock.fill")
                }
            
            ProfileView()
                .tag(2)
                .tabItem {
                    Label("Profile", systemImage: "person.crop.circle")
                }
        }
        .tint(appearance.isDarkMode ? .white : Color(hex: "111113"))
        .preferredColorScheme(appearance.preferredColorScheme)
        .fullScreenCover(isPresented: $coordinator.showCameraScanner) {
            MainScreen()
        }
        .fullScreenCover(isPresented: $coordinator.showVoiceLog) {
            VoiceLogView()
        }
        .fullScreenCover(isPresented: $coordinator.showBarcodeScanner) {
            BarcodeScannerView()
        }
        .fullScreenCover(isPresented: $coordinator.showQuickText) {
            QuickTextView()
        }
        .onAppear {
            NotificationManager.shared.requestAuthorizationAndSchedule()
            NutritionManager.shared.syncToWidget(logs: SupabaseManager.shared.savedLogs)
            if coordinator.pendingDestination == "scan" || coordinator.showCameraScanner {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    coordinator.showCameraScanner = true
                    coordinator.pendingDestination = nil
                }
            }
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .inactive || newPhase == .background || newPhase == .active {
                NutritionManager.shared.syncToWidget(logs: SupabaseManager.shared.savedLogs)
            }
        }
    }
}
