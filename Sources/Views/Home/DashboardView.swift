import SwiftUI

// MARK: - Dashboard

struct DashboardView: View {
    @State private var supabaseManager = SupabaseManager.shared
    @State private var showActionMenu = false
    @State private var coordinator = NavigationCoordinator.shared
    @State private var showResults = false
    
    @Environment(\.colorScheme) private var colorScheme
    @State private var selectedDay = 0 // 0 = Today, 1 = Yesterday
    @State private var showProfileSheet = false
    @State private var profileImageManager = ProfileImageManager.shared
    @AppStorage("dailyCalorieGoal") private var dailyCalorieGoal: Int = 2000
    @AppStorage("baseProtein") private var baseProtein: Int = 150
    @AppStorage("baseCarbs") private var baseCarbs: Int = 200
    @AppStorage("baseFat") private var baseFat: Int = 65
    @AppStorage("waterIntake") private var waterIntake: Int = 0
    @AppStorage("waterGoal") private var waterGoal: Int = 2000

    var targetDate: Date {
        Calendar.current.date(byAdding: .day, value: -selectedDay, to: Date()) ?? Date()
    }

    var targetDateLogs: [FoodLog] {
        supabaseManager.savedLogs
            .filter { Calendar.current.isDate($0.date, inSameDayAs: targetDate) }
            .sorted { $0.date > $1.date }
    }

    var dynamicCalorieGoal: Int {
        let enableRollover = UserDefaults.standard.bool(forKey: "enableRollover")
        if enableRollover {
            return NutritionManager.shared.adjustedCalorieTarget(logs: supabaseManager.savedLogs)
        }
        return dailyCalorieGoal
    }

    var consumedCalories: Int { targetDateLogs.reduce(0) { $0 + $1.calories } }
    var remainingCalories: Int { dynamicCalorieGoal - consumedCalories }
    var calorieProgress: Double { min(Double(consumedCalories) / Double(max(1, dynamicCalorieGoal)), 1.0) }
    var macros: (protein: Int, carbs: Int, fat: Int) {
        (targetDateLogs.reduce(0) { $0 + $1.protein },
         targetDateLogs.reduce(0) { $0 + $1.carbs },
         targetDateLogs.reduce(0) { $0 + $1.fat })
    }

    var body: some View {
        NavigationView {
            ZStack(alignment: .bottom) {
                (colorScheme == .light ? Color(uiColor: .systemGroupedBackground) : Color(hex: "0D0D0F")).ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 20) {

                        // MARK: Top Nav
                        HStack(alignment: .center) {
                            HStack(spacing: 8) {
                                Image("CaloraLogo")
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 24, height: 24)
                                Text("Calora")
                                    .font(.system(size: 22, weight: .bold, design: .rounded))
                                    .foregroundColor(colorScheme == .light ? .primary : .white)
                            }
                            Spacer()
                            HStack(spacing: 10) {
                                // Streak Badge
                                HStack(spacing: 4) {
                                    Text("🔥")
                                        .font(.caption)
                                    Text("\(NutritionManager.shared.currentStreak(logs: supabaseManager.savedLogs))")
                                        .font(.caption.bold())
                                        .foregroundColor(.primary)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(colorScheme == .light ? Color.black.opacity(0.06) : Color.white.opacity(0.12))
                                .clipShape(Capsule())

                                // Avatar
                                Button(action: { showProfileSheet = true }) {
                                    Group {
                                        if let img = profileImageManager.avatarImage {
                                            Image(uiImage: img)
                                                .resizable()
                                                .scaledToFill()
                                        } else {
                                            Image(systemName: "person.crop.circle.fill")
                                                .resizable()
                                                .foregroundColor(.secondary)
                                        }
                                    }
                                    .frame(width: 36, height: 36)
                                    .clipShape(Circle())
                                    .overlay(Circle().stroke(colorScheme == .light ? Color.black.opacity(0.1) : Color.white.opacity(0.2), lineWidth: 1.5))
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 8)

                        // MARK: Time Selector
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 0) {
                                ForEach(0..<7) { dayOffset in
                                    let title = dayOffset == 0 ? "Today" : (dayOffset == 1 ? "Yesterday" : dateString(for: dayOffset))
                                    DayPill(title: title, isSelected: selectedDay == dayOffset) {
                                        withAnimation { selectedDay = dayOffset }
                                    }
                                }
                            }
                            .padding(.horizontal, 20)
                        }
                        .padding(.horizontal, 20)

                        // MARK: Hero Calorie Card
                        HStack(alignment: .center, spacing: 20) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("\(remainingCalories)")
                                    .font(.system(size: 52, weight: .black, design: .rounded))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.5)
                                    .foregroundColor(.primary)
                                    .contentTransition(.numericText())
                                    .animation(.spring(response: 0.4), value: remainingCalories)
                                Text("Calories left")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)

                                VStack(spacing: 6) {
                                    StatRow(label: "Consumed", value: "\(consumedCalories) kcal")
                                    StatRow(label: "Target", value: "\(dynamicCalorieGoal) kcal")
                                }
                                .padding(.top, 8)
                            }

