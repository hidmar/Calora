import SwiftUI

struct MainTabView: View {
    @State private var coordinator = NavigationCoordinator.shared
    @State private var appearance = AppearanceManager.shared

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
        .tint(.white)
        .preferredColorScheme(appearance.preferredColorScheme)
        .onAppear {
            NotificationManager.shared.requestAuthorizationAndSchedule()
        }
    }
}
