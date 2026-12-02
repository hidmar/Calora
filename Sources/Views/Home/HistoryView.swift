import SwiftUI

struct HistoryView: View {
    @State private var supabaseManager = SupabaseManager.shared
    @State private var selectedTab = 0
    @Environment(\.colorScheme) private var colorScheme
    
    var todayLogs: [FoodLog] {
        supabaseManager.savedLogs.filter { Calendar.current.isDateInToday($0.date) }
    }
    
    var olderLogs: [FoodLog] {
        supabaseManager.savedLogs.filter { !Calendar.current.isDateInToday($0.date) }
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                (colorScheme == .light ? Color(uiColor: .systemGroupedBackground) : Color(hex: "0D0D0F")).ignoresSafeArea()
                
                VStack {
                    Picker("View", selection: $selectedTab) {
                        Text("Meals").tag(0)
                        Text("Progress").tag(1)
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    .padding()
                    
                    if selectedTab == 0 {
                        List {
                            if !todayLogs.isEmpty {
                                Section(header: Text("Today").font(.headline).foregroundColor(.secondary)) {
                                    ForEach(todayLogs) { log in
                                        NavigationLink(destination: FoodLogDetailView(log: log)) {
                                            FoodLogCard(log: log)
                                        }
                                    }
                                }
                            }
                            
                            if !olderLogs.isEmpty {
                                Section(header: Text("Older").foregroundColor(.secondary)) {
                                    ForEach(olderLogs) { log in
                                        NavigationLink(destination: FoodLogDetailView(log: log)) {
                                            FoodLogCard(log: log)
                                        }
                                    }
                                }
                            }
                        }
                        .scrollContentBackground(.hidden)
                    } else {
                        ProgressAnalyticsView()
                    }
                    
                    Spacer()
                }
            }
            .navigationTitle("History")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                Task {
                    await supabaseManager.fetchLogs()
                }
            }
        }
    }
}

struct FoodLogCard: View {
    let log: FoodLog
    @Environment(\.colorScheme) private var colorScheme
    var healthEmoji: String {
        guard let s = log.healthScore else { return "➖" }
        if s >= 8 { return "🌟" }
        if s >= 5 { return "⭐️" }
        return "🙅"
    }
    
    var body: some View {
        HStack(spacing: 12) {
            // Thumbnail
            FoodImageView(imageUrl: log.imageUrl, mealName: log.name, width: 60, height: 60, showPlaceholder: true)
                .cornerRadius(12)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(log.name)
                    .font(.headline)
                    .foregroundColor(.primary)
                    .lineLimit(1)
                
                HStack(spacing: 8) {
                    Text("\(log.calories) kcal")
                        .font(.caption).bold()
                        .foregroundColor(.primary)
                    
                    Text("·")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Text("\(log.totalWeight)g")
                        .font(.caption).bold()
                        .foregroundColor(.secondary)
                    
                    if let score = log.healthScore {
                        Text("\(healthEmoji) \(score)/10")
                            .font(.caption).bold()
                            .foregroundColor(.primary)
                    }
                }
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 2) {
                Text("P: \(log.protein)g")
                Text("C: \(log.carbs)g")
                Text("F: \(log.fat)g")
            }
            .font(.caption2)
            .foregroundColor(.secondary)
        }
        .padding(.vertical, 4)
        .listRowBackground(colorScheme == .light ? Color(uiColor: .secondarySystemGroupedBackground) : Color(hex: "1A1A1E"))
    }
}