                            Spacer()

                            // Ring
                            ZStack {
                                Circle()
                                    .stroke(colorScheme == .light ? Color.black.opacity(0.08) : Color.white.opacity(0.08), lineWidth: 14)
                                Circle()
                                    .trim(from: 0, to: CGFloat(calorieProgress))
                                    .stroke(style: StrokeStyle(lineWidth: 14, lineCap: .round))
                                    .foregroundColor(colorScheme == .light ? Color(hex: "111113") : .white)
                                    .rotationEffect(.degrees(-90))
                                    .animation(.spring(response: 0.6, dampingFraction: 0.8), value: calorieProgress)

                            }
                            .frame(width: 110, height: 110)
                        }
                        .padding(24)
                        .background(colorScheme == .light ? Color(uiColor: .secondarySystemGroupedBackground) : Color(hex: "1A1A1E"))
                        .cornerRadius(24)
                        .padding(.horizontal, 20)

                        // MARK: Macro Cards
                        HStack(spacing: 12) {
                            MacroRingCard(
                                title: "Protein",
                                current: macros.protein,
                                target: baseProtein,
                                accentColor: Color(hex: "FF7A7A") // coral
                            )
                            MacroRingCard(
                                title: "Carbs",
                                current: macros.carbs,
                                target: baseCarbs,
                                accentColor: Color(hex: "F5C842") // amber
                            )
                            MacroRingCard(
                                title: "Fats",
                                current: macros.fat,
                                target: baseFat,
                                accentColor: Color(hex: "5EB8FF") // cerulean
                            )
                        }
                        .padding(.horizontal, 20)

                        // MARK: Water Tracker Card
                        WaterTrackerCard(date: targetDate)
                            .padding(.horizontal, 20)

                        // MARK: Recent Meals Feed
                        VStack(alignment: .leading, spacing: 14) {
                            Text("Recently Uploaded")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(.primary)
                                .padding(.horizontal, 20)

                            if targetDateLogs.isEmpty {
                                VStack(spacing: 10) {
                                    Image(systemName: "fork.knife.circle")
                                        .font(.system(size: 40))
                                        .foregroundColor(.secondary.opacity(0.5))
                                    Text("No meals logged yet")
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 40)
                            } else {
                                ForEach(targetDateLogs) { log in
                                    NavigationLink(destination: ResultsView(foodLog: log)) {
                                        MealFeedRow(log: log)
                                            .padding(.horizontal, 20)
                                    }
                                }
                            }
                        }

                        Spacer().frame(height: 100)
                    }
                    .padding(.top, 10)
                }

                // MARK: FAB
                Button(action: {
                    HapticManager.shared.action()
                    coordinator.showCameraScanner = true
                }) {
                    Image(systemName: "plus")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(colorScheme == .light ? .white : .black)
                        .frame(width: 60, height: 60)
                        .background(colorScheme == .light ? Color(hex: "111113") : Color.white)
                        .clipShape(Circle())
                        .shadow(color: .black.opacity(colorScheme == .light ? 0.2 : 0.4), radius: 14, y: 6)
                }
                .padding(.bottom, 24)
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showActionMenu) {
                ActionMenu(
                    showCamera: $coordinator.showCameraScanner,
                    showVoice: $coordinator.showVoiceLog,
                    showBarcode: $coordinator.showBarcodeScanner,
                    showText: $coordinator.showQuickText,
                    showResults: $showResults
                )
                .presentationDetents([.fraction(0.68), .large])
            }
            .sheet(isPresented: $showProfileSheet) {
                ProfileView()
            }
            .fullScreenCover(isPresented: $showResults) {
                if let result = AIManager.shared.currentResult {
                    ResultsView(foodLog: result)
                } else if let error = AIManager.shared.analysisError {
                    VStack {
                        Text("Analysis Error").font(.headline)
                        Text(error).foregroundColor(.red)
                        Button("Close") { showResults = false }
                            .padding()
                    }
                }
            }
            .onAppear {
                Task { await supabaseManager.fetchLogs() }
            }
        }
    }
    
    private func dateString(for offset: Int) -> String {
        guard let date = Calendar.current.date(byAdding: .day, value: -offset, to: Date()) else { return "" }
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        return formatter.string(from: date)
    }
}

// MARK: - Sub-Components

struct DayPill: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Button(action: action) {
            VStack(spacing: 5) {
                Text(title)
                    .font(.system(size: 14, weight: isSelected ? .bold : .regular))
                    .foregroundColor(isSelected ? .primary : .secondary)
                Circle()
                    .fill(isSelected ? Color.primary : Color.clear)
                    .frame(width: 4, height: 4)
            }
            .padding(.trailing, 20)
        }
    }
}

struct StatRow: View {
    let label: String
    let value: String
    var body: some View {
        HStack {
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .font(.caption.bold())
                .foregroundColor(.primary)
        }
    }
}

struct MacroRingCard: View {
    let title: String
    let current: Int
    let target: Int
    let accentColor: Color
    @Environment(\.colorScheme) private var colorScheme

    var progress: Double { min(Double(current) / Double(max(1, target)), 1.0) }
    var remaining: Int { max(0, target - current) }
    var isOver: Bool { current > target }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ZStack {
                Circle()
                    .stroke(accentColor.opacity(0.15), lineWidth: 7)
                Circle()
                    .trim(from: 0, to: CGFloat(progress))
                    .stroke(style: StrokeStyle(lineWidth: 7, lineCap: .round))
                    .foregroundColor(accentColor)
                    .rotationEffect(.degrees(-90))
                    .animation(.spring(response: 0.5), value: progress)
            }
            .frame(width: 42, height: 42)

            VStack(alignment: .leading, spacing: 2) {
                Text(isOver ? "\(current - target)g over" : "\(remaining)g left")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(colorScheme == .light ? .primary : .white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(title)
                    .font(.system(size: 11, weight: .regular))
                    .foregroundColor(colorScheme == .light ? Color.secondary : Color.white.opacity(0.45))
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(colorScheme == .light ? Color(uiColor: .secondarySystemGroupedBackground) : Color(hex: "1A1A1E"))
        .cornerRadius(18)
    }
}

struct WaterTrackerCard: View {
    let date: Date
    @Environment(\.colorScheme) private var colorScheme

    private var nm: NutritionManager { NutritionManager.shared }
    let waterGoal: Double = 2000

    /// True only when the card is showing today – enables the +/− buttons.
    var isToday: Bool { Calendar.current.isDateInToday(date) }

    /// Reactive for today (reads @Observable waterIntakeMl); static for past days.
    var currentWater: Double {
        isToday ? nm.waterIntakeMl : nm.waterIntake(for: date)
    }

    private func haptic() {
        HapticManager.shared.tap()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Image(systemName: "drop.fill")
                    .foregroundColor(Color(hex: "5EB8FF"))
                Text("Hydration")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(colorScheme == .light ? .primary : .white)
                Spacer()
                Text("\(Int(currentWater)) / \(Int(waterGoal)) ml")
                    .font(.caption.bold())
                    .foregroundColor(colorScheme == .light ? Color.secondary : Color.white.opacity(0.5))
            }

            // Progress bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(colorScheme == .light ? Color.black.opacity(0.08) : Color.white.opacity(0.08))
                    Capsule()
                        .fill(Color(hex: "5EB8FF"))
                        .frame(width: geo.size.width * CGFloat(min(currentWater / waterGoal, 1.0)))
                        .animation(.spring(response: 0.4), value: currentWater)
                }
            }
            .frame(height: 8)

            if isToday {
                // Interactive chips — only shown for today
                HStack(spacing: 10) {
                    WaterChip(label: "−250ml", isDestructive: true) {
                        haptic(); nm.removeWater(amount: 250)
                    }
                    WaterChip(label: "+250ml", isDestructive: false) {
                        haptic(); nm.addWater(amount: 250)
                    }
                    WaterChip(label: "+500ml", isDestructive: false) {
                        haptic(); nm.addWater(amount: 500)
                    }
                }
            } else {
                // Read-only label for past days
                Text("Water tracking is read-only for past days")
                    .font(.system(size: 11))
                    .foregroundColor(colorScheme == .light ? Color.secondary : Color.white.opacity(0.3))
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 4)
            }
        }
        .padding(18)
        .background(colorScheme == .light ? Color(uiColor: .secondarySystemGroupedBackground) : Color(hex: "1A1A1E"))
        .cornerRadius(20)
    }
}

struct WaterChip: View {
    let label: String
    let isDestructive: Bool
    let action: () -> Void
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(isDestructive ? .secondary : .primary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 9)
                .background(
                    isDestructive
                        ? (colorScheme == .light ? Color.black.opacity(0.04) : Color.white.opacity(0.06))
                        : (colorScheme == .light ? Color.black.opacity(0.08) : Color.white.opacity(0.12))
                )
                .cornerRadius(10)
        }
    }
}

struct MealFeedRow: View {
    let log: FoodLog
    @Environment(\.colorScheme) private var colorScheme

    var timestampText: String {
        let f = DateFormatter()
        f.dateFormat = "h:mma"
        f.amSymbol = "am"; f.pmSymbol = "pm"
        return f.string(from: log.date)
    }

    var healthColor: Color {
        guard let s = log.healthScore else { return .gray }
        if s >= 8 { return Color(hex: "4CD964") }
        if s >= 5 { return Color(hex: "F5C842") }
        return Color(hex: "FF7A7A")
    }

    var body: some View {
        HStack(spacing: 14) {
            // Thumbnail
            FoodImageView(imageUrl: log.imageUrl, mealName: log.name, width: 64, height: 64, showPlaceholder: true)
                .clipShape(RoundedRectangle(cornerRadius: 14))

            // Info
            VStack(alignment: .leading, spacing: 5) {
                Text(log.name)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(colorScheme == .light ? .primary : .white)
                    .lineLimit(1)

                HStack(spacing: 6) {
                    Text(timestampText)
                        .font(.caption)
                        .foregroundColor(colorScheme == .light ? Color.secondary : Color.white.opacity(0.4))
                    Text("·")
                        .foregroundColor(colorScheme == .light ? Color.secondary : Color.white.opacity(0.3))
                    Text("\(log.calories) kcal")
                        .font(.caption.bold())
                        .foregroundColor(colorScheme == .light ? .primary : Color.white.opacity(0.7))
                    Text("·")
                        .foregroundColor(colorScheme == .light ? Color.secondary : Color.white.opacity(0.3))
                    Text("\(log.totalWeight)g")
                        .font(.caption.bold())
                        .foregroundColor(colorScheme == .light ? .primary : Color.white.opacity(0.7))
                    if let score = log.healthScore {
                        Text("·")
                            .foregroundColor(colorScheme == .light ? Color.secondary : Color.white.opacity(0.3))
                        Text("\(score)/10")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(healthColor)
                    }
                }

                HStack(spacing: 6) {
                    SmallPill(text: "P \(log.protein)g", color: Color(hex: "FF7A7A"))
                    SmallPill(text: "C \(log.carbs)g",   color: colorScheme == .light ? Color(hex: "C99200") : Color(hex: "F5C842"))
                    SmallPill(text: "F \(log.fat)g",     color: Color(hex: "5EB8FF"))
                }
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.caption.bold())
                .foregroundColor(colorScheme == .light ? Color(uiColor: .tertiaryLabel) : Color.white.opacity(0.2))
        }
        .padding(14)
        .background(colorScheme == .light ? Color(uiColor: .secondarySystemGroupedBackground) : Color(hex: "1A1A1E"))
        .cornerRadius(18)
    }
}

struct SmallPill: View {
    let text: String
    let color: Color
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Text(text)
            .font(.system(size: 10, weight: .bold))
            .foregroundColor(color)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(color.opacity(colorScheme == .light ? 0.16 : 0.12))
            .cornerRadius(5)
    }
}


